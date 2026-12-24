# Logical data model

Status: accepted design, 2026-10-03. This is a logical schema and integrity
contract. A name in a table is a logical record; the type in the code can have
another name, for example `NativeSpendingChallenge` for `SpendingChallenge`.
[Storage and sync](architecture/storage-and-sync.md) owns the physical store.
The [Core inventory](business-models.md) maps the complete record surface to code;
it does not establish physical storage or durable command execution.
Use [domain rules](domain-model.md), [owner decisions](product-decisions.md), and
[storage and sync](architecture/storage-and-sync.md) together. The whole catalog
has a model boundary; create physical records only when a delivery slice needs them.

## Current storage owners

`LedgerBook` and `LedgerCommand` define which financial records an accepted
write can keep and synchronize. The table identifies the current owner of each
record below. “Planned storage” means the logical model has no durable write
path for that record.

| Record | Current storage or calculation |
| --- | --- |
| `Reconciliation` | **Persisted in the book.** The reconciliation command records the statement comparison and can post its reviewed adjustment in the same write. The book retains both for history and sync. [Reconciliation model](../Sources/VeyrandiCore/Domain/Records/Journal/ReconciliationModels.swift) · [Stored representation](../Sources/VeyrandiPersistence/Ledger/LedgerWireReconciliation.swift) |
| `InstallmentAgreement` | **Planned storage.** Core checks the link between purchase cost and principal obligations. The installment engine divides principal among supplied payment dates and adds interest and fees. [Agreement](../Sources/VeyrandiCore/Domain/Planning/Installments.swift) · [Schedule](../Sources/VeyrandiCore/Domain/Capital/InstallmentEngine.swift) |
| `DepositAgreement` and `DepositTerms` | **Planned storage** for interest-bearing agreements and dated terms. Core calculates projected interest from these inputs. The native security-deposit workflow already records payments, returns and retained amounts as ledger events. [Interest calculation](../Sources/VeyrandiCore/Domain/Capital/DepositEngine.swift) · [Security-deposit commands](../Sources/VeyrandiApplication/Ledger/NativeDeposit.swift) |
| `CardStatement` and card reserves | **Planned storage** for statements, reserve bindings and reserve links. The card funding engine validates a proposed allocation and returns updated funding data or a reserve summary. The book already retains accepted debt settlements. [Statement and settlements](../Sources/VeyrandiCore/Domain/Capital/DebtSettlements.swift) · [Card funding](../Sources/VeyrandiCore/Domain/Evaluation/CardFunding/CardFundingEngine.swift) |
| `ManualTaxRule` | **Planned storage.** Core calculates a tax estimate from a supplied rule, date and amount. [Tax calculation](../Sources/VeyrandiCore/Domain/Life/ManualTaxCalculation.swift) |
| `CounterpartyAlias` | **Planned storage** for reviewed aliases. The book catalog persists counterparties. [Alias model](../Sources/VeyrandiCore/Domain/Records/Journal/ClassificationModels.swift) · [Catalog and commands](../Sources/VeyrandiCore/Domain/Ledger/LedgerCommand.swift) |
| `SourceEvidence`, `EvidenceLink`, `ImportBatch` and `MatchDecision` | **Planned storage** for these Core records. An accepted native bank import persists events with stable bank-row IDs and a command receipt. The connector store separately retains connection settings and mutation receipts. [Import command](../Sources/VeyrandiApplication/Import/NativeImportCommand.swift) · [Connector records](../Sources/VeyrandiPersistence/Connectors/ConnectorWireState.swift) |
| `CalculationSnapshot` | **Derived from a completed calculation.** Analysis history persists captured facts, their snapshot IDs and the read basis to reconstruct analysis inputs. The capital catalog separately persists `CapitalSnapshot` for net-worth history. [Analysis reconstruction](../Sources/VeyrandiApplication/Analysis/NativeAnalysisValidation.swift) · [Stored analysis record](../Sources/VeyrandiPersistence/Analysis/AnalysisWireRecord.swift) · [Capital catalog](../Sources/VeyrandiCore/Domain/Capital/DebtLedgerModels.swift) |

## Identity and record form

Each durable entity has a random stable ID that can be created offline. Entity
identity is independent of name, amount, provider ID, device, and active space.
Use a composite reference `(spaceID, entityID)` for financial relations; verify
both values at every accepted write. Cross-space links must use a separate
reviewed bilateral transfer/disclosure contract, never an unchecked foreign key.

