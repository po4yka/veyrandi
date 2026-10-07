# Tasks

Groups follow the issue order of the review file `ledger-core.json`. Each behavior group has a failing-test task, then a fix task; record the real red and green results in evidence.md. A test-gap group has test tasks only. All commands run in the `fix-ledger-core` worktree. Order note: tasks 3.2 and 4.1 build records with the public initializers made in task 7.2, so do 7.1 and 7.2 before them. Where a first run is green on unchanged code, say so in evidence.md instead of weakening the test.

## 1. F67 Replay identity digest and order

- [x] 1.1 F67: Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerRecoveryTests.swift`: whitespace-only and newline-only digests fail with `invalidValue("payload digest")`; `CommandResult.replay` returns the outcome for the same expected revisions in another order; a reused digest with a changed set conflicts. Red.
- [x] 1.2 F67: Trim-check the digest in `CommandIdentity.init` and give `CommandIdentity` set-based `==` and `hash(into:)` in `CommandRecoveryModels.swift`; make `replay` compare identities. Check: focused `LedgerRecoveryTests`.

## 2. F68 Representable totals

- [x] 2.1 F68: Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerBookCommandSafetyTests.swift`: a second expense whose sum with the first needs more than 38 significant digits fails with `precisionLoss` and leaves the book equal; ordinary totals pass; a trashed oversized event does not count and its restore fails atomically. Red.
- [x] 2.2 F68: Add the per-unit absolute sum and per-currency component sum to `validateRead` in `LedgerBookValidation.swift`. Check: focused `LedgerBookCommandSafetyTests`.

## 3. F801 Reconstructed read integrity tests

- [x] 3.1 F801: Add negative tests in a new `Tests/VeyrandiCoreTests/Ledger/LedgerReadIntegrityTests.swift` for reads built with `LedgerBook.init` alone: removed unit account, removed opening unit, removed movement unit, removed counterparty and removed category on an effective event, rewound generation, balanced debt movement without a credit side. Assert each exact `DomainValidationError`. Expected: green on unchanged code (the guards exist); record that, and run one mutation check that deleting a guard turns its test red. (green on first run; prior-effects case is covered at the LedgerTrashEntry initializer by F46)
- [x] 3.2 F801: Add record-based tests in the same file after task 7.2: a trash entry with wrong prior or current effects, a missing removal command, a missing revision command. Same expectation. (green on first run; prior-effects case is covered at the LedgerTrashEntry initializer by F46)

## 4. F47 Reconstructed state consistency

- [x] 4.1 F47: Add tests in `LedgerReadIntegrityTests.swift`: a trashed event with no group, an event covered by two groups, a result whose ID differs from the operation ID, a non-committed outcome, a result missing an explicit command target, a revision record above the entity revision, a duplicate revision record, a record whose target is not committed by its command, and a committed target without a record. Red.
- [x] 4.2 F47: Add reverse coverage, result checks and revision checks to `validateExecution` in `LedgerBookRetainedState.swift`. Fix any existing fixture that builds a trashed event without a group by using a removal command. Check: focused `LedgerReadIntegrityTests` and the whole `Ledger` folder.

## 5. F127 Exchange basis identity

- [x] 5.1 F127: Add tests in `Tests/VeyrandiCoreTests/Ledger/ManualExchangeRateTests.swift`: two events with one basis ID and different rates fail with `duplicateIdentity`; two events with one identical basis pass. Red for the first.
- [x] 5.2 F127: Check basis ID uniqueness by value in `LedgerBookValidation.swift`. Check: focused `ManualExchangeRateTests`.

## 6. F43 Foreign-currency debt principal

