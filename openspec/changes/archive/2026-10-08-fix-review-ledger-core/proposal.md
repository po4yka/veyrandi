# Proposal

## Why

A code review of the ledger-core area (ledger book, commands, execution, recovery, events, validation and projection in VeyrandiCore) produced 29 findings. 28 are confirmed and 1 is uncertain. The most serious ones show that the ledger accepts an event that creates money (cross-currency transfer with a netted side), accepts movements that disagree with their component amount, accepts a conversion rate that report engines later reject, lets one side of a bilateral transfer be trashed alone, and builds a book that its own read validation rejects. Other findings show weak replay binding, missing consistency checks on reconstructed state, edit-order dependence, and large gaps in tests for the guard rails, activity classification and validation messages.

## What Changes

- Reject a cross-currency transfer principal that is not exactly one outgoing and one incoming currency side, and net principal movements per unit before comparing the received amount, so offsetting movements cannot hide a wrong effect. Validate currency groups in a fixed order. (F60, F49, F73)
- Accept a conversion rate only when its date is on or before the event financial date, and require one basis ID to carry one rate across the whole book. (F120, F127)
- Make the book read accept what event validation accepts for debt principal with foreign-currency movements, by totalling each currency in its own currency. (F43)
- Reject a book or command whose per-unit balance totals or per-currency component totals cannot be represented. (F68)
- Add validating public initializers for `LedgerCommandRecord` and `LedgerTrashEntry`, and add reverse coverage of trashed events, result identity, committed outcomes and revision records to the reconstructed-read validation. (F46, F47)
- Make replay binding robust: reject a blank payload digest and compare expected revisions as a set. Keep author device and reason in the binding. (F67, F51)
- Reject edit, trash and restore of a bilateral side event in the single-book path, and require each correlation and direction at most once among effective events. (F75)
- Reject more than one `.trashEvents` operation in one command with an explicit error instead of a misleading duplicate identity. (F748)
- Replace edited records in place so list order and book equality do not depend on edit history. (F64)
- Reject a currency change for a unit that has history and a move of an existing opening to another unit, with explicit errors. (F48, F70)
- Report clock skew with its own errors: a command earlier than the record update and a restore before removal no longer report a generic value error or `expired`. The ledger still fails closed. (F61)
- Skip a detailed history change when before equals after, and add snapshots for unit, category and counterparty edits. (F77)
- State and test that missing alternate dates are disclosed for every period, record the selected-basis date in the activity manifest, and test activity classification. (F57, F72, F799)
- Carry the book generation in `ReconciliationBasis` instead of the record revision, and remove the meaningless `dateBasis` parameter of `reconcile`. **BREAKING**: `LedgerBook.reconcile(unit:asOf:statement:dateBasis:at:)` loses `dateBasis`, and `ReconciliationBasis.init` gains `ledgerGeneration`. (F71)
- Index entities by ID in the read validators instead of repeated linear scans. No size budget is set. (F62)
- Record the retained-deposit representation as an open product decision, and pin the current debit rule with tests. No acceptance change. (F50)
- Add the missing tests, rename a test that does not check its stated rule, and replace generic error matchers with exact errors. (F801, F800, F816, F58, F802)

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `ledger-models`: ADDED requirements for replay identity comparison, representable ledger totals, reconstructed ledger consistency, unique exchange basis identity, foreign-currency debt principal, command guard rails, detailed history changes, bilateral side events, single trash removal per command, stable edit order, stable historical unit currency, command clock errors, conversion rate date, principal movement netting, cross-currency transfer shape, deterministic movement validation, deposit component directions, missing date disclosure, activity manifest dates, activity classification and reconciliation freshness. No existing requirement text changes.

## Impact

Sources in `Sources/VeyrandiCore/Domain/Ledger/` (`LedgerBook*.swift`, `LedgerCommand*.swift`, `LedgerEvent*.swift`, `LedgerProjection.swift`, `CommandRecoveryModels.swift`) and tests in `Tests/VeyrandiCoreTests/Ledger/`. One small edit outside the owned files: `ReconciliationModels.swift` (new `ledgerGeneration` field, F71). Docs: `docs/domain-model.md`, `docs/financial-engines.md` and `docs/business-models.md` where a rule changes. No new production dependency, target, migration or compatibility path. The app is unpublished, so the breaking API changes update every call site and test directly.

Not changed here: the planning-side treatment of `retainedDeposit` in `PlanActualState` and the category applicability rule. Both need a product decision, and the design records them as open items. Four tests named in F816 live in other areas (Life, Capital, FinancialCalculations, Planning) and are reported to the orchestrator.