Mutable aggregates carry `revision`, `createdAt`, `updatedAt`, and active/trash
state. Dates are typed: financial date is a date-only value; recorded instants
are UTC; local event data retains its captured zone. Money stores canonical
base-ten coefficient, scale and currency ID with checked precision. Missing is
not zero. Model-specific exact quantities, ratios and rates have separate units.

Foreign keys must name the target type. A generic link cannot make an arbitrary
string ID a valid target. Joins can use a stable link ID and unique semantic key.
Small pure values may be embedded; independent identities, history and many-to-many
links need explicit records. Do not create a table for each feature or screen.

## Financial records and keys

| Entity | Main fields and relations | Required integrity |
| --- | --- | --- |
| `Space` | ID, name, private/shared mode, owner reference, revision | Financial ownership boundary; local private identity needs no registration. |
| `Account` | space, name, type, order, archive state, liquid-funding setting, optional expiry date | Existing activity cannot be reinterpreted by changing type. Credit and investment accounts cannot enable liquid funding. The consolidated-total setting returns with its derivation. |
| `AccountUnit` | account, currency, revision | Unique `(space, account, currency)`; one account has many units. Historical openings or movements prevent reassignment to another account and a change of currency. History is measured on the records before the command and on the records the command has built so far, so the order of operations can add protection but never remove it. An existing opening cannot move to another unit. |
| `AccountOpening` | account unit, amount, financial date, revision, optional reason | One active anchor per unit; signed and zero allowed; not another movement. |
| `LedgerEvent` | space, purpose, financial date, optional event instant/zone and bank dates, optional place reference, optional `settles` reference to a source deposit, refund coverage links, revision, command origin, optional record origin (agent grant name; for a history import also the import, source kind and label, quote, and inferred fields) | Owns its components and movements; version-checked replacement. A record with `settles` moves to Trash with its source and cannot return without it. A shared refund moves with the whole group of covered purchases. Purging one purchase removes its coverage and keeps the other allocations and the cash movement. |
| `EventComponent` | event, purpose, original money, conversion basis, optional counterparty | Expense, income, transfer principal, fee, refund, asset/debt principal or adjustment basis. |
| `AccountMovement` | event/component, account unit, signed money | Nonzero, except the zero movement of a retained deposit that names its holding unit and moves no money; currency equals account unit; one owner; component totals reconcile. |
| `ClassificationSplit` | component, exact eligible amount, optional category, optional note, exclusions | Sum equals classified eligible basis, including explicit uncategorized remainder; no money movement. |
| `Category` | space, parent, name, applicability, Lucide icon, identity color from the category color set, archive state, position in the ordered space catalog | Acyclic parent; stable historical identity. A new category takes the next color of the set (DESIGN.md section 9). |
| `Tag`, `Counterparty`, `CounterpartyAlias` | space, labels/roles, confirmed aliases | No silent identity merge; role does not create another person. |
| Typed label links | event/component/split, tag/context/attachment | Unique link and valid scope; define level rather than duplicate inherited tags. `TagLink.validateUnique` rejects a repeated link and a tag that a parent level (event, then component) already carries, and report reads call it. `EvidenceLink` is unique per evidence, target and relation; `AttachmentLink` is unique per attachment and target. |
| `ExchangeRateBasis` | from/to currency, exact rate, reference date, source, observed time, override | Nonzero positive rate; retained accepted basis cannot mutate old movements. An event accepts a basis only when its reference date is on or before the event financial date, and one basis ID denotes one basis. |
| `Reconciliation` | account unit, financial-date cutoff, stated balance, derived comparison, optional adjustment event | Difference is reviewable; no implicit opening replacement. |
| `RefundLink` | refund component, covered component, exact coverage money and rate | Many-to-many; allocation capped by received refund money; excess over purchase is flagged without clamping actual cash. |
| `CrossSpaceTransfer` | opaque bilateral side IDs, accepted amounts/rate, disclosed counterpart metadata, access revisions, side operation IDs and linked result | One event per space; authority over both rechecked; atomic local pair or explicit pending/conflict protocol. |

