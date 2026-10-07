# Design

## Context

See proposal.md for motivation. The issue file has 29 entries: 28 confirmed and 1 uncertain (F51). Pure Core code only: no store, network, UI or concurrency change. All types stay immutable and `Sendable`. Pre-release policy applies: no migration, legacy decoder or compatibility shim; every call site changes in the same commit. The foundation fixes (exact 38-digit decimal arithmetic) are already in the base branch, so `Money.adding` fails with a numeric error instead of rounding.

Public test boundaries. Event rules (F49, F60, F73, F120, F50, F802): `LedgerEvent.init`. Book rules (F68, F127, F43, F46, F47, F801, F75): `LedgerBook.init` and `LedgerBook.applying`. Command rules (F51, F67, F800, F77, F748, F64, F48, F70, F61, F58): `CommandIdentity`, `CommandResult.replay`, `TrashGroup.requireRestorable` and `LedgerBook.applying` with a returned book compared by value. Projection rules (F57, F72, F799, F71): `LedgerBook.activity`, `reconcile` and `reconciliationAdjustment`. No test uses `@testable`.

Execution order note. F801 and F47 need records that only the new public initializers of F46 can build. Do the F46 fix first; the other tests in those groups can start earlier.

## Goals / Non-Goals

- Goal: no accepted ledger state that creates money, mis-states a component, or fails its own read; consistent reconstructed state; documented rules for ordering, gaps and clock errors; tests for every guard.
- Non-goal: change `Money`, `ExactDecimal` or other foundation types, or the planning and report engines that consume the ledger.
- Non-goal: add a paired bilateral command, a sync clock model, a product size budget or a cash-neutral deposit retention.

## Decisions

### Transfer and component money (F60, F49, F73)

Today `validateMovementMoney` reconciles each currency group on its net total. A group with offsetting movements passes, and the cross-currency check in `validateTransferPrincipal` skips the sum test. Decision: for `transferPrincipal` and `debtPrincipal`, first net the movements of the component per unit, then compute the total and the received amount from the netted values, and count settlement sides as units with a nonzero net. For a transfer principal with more than one currency, require exactly two groups, one with all units net negative and one with all units net positive, and compare each group's absolute total with the converted component amount. Anything else throws `invalidValue("cross-currency transfer sides")`. Alternatives: reject every second movement on one unit for all purposes (rejected: it changes `assetPrincipal` and `reconciliation`, whose net-only rule is plausible and has no complaint), or require the sum check in `validateTransferPrincipal` (rejected: a valid cross-currency pair has no zero sum). `assetPrincipal` and other purposes keep the net-only rule; the docs gain one sentence saying so. F73: iterate `groups.keys.sorted { $0.code < $1.code }`, which makes the first reported error stable.

### Conversion rate date and basis identity (F120, F127)

Consumers select a rate with `provenance.date <= financialDate` (`ExchangeSelection.select(asOf:)`), so a later rate is invisible to them and breaks the read. Decision: `validateConversions` rejects `provenance.date > dates.financialDate` with `invalidValue("conversion rate date")`. The spec text says the rate preserves the financial date of the operation; "on or before" is the weaker rule that matches consumers and does not reject a rate quoted on the previous business day. F127: the book builds a dictionary from basis ID to basis and throws `duplicateIdentity` when one ID maps to two different values. Identical repeats stay valid, because one captured rate can serve several events of one import. Conservative option chosen: fail on a difference, never merge.

### Debt principal in a foreign currency (F43)

Two layers disagree. Decision: fix the book, not the event. `validateBalancedDebtAccounts` groups the related movements by currency, totals each group in its own currency, and applies the credit-side test to each zero-sum group. Alternative: reject foreign-currency debt principal in the event. Rejected because the product spec says separate foreign-currency parts are valid with accepted evidence, and event validation already supports them.

### Representable totals (F68)

Bounding `Money` magnitude is a foundation change and would affect every area. Decision: `LedgerBook.validateRead` sums, per unit, the absolute values of the effective opening and effective movements, and per currency the amounts of effective components, using `Money.adding`. A sum of absolute values is an upper bound of every partial signed sum at one scale, so if it is representable every balance and activity total is. A numeric error (`precisionLoss` or `outOfRange`) from the sum propagates, so `applying` fails atomically. Trashed records are excluded; a restore re-runs the read and can fail. Cost: one linear pass.

