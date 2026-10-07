# Design

## Context

See proposal.md for motivation. The review file `ledger-models.json` holds 30 findings: 28 confirmed and 2 uncertain (F128, F108). Each confirmed behavior fix starts from a failing public-boundary test. Each uncertain finding starts from a test and keeps its fix only if the test is red. Pure Core code only: no store, network, UI or concurrency change; all types stay immutable and `Sendable`. Pre-release policy applies: initializers and fields change directly, with no migration, legacy decoder or compatibility shim, and every call site changes in the same commit.

Public test boundaries (all in `Tests/VeyrandiCoreTests/Ledger/` unless stated):
- Account and balances: `Account`, `AccountInclusionPolicy`, `LedgerBook.balances(asOf:)`.
- Capture: `Draft`, `ImportMapping`, `ImportBatch`, `MatchDecision`, `CounterpartyAlias`.
- Classification and reports: `LedgerBook` read validation, `Category.validateHierarchy`, `ClassificationRule`, and `FinancialReportEngine` through the existing report tests in `Tests/VeyrandiCoreTests/FinancialCalculations`.
- Transfers and refunds: `CrossSpaceTransfer`, `TransferSide`, `RefundAllocation`, `RefundLink`.
- Evidence and attachments: `SourceEvidence`, `EvidenceObservation`, `AttachmentDescriptor`, `TagLink`, `EvidenceLink`, `AttachmentLink`.
- Reconciliation: `Reconciliation`, `ReconciliationBasis`.

When docs do not settle a rule, the conservative option wins: fail closed or report a gap; never invent money.

## Goals / Non-Goals

- Goal: every record in the nine owned files rejects the inconsistent states in the findings at construction, or the ledger rejects them at read; the exact conversion rule has one implementation.
- Goal: no stored setting without a reader (`netWorth`).
- Non-goal: draft-to-event acceptance, import commit, bilateral commit assembly and refund-link acceptance. They do not exist in Sources; this change adds the pure checks they will call and does not add the flows.
- Non-goal: per-reader disclosure labels, lifecycle metadata on `CrossSpaceTransfer` (F108), and a net-worth derivation (F121).
- Non-goal: change the Funding and Budget `priority` fields (F718); they belong to the Planning area.

## Decisions

### Account inclusion policy (F121, F94)

`netWorth` is stored and edited but no code reads it, and no net-worth derivation from accounts exists. Alternative: build the derivation here. Rejected: it is a Capital feature (F-043) with its own spec. Decision: remove `netWorth`. `Account.init` throws `invalidValue("account liquid funding")` when `liquidFunding` is on for a credit or investment account. This makes the contradictory state unrepresentable, so the three eligibility predicates (`FundingBackingState`, `FundingUseResolution`, `CardPaymentEvidence`) can no longer disagree for stored accounts. Alternative: add a shared `canSupplyFundingBacking` property and edit three Planning files. Rejected: it keeps the contradictory value alive. The existing Planning test `creditAndInvestmentDoNotSupplyCashEvenWithLiquidOverride` builds such accounts; it changes to assert that construction fails for credit and investment and that a deposit account with the override stays eligible. The redundant `type != .credit` checks in the Planning files are left for the Planning area. Docs: `docs/data-model.md` Account row and F-005 say the consolidated total setting returns with its derivation.

### Single-pass balances (F114)

Behavior does not change, so a characterization test comes first and is green before and after; TDD red is not applicable. `LedgerBook.balances` groups effective openings by unit once and walks the events once, adding each movement to its unit total when the event date is in `[opening, cutoff]`. `balance(for:)` keeps its single-unit path. The duplicate-id check runs once per call of `balances`, not once per unit.

### Draft completeness and state (F103)

Alternatives: add a direction and counter unit to `DraftCandidate`, or restrict the purposes. Decision: restrict. A draft names one account unit and one positive amount, so only purposes whose direction follows from the purpose can be complete: expense, fee, deposit exposure, retained deposit (outgoing) and income, refund, deposit return (incoming). These are the same sets that `LedgerEvent` direction validation uses. Transfer principal, asset principal, debt principal, interest and reconciliation fail with `invalidValue("draft purpose")` until a draft can state sides or sign. `Draft.init` calls `requireComplete` for ready-for-review and accepted states and requires at least one issue for `.invalid`; `ImportBatch.selectedRows` inherits the purpose rule through `requireComplete`. Category applicability is not checked here: a draft has no catalog, and the draft acceptance flow does not exist.

### Import mapping (F125)