```mermaid
erDiagram
    Space ||--o{ Account : owns
    Account ||--o{ AccountUnit : contains
    AccountUnit ||--o| AccountOpening : anchors
    Space ||--o{ LedgerEvent : owns
    LedgerEvent ||--|{ EventComponent : contains
    EventComponent ||--o{ AccountMovement : moves
    AccountUnit ||--o{ AccountMovement : receives
    EventComponent ||--o{ ClassificationSplit : classifies
    Category o|--o{ ClassificationSplit : labels
    EventComponent ||--o{ PaidCoverage : satisfies
    Obligation ||--o{ PaidCoverage : covered_by
    FundingTarget ||--o{ FundingAllocation : funded_by
    PlannedSpending o|--o| FundingTarget : uses
```

The diagram shows principal links, not every optional field or extension.
Opening is a balance anchor. A regular event requires meaningful nonzero effects;
a derived zero value, fully refunded purchase, or zero opening stays valid.

## Evidence, drafts, and acceptance

| Entity | Main fields and relations | Required integrity |
| --- | --- | --- |
| `SourceEvidence` | source kind, source scope/account ID, external ID/revision, status, observed and bank date roles, normalized money/fields, retained provenance | Unique external identity within the source scope; provider correction is a new observation, not a user edit. |
| `EvidenceLink` | evidence, accepted event/component, relation type | Evidence deletion never cascades to accepted financial effect. |
| `Attachment` | space, blob reference, type, size, checksum, retention state | Blob/reference lifecycle and encryption controlled by persistence; no document in logs. Core accepts an opaque reference of 1 to 128 letters, digits, hyphens and underscores, a lowercase `type/subtype` media type, a positive size and a SHA-256 checksum as 64 lowercase hex digits. |
| `Draft` | destination space/account unit, typed candidate, input source, validation state, accepted command reference | Recoverable after relaunch; no financial effect; explicit deletion discards it. |
| `ClassificationRule`, `EntryTemplate` | space, ordered conditions/defaults, effective revision | Contradictory equal-rank actions require review; the lowest rank wins; templates create drafts only. |
| `ImportBatch`, `ImportRow` | selected source, mapping revision, stable row identity, candidate, accepted/excluded/error status, command reference | Repeat accepted row returns its accepted result; same amount is insufficient identity. Row identity across batches is the pair of source content digest and stable source row ID; a new export of different bytes is classified as duplicate through match decisions. |
| `MatchDecision` | source candidates, target, match/separate result, basis and revision | Retain user decision that two similar payments are distinct. |
| `CommandResult` | space, operation ID, canonical payload digest, expected versions, outcome, created/updated IDs, accepted revision basis | Unique `(space, operationID)`; same payload returns prior result; different payload conflicts. |
| `TrashGroup` | space, member IDs/types, removedAt, purgeAfter, original link basis, removal command | `purgeAfter = removedAt UTC + 30 × 24 hours`; transfer components remain one group. |
| `RevisionRecord` | aggregate ID, revision, technical author/device basis, operation reference, optional before/after/reason | Minimum conflict/idempotency data required; detailed history controlled by optional setting. |

A manual financial command commits the event, movements, classifications, paid
coverage, funding effects, affected versions, and CommandResult in one atomic
boundary. Local pending sync descriptors, if required, are included or derived
recoverably from that accepted revision. Success is published only after durable
commit. A failed transaction publishes no accepted subset. Repeating after a
crash must distinguish committed result from recoverable draft.

An import partial selection is a reviewed subset, not a weaker transaction.
Store row outcomes and the accepted selection with its CommandResult. For a
bounded chunk policy, each chunk is atomic and the batch displays exact accepted,
failed and unattempted rows. A failed chunk does not roll back previously disclosed
accepted chunks. No parser or AI route can write accepted records directly.

Trash state removes an aggregate from current queries without deleting its
recoverable body. Update linked coverage and funding in the same accepted command;
rebuild dependent results after it. Restore validates all references and versions.
After the recovery period, remove retained payload/blobs under the privacy
contract; keep only required opaque deletion/replay markers for active replicas.
Disabling detailed audit cannot remove operation results while replay remains
possible. Keys, markers and compaction policy are security/persistence concerns.

## Obligations, funding, and planning