### Reconstructed state (F46, F47, F801)

Decision: make `LedgerCommandRecord.init(command:result:)` and `LedgerTrashEntry.init(group:priorEvents:)` public and throwing. They hold the pair checks that `validateExecution` repeats today (identity equality, group members equal the references owned by prior events, distinct prior IDs, financial effect); the book keeps the cross-checks. Alternative: a factory on `LedgerExecutionState`. Rejected because the pair checks belong to the types. `validateExecution` then adds reverse coverage and result checks. Restore removes the trash entry, so the explicit targets of a restore operation cannot be recomputed from the final state. Therefore the result check is: committed outcome, result ID equal to the operation ID, and committed targets that include the explicit targets of account, unit, opening, event, category, counterparty and removal operations. Revision records: the target resolves to an entity, the record revision is at most the entity revision, the pair of target and revision is unique, the target is in the committed targets of its command, and every committed target has one record. Existing tests that build a book with a trashed event and no group must change to use a removal command.

### Replay binding (F67, F51)

F51 is uncertain. Plan: write the reordered-retry test first. It fails today because `CommandIdentity` compares the array in order, so the fix is justified by the red result. Decision: implement `==` and `hash(into:)` of `CommandIdentity` on the operation ID, digest and the set of expected revisions (targets are already unique, so the set equals the array as a mapping). `CommandResult.replay` then compares identities directly. The init rejects a digest that is empty after trimming whitespace and new lines. The digest is not derived from the payload: `applying` already binds the full typed command, and the standalone check serves adapters that store only the identity. Author device and reason stay in the ledger binding: a retry with another author or reason is a different request, and the conservative result is a conflict, not a silent replay. If a later sync design needs cross-device retries, it must change this rule on purpose.

### Command guard rails (F800)

No code change. The rules already exist and have no test. The spec requirement states them, and each gets one test that asserts the exact error and book equality. A mutation check is part of the evidence: relaxing the expected-revision set test to a subset must make the omitted-revision test fail.

### Performance (F62)

The cost is by design: a complete validated value per command, with no stated size budget. Decision: do not set a budget, because a number would be invented. Replace the repeated linear scans inside the read validators with dictionaries and sets built once per read (accounts and units by ID, journal result IDs, trash group IDs). The new F47 checks need the same indexes. The replay lookup in `applying` stays one linear pass over the journal. `journal + [record]` stays; it is a value copy. A smoke test builds a book with 1,500 events and applies one command; it passes before and after, so no red result is expected, and the check is that the existing suite stays green.

### Detailed history (F77)

Decision: `applying` gives no detailed change to the events of a trash or restore operation, because they change only the lifecycle state (the event snapshot holds component metadata, so equal snapshots cannot detect this), and `detailedChange` returns nil when before equals after. Add `LedgerRevisionSnapshot` cases for unit (account, currency), category (name, parent, applicability) and counterparty (name, roles), because a command that asks for detailed history should get it for every target kind it can write. The reason stays in the journal command; retention of the reason in a revision record is a retention-policy question and is not changed.

### Bilateral side events (F75)

The docs require edit, trash and restore to use the bilateral boundary, and no paired command exists. Decision: fail closed. `applying` rejects an edit where the old or new event is a bilateral side, a trash of such an event, and a restore of a group that contains one, with `invalidState("bilateral side requires a paired command")`. Creation stays allowed, because it is how an adapter commits a side. `LedgerBook` validation requires each pair of correlation and direction at most once among effective events, as `duplicateIdentity`. When the paired command is built, it replaces these checks.

### Trash group identity (F748)

Decision: reject more than one removal operation in one command with `invalidValue("multiple event removals")`, raised in `applying` before any change. Alternative: derive a group ID per operation. Rejected because restore and adapters address a group by the command ID today, and one operation can already name many events, so the limit loses nothing.

### Edit order (F64)