`fieldColumns` becomes `[ImportField: String]` with a closed `ImportField` enum: date, amount, currency, account, category, counterparty, note, tags. Date and amount are required. Column names are trimmed, non-blank and unique across fields. `dateFormat` must be one of a pinned list: `yyyy-MM-dd`, `dd.MM.yyyy`, `dd/MM/yyyy`, `MM/dd/yyyy`, `yyyy/MM/dd`. F-023 says the format is chosen explicitly; a pinned list is the conservative start, and a new pattern is a one-line addition. The existing mapping test lists only an amount column and gains a date column.

### Cross-batch idempotency (F98)

Alternative: key by source name and row identity. Rejected: row identities such as row numbers collide across different files of one source, and a false match would return a wrong prior result for a new row. Decision: the key is `(ImportSourceIdentity.contentDigest, stableSourceRowID)`, as suggested. A new `PriorImportAcceptance` value holds digest, row identity and the earlier `CommandResult` reference. `ImportBatch.priorResults(in:)` returns a map from row identity to the earlier result; `selectedRows(_:prior:)` throws `invalidState("import selection")` for such a row. Overlap between exports with different digests stays with the duplicate state and match decisions. A separate mapping revision field is not added: the data-model "mapping revision" is the revision of the stored `ImportBatch` record, and no Core rule would read a second field (the lesson of F121).

### Import row selection (F100)

`selectedRows` also requires `row.metadata.state.isActive`. `isActive` rather than `hasFinancialEffect`: an archived row was set aside by the user, and committing it is the unsafe direction. Both trashed and archived fail with `invalidState("import selection")`.

### Instants and match basis (F101, F93)

`MatchDecision.init` checks a finite `reviewedAt` (`invalidValue("review time")`) and a non-blank basis (`PlanningValidation.name`). `CounterpartyAlias.init` checks `reviewedAt`. `EvidenceObservation.init` becomes throwing (F115 uses the same change). `AttachmentDescriptor.init` checks a finite expiry. `EvidenceMatchingEngine.validate` keeps its checks as a second line; it is not edited.

### Category applicability and hierarchy (F86, F128)

The rule lives in one place, a `CategoryApplicability` method that takes the component purpose and the movement direction, and `LedgerBook.validateEventCatalog` calls it for each split that has a category. Docs say applicability is explicit but not what transfers and principals do, so the conservative table applies: expense side = expense, fee, refund, outgoing interest; income side = income, incoming interest; every other purpose takes no category. `both` permits all permitted purposes. The error is `invalidValue("category applicability")`. If an existing scenario classifies a transfer with a category, the table is the one place to extend, and the change is recorded in evidence.

F128 is uncertain: the test builds an active child under a trashed parent and expects `invalidState("removed category parent")` from `Category.validateHierarchy`; the verifier found no lifecycle check in the code, so the test is expected red. The fix is a lifecycle check in the existing parent walk. Trashed child under trashed parent stays valid.

### Report exclusion (F612)

Alternative: remove the dead flags. Rejected: F-001 requires the setting and domain-model says explicit exclusion wins. Decision: add `excludedFromReports: Bool = false` to `LedgerEventAnnotations`, because a draft and a rule each produce one event-level choice. Per-split exclusion in the data-model row is not built; nothing sets it. `FinancialReportState.include` returns early for an excluded event, before the missing-date gap logic, so an excluded event adds neither rows nor gaps. That is a one-line edit in the Reporting area, reported to the integrator. Balances, deficits and reconciliation do not read the flag. `LedgerCommandWorkingRead` already copies `annotations` whole, so replacement keeps the flag; a test covers a replaced event. The draft-to-event acceptance that copies `DraftReviewDetails.excludedFromReports` and `RuleAction.excludedFromReports` onto the event does not exist; it is out of scope and named in the handoff.

### Rule resolution (F109, F96, F718)

Archived rules are excluded by using `isActive` instead of `hasFinancialEffect`; a rule has no financial effect of its own, so archive means disabled. Docs are silent, so this is the conservative choice. Empty conditions stay valid and mean a default rule (data-model says "conditions/defaults"); existing tests rely on it. A blank `textContains` is rejected. Equal-rank actions merge field by field: tags union, exclusion is on when any action is on, categories must agree or be nil, and differing categories throw `conflict`. The merge is commutative, so sorting by stable ID is not needed to make the result deterministic. `priority` becomes `rank` on `ClassificationRule`; the doc comment and `docs/domain-model.md` say lower wins. The Funding and Budget `priority` fields (higher first) keep their name and are documented as such in `docs/domain-model.md`; renaming them is reported to the Planning area.

### Transfer precision, conversion and state (F83, F80, F107, F85)