| Entity | Relations and fields | Required integrity |
| --- | --- | --- |
| `RecurrenceRule`, `RecurrenceTerms` | schedule, zone/date basis, effective interval, pause intervals, missing-day policy | Version terms; unique rule-slot occurrence (the terms record is provenance); no retrospective paid rewrite. |
| `Occurrence` | rule/terms record/slot, status, obligation, accepted actual or draft | Processing and retry have one durable occurrence outcome. |
| `Obligation` | direction, exact due money, due date, terms/plan/subscription/debt owner | Amount, paid coverage, waived/cancelled portions reconcile. |
| `PaidCoverage` | obligation, actual component, exact obligation money, actual money/rate | Many-to-many; caps apply to both sides; no duplicate forecast deduction. |
| `Subscription`, `SubscriptionTerms`, `ServiceInterval` | counterparty, type, optional expense category, last usage answer and date, terms revisions, service/trial/prepaid intervals, occurrences | Access dates differ from charge dates and actual payment dates. |
| `Budget`, `BudgetPeriod`, `BudgetRule` | mode, date range, inclusion order, rollover policy, optional closed snapshot | An actual split counts once within a budget; overlapping budgets are separate views. |
| `FundingTarget` | purpose, target money, deadline, priority, policy, links to envelope/goal/plan | One funding identity; shared view references do not copy assignment. |
| `FundingAllocation` | target, source pool/account unit, exact assigned money, backing basis, period, state | Eligible backing checked; protected release is explicit. |
| `FundingUse` | allocation, actual component, consumed/released/reassigned money | Active/consumed/released totals reconcile with accepted assignment. |
| `SavingsGoal` | target reference, optional account link, image, lifecycle | Progress separates funding, actual transfers and estimated contributions. |
| `PlannedSpending` | type, parent context/plan, lifecycle, funding target | Nesting acyclic; archived/cancelled intention does not erase actuals. |
| `PlanWait` | purchase plan, start, tier basis and end date, extension, ended-early flag | One wait per plan at a time; the end date is fixed at start; a price edit does not shorten it. Moves no money. |
| `DesireRating` | wait, moment (start or decision), rating 1 to 5, optional reasons and note | One rating per wait and moment; optional; never blocks a decision. |
| `PurchaseDecision` | purchase plan, origin (wait or check), outcome (bought, skipped, removed), decided date, last price, optional actual link | Skip or Buy now from a check that has no wait creates a purchase-kind `PlannedSpending` with a decision of origin check. Not-spent amount is the last price of a skip and is an estimate; a later bought link cancels it; only a confirmed transfer or funding allocation changes goal progress. |
| `PlanVariant`, `EstimateRevision`, `CostComponent` | variant set, low/target/high, quantity/unit price, included extras, quote dates, expiry | Mutually exclusive variants not summed; unknown component remains missing. |
| `PaymentStage`, `Milestone`, `PlanActualLink` | component, obligation, fulfillment/date status, actual share | Many-to-many payments; exact accepted coverage cap. |
| `DepositExposure` | plan/component, paid event, returned/retained/disputed links | Paid = returned + retained + outstanding exposure; no duplicated asset. |
| `Scenario` | typed assumptions, target/snapshot references, period/rates/method | No write effect until a separate accepted command. |

## Assets, debt, and life tools