Decision: update helpers replace a record by index when it exists and append otherwise; removal and restore replace events in place. A small private helper `upsert` serves all collections. Equality of books then depends on content and creation order, not on edit history.

### Unit currency and opening unit (F48, F70)

Decision: `updateUnit` throws `invalidState("historical unit currency")` when the currency changes and `unitHasHistory` is true. The `.opening` case throws `invalidState("historical opening unit")` when an existing opening changes unit. `unitHasHistory` already uses the pre-command and the working records, so the order of operations can add protection but not remove pre-command protection; the spec says so. The remaining order dependence (adding history before an account type change fails, after it passes) is kept: it concerns working history only, and the final read validates the result.

### Clock errors (F61)

Decision: fail closed and keep the order check, but give each cause its own error. `rebasedMetadata` throws `invalidValue("command timestamp precedes record update")`. `TrashGroup.requireRestorable` throws `invalidValue("restore before removal")` when the instant is before `removedAt`, and `expired` only at or after `purgeAfter`. Clamping `updatedAt` was rejected: it would invent a time and also move `removedAt`, which fixes the 30-day window. A clock model for synced books is a later design item (security and recovery docs).

### Activity and manifest (F57, F72, F799)

F57: keep global disclosure. An event with no selected date might belong to the period, so the only safe answer is incomplete. The change documents it and tests it. F72: keep all events in the manifest, because staleness detection must see a restore; add the selected-basis date as `.date(name: "<basis>Date")` or `.missing(name:reason:)` for non-financial bases. F799: table-driven tests over every purpose, date basis, boundary days, two currencies and a trashed event, written from the spec table, not from the code.

### Reconciliation (F71)

Decision: add `ledgerGeneration: Revision` to `ReconciliationBasis` (a small edit in `ReconciliationModels.swift`), build the record with the default revision, compare the field in `reconciliationAdjustment`, and remove the `dateBasis` parameter of `reconcile`, which could only throw. The `dateBasis` field of the basis stays for the existing rejection in `reconciliationAdjustment`, which keeps its test.

### Deposit retention (F50)

The docs say retention becomes cost through a separate settlement and that paid equals returned plus retained plus outstanding exposure. They do not say that retention is a new cash movement. A cash-neutral form needs a deposit-held unit model and changes in `PlanActualState`, `FundingUseResolution` and `CashRetentionModels`, which other areas own. Conservative option: no acceptance change. The ledger keeps retention as a debit on the unit that held the money, and the new tests and the doc sentence say that booking it on cash after a cash exposure outflow reduces cash twice. The open item for the planning area is reported in the handoff.

### Category applicability (F58)

The finding lists category applicability, but no rule says what a mismatch does. A test would invent the rule. Not changed; reported as an open product question.

### Test-gap groups (F816, F58, F802)

F816: rename `correctionAndSeparatePurchase` to what it checks, two separate purchases. The correction rule has tests in `replacementAndReplay`. The four other tests of F816 are in other areas and are reported. F58: tests for exposure, return and retention events, the multi-removal rejection, and the clock errors. F802: replace each `(any Error).self` matcher with the exact `DomainValidationError`, and add one test per unnamed branch: debit and credit direction, transfer amount, principal settlement sides, mixed-denomination component.

## Acceptance scenarios

The scenarios are in `specs/ledger-models/spec.md`. Red results are expected for F60, F49, F120, F127, F43, F68, F46, F47, F51, F75, F748, F64, F48, F70, F61, F77, F71, F72 and F73 (F73 is red only when the per-process hash order puts the later code first; run the test in several processes, and if it cannot be made to fail, record it as a missing-evidence test). F801, F800, F799, F816, F58, F802, F57 and F62 are test-gap or behavior-pinning groups; a green first run is expected and is recorded as such. A mutation check proves at least one guard test per group.

## Validation and risks

Run the focused suites after each slice, then the full suite with warnings as errors, `./tools/lint.sh` and strict validation. TDD is not applicable to the documentation edits. Risks: existing fixtures may build books with a trashed event but no group, a foreign basis dated after the event, or reused basis IDs; they change in the same commit as the rule. Simulator, UI and device checks are not run.
