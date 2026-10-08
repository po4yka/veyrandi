# Proposal

## Why

A code review of the ledger-models area (accounts, capture, classification, cross-space transfer, evidence, exchange-rate models, refunds and reconciliation in VeyrandiCore) produced 30 findings: 28 confirmed and 2 uncertain. The most serious ones show that bilateral transfers and refund coverage validate a conversion with a lossy decimal product while the ledger uses the exact calculation, that a trashed import row can be selected for commit, that category applicability and report exclusion are stored but never enforced, and that refund excess is computed per link so an over-refund across several links is invisible. The other findings are weak construction checks, one inconsistent funding policy, and missing tests for the transfer and capture models.

## What Changes

- Remove the unread `netWorth` account setting and reject `liquidFunding` for credit and investment accounts, so one policy decides funding eligibility. (F121, F94)
- Compute all unit balances in one pass. (F114)
- Make drafts, import mappings and import selection stricter: complete drafts need a single-account directional purpose and a coherent state, mappings need typed fields with date and amount, trashed or archived import rows cannot be selected, and a pure check reports rows already accepted from the same source content. (F103, F125, F98, F100)
- Validate instants and the match basis when a record is built: finite review, observation and expiry times, and a non-blank match basis. (F101, F93)
- Enforce category applicability per component purpose when a ledger is read, and reject an effective category under a removed parent. (F86, F128)
- Persist the report-exclusion setting on the ledger event and skip excluded events in the report engine. (F612)
- Resolve classification rules from active rules only, merge compatible equal-rank actions, reject a blank text condition, and rename the rule `priority` to `rank` so its direction is explicit. **BREAKING**: `ClassificationRule.priority` becomes `rank`. (F109, F96, F718)
- Make cross-space transfers safe: entry precision on both sides, exact conversion through `MoneyCalculations.converted`, no basis for equal currencies, state consistency, a validator that reconciles the transfer with its two side events, and missing authority reported apart from stale authority. (F83, F80, F107, F85, F84, F108)
- Make refund allocations safe: exact conversion, no basis for equal currencies, no self-coverage or duplicate pairs, and one purchase-level excess that sums all effective links. **BREAKING**: `RefundLink.excess(over:)` is replaced by a purchase-level function. (F81, F107, F106, F88)
- Validate evidence and attachment records at construction and add uniqueness checks for typed links. **BREAKING**: `EvidenceObservation` and `SourceEvidence` initializers throw. (F115, F99, F116)
- Reject a reconciliation with a non-financial date basis or an adjustment without a difference. (F97)
- Add the missing public-boundary tests for templates, aliases, attachments, tag links, classification totals and the foreign-currency cross-space transfer. (F119, F834)

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ledger-models`: ADDED requirements for the account inclusion policy, balance listing, draft completeness, import mapping, selection and idempotency, instant and basis validation, category applicability and hierarchy, report exclusion, rule resolution, bilateral transfers, refund integrity and excess, evidence and attachment records, typed link uniqueness and reconciliation consistency. No existing requirement text changes.

## Impact

Sources in `Sources/VeyrandiCore/Domain/Ledger/` for the nine area files, plus `LedgerBookRetainedState.swift` (category applicability and hierarchy checks). Two small edits outside the area, reported to the integrator: one guard in `Sources/VeyrandiCore/Domain/Reporting/FinancialReportEngine.swift` (event exclusion) and one call in `ReportAssociationValidation.swift` (link uniqueness). One Planning test (`FundingEngineBoundaryTests`) changes because a credit or investment account can no longer carry `liquidFunding`. Tests in `Tests/VeyrandiCoreTests/Ledger/` and the files that build the changed initializers. Docs: `docs/domain-model.md`, `docs/data-model.md` and `docs/features/records/f-005-accounts.md`. No new dependency, persistence, network or UI change. Pre-release policy applies: schemas and initializers change directly, with no migration or compatibility shim.