| Aggregate | Records and relations | Integrity boundary |
| --- | --- | --- |
| Debt/cards | `Debt`, `DebtTerms`, `DebtSettlement`, `CardStatement`, repayment FundingTarget | Principal/interest/fee distinct; linked liability account counted once; overpayment explicit. |
| Installments | `InstallmentAgreement`, principal/fee/interest Obligation links | Purchase is one consumed cost; principal repayments do not duplicate it. |
| Investments | `Asset`, `AssetPosition`, `AssetMovement`, `Trade`, `CostLot`, `LotDisposal`, `CorporateAction` | Position quantity derived from accepted unit movements; cash event link and exact fees retained. A holding input validates a movement cash event (present, effective, same date, principal cash outward for an acquisition and inward for a disposal, none for a transfer). When the position states an account, the cash movements of its movements and trades must belong to it through supplied account units. `CapitalReconciliation.requireMatching` fails with a conflict when a holding and a cost history of one position at one date report different quantities. |
| Valuation | `PriceObservation`, CalculationSnapshot | Dates explicit on the quote; ownership share on the position; quote priority and explicit quote in the valuation policy; rate in the calculation context; cost-basis method on the position; no cash created. |
| Deposits | `DepositAgreement`, effective `DepositTerms`, scenario and interest-actual links | Forecast interest distinct from received interest and liquidity eligibility. |
| Contexts | `Context`, typed ContextLink, optional apportioned share, `Place` | Full references not added as independent totals; share basis explicitly reconciles. |
| Work | `Job`, `PayTerms`, `Shift`, `WorkEstimate`, income links | Effective rate/time basis; jobs keep the order the person chose in the life book; estimated work does not create income. |
| Tax | `ManualTaxRule` | User-entered rate or fixed amount only; no statutory result implied. |
| Shared bills | `SplitBill`, `BillParticipant`, `BillShare`, `BillSettlement`, debt/settlement links | Shares reconcile; cash paid, personal expense and receivable distinct. |
| Groceries | `ShoppingList`, `ShoppingItem`, checkout actual link | Quantity/unit/discount/tax estimates separate from purchase amount. |
| Habits | `HabitRule`, `HabitOccurrence`, comparison snapshot | Avoided cost is estimate, not income or funding. |
| Purchase review | `PurchaseReview`, `ReturnWindow` | Review answer (worth it, not sure, not worth it) and optional reason link to one actual; an edit keeps the answer, a delete removes it from all rates, a refund keeps it and marks it refunded. Return-by date is a reminder date, not a refund. |
| Commitments | `SpendingCommitment`, `PendingCommitmentChange` | Kinds: a wait of a number of days at or above an amount, and a weekly or monthly cap for a category. Kind and delay are fixed at creation; the delay is 48 hours for every commitment. Scope can change: a narrower scope is less strict and is delayed, and a wider scope is stricter and applies at once. A stricter change applies at once, a less strict change is pending until its delay ends and can be cancelled. Cannot block a payment or an entry. |
| Challenges | `SpendingChallenge`, derived day states (avoided, consumed, unknown, upcoming) | Period, scope, and allowance; a no-spend period is a challenge with allowance 0. Status and day states are derived from actuals, not from check-ins, and reuse only the F-058 state names. Status is Unknown while a draft or unreviewed capture is in scope. No badges. |
| Warranty | `OwnedItem`, `WarrantyTerms`, attachment/actual/plan links | No duplicated purchase expense/asset; reminders use stated terms. |

An asset states a quantity precision from 0 through 38 decimal places. A
holding input carries the asset of its position, and the opening quantity, every
movement quantity, every quantity adjustment amount and the final quantity must
fit that precision; the final quantity is not checked after a conversion because
the target asset definition is not part of the input. Quantities of cost lots and
trades are not checked against the precision; the reconciliation with the
holding quantity covers their total.

Assets can be fiat-denominated without being fiat money. Later crypto/security
support has asset unit precision and instrument identities; it must not change
the initial fiat AccountUnit meaning. Unknown cost basis/quote does not become
zero. Use unique economic-position links to prevent a liability, deposit, or
asset from entering net worth through two representations.

## Shared records and external boundaries

| Boundary | Logical records | Ownership |
| --- | --- | --- |
| Identity/access | local identity, member, invitation, role grant, access revision | Per-space authority; no own server assumed. |
| Encrypted sync | `SpaceKeyEpoch`, `KeyGrant`, `EncryptedEnvelope`, `DeviceAuthorization`, `RecoveryDescriptor`, replica checkpoint, conflict | Security contract controls ciphertext, recipient changes, replay and recovery. |
| Connections | provider profile, scoped credential reference, external account binding, feed checkpoint, source capability | Device/direct adapter; secret references do not contain credentials. |
| Provider actions | action intent, authorization/handoff result, outcome evidence | External execution distinct from accepted money event; eligibility gate required. |
| AI | provider/model profile, consent scope, conversation/run, context manifest, proposal, usage record | Payer user/app explicit; model cannot grant write authority. |
| Statistics/facts | comparison profile, statistical observation/provenance, formula inputs, saved fact | Region/source coverage and personal data basis explicit. `StatisticalObservation` is a global published dataset record: it has no space and no record metadata, and no archive family restores it (the restoring device reads the dataset again). A `SavedFact` pins the snapshot revision it was computed from. Private saved facts stay in local-only spaces; an owner field returns with the saved fact feature. |
| Automation | action/profile definition, binding, invocation, review checkpoint, outcome | Same command identity/version/access rules; no duplicate write authority. |
| App experience | person/app settings, entry defaults (person-wide mode, one scoped account unit per person/space, revision), per-person/per-space dashboard layout, entitlement evidence, reminder definition/delivery state (reminder topics include wait ended, purchase review, and return window) | UI settings separate from shared financial records; purchase does not grant data access. App settings, person settings and entitlement evidence are local singletons without record metadata, revision or owner of an app: they are not synced and not versioned, and the entitlement is re-read from the store. The dashboard layout and the reminder records carry metadata. Settings fields that DESIGN.md names but the records do not hold yet wait for their feature. |
| Backup/export | export job, coverage manifest, encrypted archive descriptor, restore review | Explicit scope and formats; do not export credentials or secret keys as ordinary data. |