- [x] 6.1 F43: Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerTransferTests.swift`: a 100 EUR debt principal with -110 USD on cash and +110 USD on a credit account and a 1.10 basis builds a book; a zero-sum USD pair between two non-credit units fails with `invalidValue("balanced debt credit side")`. Red: the first throws `currencyMismatch`.
- [x] 6.2 F43: Group by currency in `validateBalancedDebtAccounts`. Check: focused `LedgerTransferTests`.

## 7. F46 Public record initializers

- [x] 7.1 F46: Add tests in `Tests/VeyrandiCoreTests/Ledger/LedgerRecoveryTests.swift`, outside any `@testable` import: rebuild a book from independently built `LedgerCommandRecord` and `LedgerTrashEntry` values (copied field by field from an applied book) and assert replay returns the prior outcome and restore works; a record with a different result identity, a result ID that differs from the operation ID, or a trash entry with mismatched members, duplicate prior events or a removed prior event throws. Red: compile failure on the initializers.
- [x] 7.2 F46: Add public throwing initializers to `LedgerCommandRecord` and `LedgerTrashEntry` in `LedgerCommand.swift`, and drop the duplicate pair checks from `validateExecution`. Check: focused `LedgerRecoveryTests`.

## 8. F51 Replay binding of an equivalent retry (uncertain)

- [x] 8.1 F51: Add a test in `LedgerBookCommandSafetyTests.swift` first: apply a command with two expected revisions, rebuild the same command with the expected revisions reversed, and retry. Expect `replayed == true` and an unchanged book. Also assert that a changed author device and a changed reason conflict. Fix only if the first assertion is red. (fixed by the set-based identity of F67)
- [x] 8.2 F51: If red, the set-based identity from task 1.2 is the fix; record that no separate production change is needed. If green without it, record that F51 did not reproduce and stop. (fixed by the set-based identity of F67)

## 9. F800 Command guard rail tests

- [x] 9.1 F800: Add one test per guard in `LedgerBookCommandSafetyTests.swift` (empty command, duplicate target, omitted and extra expected revision, empty removal, missing event, already removed event, restore of a missing group, correction of a removed event, direct removed record, earlier command instant, restore conflict). Assert the exact error and that the original book is equal. Expected: green; run a mutation check that relaxing the set-equality guard to a subset turns the omitted-revision test red. (green on first run; mutation check recorded in evidence.md)

## 10. F62 Validator cost

- [x] 10.1 F62: Add a smoke test in `LedgerBookExecutionTests.swift`: a book with 1,500 events and 1,500 journal records accepts one more command. Expected: green before and after; record that no red is possible without a time assertion, and that no time budget is set. (green on first run, 1.972 s)
- [x] 10.2 F62: Replace repeated linear scans in `LedgerBookValidation.swift` and `LedgerBookRetainedState.swift` with dictionaries and sets built once per read. Check: whole `Ledger` folder green; measure the smoke test before and after and record both times. (0.243 s after)

## 11. F77 Detailed history

- [x] 11.1 F77: Add tests in new `LedgerDetailedHistoryTests.swift` (the execution test file is near its size limit): a unit, category and counterparty edit with `detailedHistory: true` records a before and after snapshot; a trash and a restore with `detailedHistory: true` record no detailed change. Red.
- [x] 11.2 F77: Add the three snapshot cases to `LedgerRevisionSnapshot`, skip equal snapshots in `detailedChange`, and give trash and restore targets no detailed change in `applying`. Check: focused `LedgerBookExecutionTests` and `ManualConversionLedgerTests`.

## 12. F75 Bilateral side events

- [x] 12.1 F75: Add tests in `LedgerBookTransferExecutionTests.swift`: trash, edit and restore of a bilateral side event fail with `invalidState("bilateral side requires a paired command")`; turning a local event into a side event fails; creating a side event succeeds; two effective events with one correlation and direction fail with `duplicateIdentity`. Red.
- [x] 12.2 F75: Reject those operations in `LedgerCommandExecution.swift` and `LedgerCommandRecovery.swift`, and add the correlation uniqueness check to `LedgerBookValidation.swift`. Check: focused `LedgerBookTransferExecutionTests` and `LedgerTransferTests`.

## 13. F748 Two removal operations

- [x] 13.1 F748: Add tests in `LedgerBookCommandSafetyTests.swift`: a command with two `.trashEvents` operations over disjoint events fails with `invalidValue("multiple event removals")` and leaves the book equal; one operation naming both events creates one group. Red: the first fails with `duplicateIdentity`.
- [x] 13.2 F748: Add the guard before any change in `applying`. Check: focused `LedgerBookCommandSafetyTests`.

## 14. F64 Edit order

- [x] 14.1 F64: Add tests in new `LedgerEditOrderTests.swift`: editing the first of two units, accounts, openings, events, categories and counterparties keeps list order; `balances(asOf:)` keeps unit order; a trash and restore keeps event positions; a book built by create and edit equals a book built once. Red.
- [x] 14.2 F64: Replace `removeAll` plus `append` with an in-place `upsert` helper in `LedgerCommandWorkingRead.swift` and `LedgerCommandRecovery.swift`. Check: whole `Ledger` folder.

## 15. F48 Unit currency and opening unit

- [x] 15.1 F48: Add tests in `LedgerAccountTypeAuditTests.swift`: a command that changes a unit currency and rewrites its opening and events fails with `invalidState("historical unit currency")`; an unused unit can change currency; moving an existing opening to another unit fails with `invalidState("historical opening unit")`. Red.
- [x] 15.2 F48: Add both guards in `LedgerCommandWorkingRead.swift`. Check: focused `LedgerAccountTypeAuditTests`.

## 16. F70 Operation order and error

- [x] 16.1 F70: Add tests in `LedgerAccountTypeAuditTests.swift`: a currency change on a unit with pre-command history reports `invalidState("historical unit currency")` and not `currencyMismatch`, in both operation orders; pre-command history protects the unit even when an earlier operation moves the movement away. Red for the error name; the order test pins the existing rule.
- [x] 16.2 F70: One extra production guard before the operations (order independence of the history error), beyond task 15.2. Update the wording in `docs/data-model.md` so it says history is measured on the pre-command and working records. TDD is not applicable to the sentence.

## 17. F61 Clock errors

- [x] 17.1 F61: Add tests in `LedgerBookCommandSafetyTests.swift` and `LedgerRecoveryTests.swift`: a command before the record update fails with `invalidValue("command timestamp precedes record update")`; a restore before removal fails with `invalidValue("restore before removal")`; a restore at `purgeAfter` still fails with `expired`; a restore at `removedAt` succeeds. Red for the two messages.
- [x] 17.2 F61: Change the messages in `rebasedMetadata` and split the guard in `TrashGroup.requireRestorable`. Check: focused `LedgerRecoveryTests` and `LedgerBookExecutionTests`.

## 18. F120 Conversion rate date

- [x] 18.1 F120: Add tests in `ManualExchangeRateTests.swift`: a basis dated after the financial date fails with `invalidValue("conversion rate date")`; dated on the date and before pass. Red.
- [x] 18.2 F120: Add the date check in `validateConversions`. Fix fixtures that used a later rate date. Check: focused `ManualExchangeRateTests`, `ManualConversionLedgerTests`, and the report and plan suites that build converted events.

## 19. F49 Principal movement netting

- [x] 19.1 F49: Add tests in `LedgerTransferTests.swift`: transfer principal 100 EUR with A -100, A +50, B +50 fails with `invalidValue("transfer amount")`; a debt principal with the same shape fails; plain A -100, B +100 passes; an asset principal and a reconciliation keep the net-only rule. Red for the first two.
- [x] 19.2 F49: Net per unit in `validateMovementMoney` for the two principal purposes. Add one sentence about the net-only purposes to `docs/domain-model.md`. Check: focused `LedgerTransferTests` and `LedgerBookTransferExecutionTests`.

## 20. F73 Currency group order

- [x] 20.1 F73: Add a test in `LedgerBoundaryTests.swift` that builds an event with one invalid EUR group and one invalid USD group and asserts the EUR error; run it in five separate processes. Red only when hash order differs; if no run is red, record it as missing evidence.
- [x] 20.2 F73: Iterate the groups in ascending currency code order. Check: focused `LedgerBoundaryTests` repeated five times.

## 21. F60 Cross-currency transfer shape

- [x] 21.1 F60: Add tests in `LedgerTransferTests.swift`: EUR A -100, EUR B +100 and USD C +110 with a 1.10 basis fails with `invalidValue("cross-currency transfer sides")`; the second review example (USD +200 B, -90 C) and a three-currency shape fail; EUR A -100 and USD C +110 passes; two outgoing EUR units with one USD incoming unit pass. Red for the first.
- [x] 21.2 F60: Add the two-group, one-out, one-in rule to `validateMovementMoney`. Check: focused `LedgerTransferTests`, `ManualConversionLedgerTests`, and `LedgerBookTransferExecutionTests`.

## 22. F50 Retained deposit

- [x] 22.1 F50: Add tests in `LedgerBoundaryTests.swift`: a depositExposure out of cash, a depositReturn into cash, and a retainedDeposit debited from a separate deposit-holding unit are accepted and change cash by -500 and +300 only; a retainedDeposit with a positive movement fails with `invalidValue("debit component direction")`. Expected: green; they pin the debit rule and give the missing coverage.
- [x] 22.2 F50: Add the representation paragraph to `docs/domain-model.md` (debit on the unit the caller picks, double reduction on cash, cash-neutral model open with a TODO(author) for the planning area) and pin the holding unit balance in `depositMovements`. Record the open planning item in evidence.md. TDD is not applicable to the sentence.

## 23. F57 Missing date disclosure

- [x] 23.1 F57: Add a test in `LedgerBookProjectionTests.swift` (done in `LedgerActivityTests.swift`): a ledger with one event lacking a bank booking date is incomplete for a period that contains its financial date and for one that does not; the financial basis is complete. Expected: green; it pins the stated rule.
- [x] 23.2 F57: Document the global disclosure in `docs/financial-engines.md`. TDD is not applicable to the sentence.

## 24. F72 Activity manifest dates

- [x] 24.1 F72: Add tests in `LedgerBookProjectionTests.swift`: for each non-financial basis, every manifest entry carries that basis date or `.missing(name:reason:)`; the financial basis keeps its single date value; a trashed event stays listed. Red for the non-financial bases.
- [x] 24.2 F72: Add the selected-basis value in `LedgerProjection.swift`. Check: focused `LedgerBookProjectionTests`.

## 25. F799 Activity classification tests

- [x] 25.1 F799: Add table-driven tests in `LedgerBookProjectionTests.swift` from the spec table: every component purpose, interest in both directions, all four date bases, events on and just outside both boundary days of a multi-day period, two currencies, and a trashed event. Expected: green; run mutation checks (swap the interest branches, drop the fee case, change the bank value day mapping) and record each turns a test red.

## 26. F71 Reconciliation freshness

- [x] 26.1 F71: Add tests in `LedgerBookProjectionTests.swift` and `LedgerRetainedBasisTests.swift`: a reconciliation keeps `ledgerGeneration` in its basis and revision `.initial`; a stale generation conflicts; `reconcile` has no date basis parameter (the old bank value call is removed); a retained basis with a non-financial date basis still conflicts. Red: compile failure on the new field.
- [x] 26.2 F71: Add `ledgerGeneration` to `ReconciliationBasis`, drop the `dateBasis` parameter of `reconcile`, and compare the field in `reconciliationAdjustment`. Update `docs/business-models.md` if it lists the signature. Check: focused `LedgerBookProjectionTests` and `LedgerRetainedBasisTests`.

## 27. F816 Mislabelled tests

- [x] 27.1 F816: Rename `correctionAndSeparatePurchase` in `LedgerBalanceTests.swift` to name its two separate purchases, and cite `replacementAndReplay` for the correction rule. No behavior change; TDD is not applicable.
- [x] 27.2 F816: Record in evidence.md that the four tests in `LifeBoundaryTests`, `AssetValuationCalculationTests`, `BusinessCalculationTests` and `RemainingPlanRegressionTests` belong to other areas.

## 28. F58 Execution path tests

- [x] 28.1 F58: Add tests in `LedgerBookExecutionTests.swift` for a depositExposure event applied and trashed with its group restored, and for the clock errors of group 17 through a restore command. Group 13 covers multi-removal. Record that category applicability is not tested because no rule states a mismatch result.

## 29. F802 Exact validation errors

- [x] 29.1 F802: Replace each `(any Error).self` matcher in `LedgerBoundaryTests.swift` with the exact error (`invalidValue("classification total")` or the actual text, `missingReference("accepted conversion basis")`, `invalidValue("component movement amount")`, the zero movement error), and add one test per unnamed branch: `debit component direction`, `credit component direction`, `transfer amount`, `principal settlement sides`, `mixed-denomination component needs separate parts`. Expected: green; run a mutation check that deleting the direction check turns its test red.

## 30. Documentation and integration

- [ ] 30.1 Update `docs/domain-model.md`, `docs/financial-engines.md` and `docs/business-models.md` for every rule listed in the tasks above; check links with `git diff --check`.
- [ ] 30.2 Run the full suite: `swift test --jobs 3 -Xswiftc -warnings-as-errors 2>&1 | grep -E 'Test run with|failed|error:' | head -40`.
- [ ] 30.3 Format the changed Swift files with `xcrun swift-format format -i`, then run `./tools/lint.sh`.
- [ ] 30.4 Run `./tools/openspec.sh validate fix-review-ledger-core --strict --no-interactive` and record the results, including the unrun Simulator lanes.