`TransferSide.init` calls `requireEntryPrecision`. `CrossSpaceTransfer` validates conversion with `MoneyCalculations.converted(original, using: basis).money` instead of `ExactDecimal.multiplied` and `rounded()`: the product of a 38-digit rate loses its tail in the Foundation `Decimal` multiply and rounds the tie the wrong way. Expected: 1234.56 EUR at 0.50000405002592016588906168999481596683 is 617.29 (worked with exact fractions: 617.2850...0096448 rounds half-even upward), while the old path gives 617.28. A basis with equal currencies throws `invalidValue("bilateral conversion basis")`. `.pending` with both sides acknowledged throws `invalidState("acknowledged pending bilateral result")`; `.conflict` with a blank reason throws `invalidValue("bilateral conflict reason")`. Alternative: derive the state from acknowledgements. Rejected: a conflict is a reviewed outcome that acknowledgements cannot express.

### Side event reconciliation and authority (F84, F108)

`CrossSpaceTransfer.requireSideEvents(source:destination:)` is a pure method on the value. It checks identity and space against the references, `bilateralSide(correlation:direction:)` against the transfer id and the source-outgoing, destination-incoming directions, and the single principal movement against the side amount. Errors: `missingReference("bilateral side event")`, `invalidValue("bilateral correlation")`, `invalidValue("bilateral side direction")`, `invalidValue("bilateral side amount")`. Commit assembly that will call it does not exist yet. `LedgerEventValidation` is not changed: an event alone cannot know its transfer.

F108 is uncertain. Lifecycle metadata on the transfer and per-reader labels are product choices: the spec says the bilateral boundary governs side event lifecycle and that disclosure has its own later gate. Decision: do not add them. One reproducible part remains: `requireAuthority` returns `conflict` for a missing revision and a stale revision alike. The test expects `missingReference("bilateral authority")` for the missing one; the fix is kept only if it is red.

### Refund coverage and excess (F81, F106, F88)

`RefundAllocation.validateConversion` uses `MoneyCalculations.converted(...).money`, shares the exactness rationale above, and rejects a conversion basis when currencies are equal (`invalidValue("refund conversion basis")`). The allocation rejects `purchase == refund`. `RefundLink.validateAllocations` rejects two effective links with one `(refund, purchase)` pair (`invalidValue("duplicate refund coverage")`); updating a coverage replaces the link. The per-link `excess(over:)` is replaced by `RefundLink.excess(of:purchase:cost:)`, which sums the purchase-currency coverage of effective links for one purchase and returns `max(0, total - cost)`; a currency that differs from the cost throws `currencyMismatch`. Component purpose and received-amount checks at link acceptance wait for the acceptance flow, which does not exist.

### Evidence, links and attachments (F115, F99, F116)

`DomainText.label` trims and rejects hidden scalars, so it replaces the `isEmpty` checks for identity strings and provenance. `EvidenceObservation.init` and `SourceEvidence.init` throw. `.manual` evidence must not carry an external identity; other kinds may, so existing bank fixtures stay valid. Uniqueness checks are static methods on `TagLink`, `EvidenceLink` and `AttachmentLink`; the tag check takes the events so it can find parent-child overlap. `ReportAssociationValidation` calls the tag check: one call, a Reporting-area edit reported to the integrator. Attachment rules are strict on purpose because persistence owns the blob lifecycle and Core must not accept path-like references: reference `[A-Za-z0-9_-]{1,128}`, media type `[a-z0-9][a-z0-9!#$&^_.+-]*/[a-z0-9][a-z0-9!#$&^_.+-]*`, checksum 64 lowercase hex (SHA-256), byte count above zero.

### Reconciliation (F97)

`ReconciliationBasis.init` accepts only `.financial` (`invalidValue("reconciliation date basis")`), matching `LedgerBook.reconcile`. `Reconciliation.init` rejects an adjustment when statement equals ledger (`invalidValue("reconciliation adjustment")`).

### Test gaps (F119, F834)

Test-only. F834 covers a valid EUR to USD transfer at 0.9 with exact errors for a wrong amount, a reversed pair, a missing basis, a reader space outside both spaces and the conflict state. F119 covers `EntryTemplate`, `AttachmentDescriptor`, `AttachmentLink`, `CounterpartyAlias`, `TagLink`, `ClassificationSplit.validateTotal` and an empty row selection. These tests are written against the current behavior and then kept green; a red result is a new finding and goes to the handoff.

## Risks / Trade-offs

- Strict category applicability may reject an existing scenario → run the full suite after the change and extend the table only for a documented rule.
- Throwing evidence initializers touch tests in `Analytics/EvidenceMatchingTests` and `Ledger/LedgerClassificationTests` → add `try` only; no assertion changes.
- The Reporting and Planning edits may conflict with other areas → each is one guard, call or test; reported in the handoff.
- The pinned date format list may reject a bank format → add a pattern with a test when a file needs it.

## Open Questions

None that change the specs or tasks.