Key records contain public identifiers and wrapped key material only. Plain secret
keys stay in Keychain or protected local key storage. Recovery secrets never enter
cloud records. The exact encryption and recovery protocol needs independent evidence
before sync is implemented. See [security and recovery](architecture/security-and-recovery.md).

Retention of local operation receipts:

- **Connection receipts.** The connection store of a book keeps the 4096 newest
  receipts, and always the receipt of the current state of each connection (a book
  has at most 1024 connections). An older receipt leaves the store when a new one
  is accepted. An exact retry of an operation whose receipt left the store is
  refused as a conflict and changes nothing. Source evidence of a connection can
  therefore start at a later revision than the first one.
- **Connections after an access change.** A sync rebuild raises the access generation
  of the book. Connections and receipts of an earlier access generation stay
  readable as evidence, so backup capture does not fail. A connection continues
  only inside the access revision of its last receipt; after a change the person
  starts a new connection.
- **Book selection receipts.** The local registry keeps the 32 newest selection
  receipts. A receipt serves the retry of a selection whose acknowledgement was
  lost; a retry of an older selection is refused as a conflict.
- **Deleted books.** The deletion list of the registry names each deleted book
  whose files are still on disk. When the registry opens, it retires these books
  again, so each store refuses their space until cleanup removes the files. The
  host opens the registry before it opens a store of a book.

Exact transport fields, key management, replica conflict policy and direct-route
capability tests belong to [storage and sync](architecture/storage-and-sync.md)
and [integrations](architecture/integrations.md). Feature inclusion is not proof
that a provider offers a permitted direct route in every target market.

CalculationSnapshot is created from a completed typed calculation. It stores the
common store/access read basis, exact step trace, formula/version, typed query, input IDs and revisions,
cutoff/date basis, reporting currency, accepted rate/price basis, source vintage,
coverage and result. Exact rational values remain exact until an explicit rounding
step. Compare store and access generations before reusing a result as current.
See [the calculation foundation](calculation-foundation.md). Current read projections can be rebuilt. Historical retained
snapshots cannot silently acquire current rates, corrected input, or wider access.
Attachments and sensitive profile/context bodies must follow the same disclosure
scope as their owning records. Secrets remain in secure device storage.

## Query and adapter acceptance

Logical indexes serve real queries: account-unit financial date plus stable ID,
space event financial date, scoped external source identity, operation ID,
occurrence slot, active obligations by due date, funding target, trash expiry,
and typed relationship endpoints. Names/notes may use a local search index
whose access and deletion scope matches the source. Derived caches never become
an independent financial source of truth.

Before selecting SwiftData or another adapter, prove: atomic linked save, checked
precision round-trip, foreign-reference validation, fresh-store reopen, failed
save without partial effect, retry after interrupted acknowledgement, stale edit
conflict, grouped trash/restore, and recoverable reviewed import. Automatic model
sync does not establish these guarantees. Shared encrypted sync has its own
acceptance gate. Model integrity belongs to Core/Application plus Persistence;
UI-only validation is insufficient.

The first persistent slice needs Space, Account/AccountUnit/AccountOpening,
LedgerEvent/components/movements, optional categories/tags/counterparties,
ExchangeRateBasis, attachments/evidence, drafts/import rows, CommandResult,
revision and TrashGroup. Start with these and add later physical aggregates when
their public contracts are implemented. The logical design already defines their
links and invariants. No migration, legacy decoder or compatibility adapter is
permitted before confirmed App Store publication; preserve existing local data.

## Implemented calculation reads

The [financial calculation runtime](remaining-financial-calculations.md) supplies
typed value reads and pure results for all financial families. These are Core
values, not physical database schemas. Reads contain effective terms, linked
actuals, accepted conversion, selections and policies. Results preserve coverage
and exact amounts. A durable adapter must save the complete request evidence
and advance the shared store/access basis when relevant records change.

Additional current-model inputs include dated debt portions, cost-lot disposals,
reviewed card reserve links, explicit bill settlements, plan deposit settlements,
subscription actual links and exact or interval-valued statistical observations.
They use the same scoped identity and lifecycle contracts as the original records.
They do not require an unreleased-format compatibility path.
