# Tasks

Each fix has a failing-test task before the fix task. Record real red and green results in evidence.md. All commands run in the `residual-validation` worktree.

## 1. F642 Entry precision for obligation, debt, split-bill and business money

- [ ] 1.1 Add tests: `ObligationTerms` due, `DebtDefinition` principal, `SplitBill` total, `BillShareDefinition` amount, `BusinessAllocationDefinition` share and fixed `ManualTaxRule` amount throw precision loss for 100.005 USD and accept 100.00 USD. Red: all are accepted. Check: `swift test --jobs 4 -Xswiftc -warnings-as-errors --filter 'ResidualEntryPrecisionTests'`.
- [ ] 1.2 Call `requireEntryPrecision` in `Obligations.swift`, `Debt.swift`, `SplitBills.swift` and `Business.swift`. Correct any fixture that used a sub-minor amount and note it in evidence.md. Check: the same filter passes.

## 2. F8 Trashed record update time

- [ ] 2.1 Add a `RecordMetadataTests` case: a trashed state with `updatedAt` before `removedAt` throws `invalidValue("removal timestamp")`, and equal times are accepted. Red: no error is thrown. Check: `swift test --jobs 4 -Xswiftc -warnings-as-errors --filter RecordMetadataTests`.
- [ ] 2.2 Require `updatedAt >= removedAt` in `RecordMetadata.init`. Set `updatedAt` in each fixture the full suite then rejects. Check: the full suite passes.

## 3. F101 Non-finite instants

- [ ] 3.1 Confirm the existing tests `observationValidation`, `attachmentDescriptorValidation` and `reviewTimeMustBeFinite` cover the four fields and pass at HEAD. No code change. Check: `swift test --jobs 4 -Xswiftc -warnings-as-errors --filter 'LedgerEvidenceTests|LedgerCaptureTests'`.

## 4. F97 Reconciliation basis

- [ ] 4.1 Confirm the existing test `reconciliationIsConsistent` rejects an adjustment on a zero difference. Rewrite that test to build the basis without a date basis. TDD is not applicable to the removal itself: the parameter has one valid value, so no observable result changes. Check: `swift test --jobs 4 -Xswiftc -warnings-as-errors --filter LedgerRetainedBasisTests`.
- [ ] 4.2 Remove `dateBasis` from `ReconciliationBasis` and the guard in `LedgerBook.reconciliationAdjustment`. Check: the same filter passes and the build has no warning.

## 5. F612 Accepted event report exclusion

- [ ] 5.1 Add tests for `DraftReviewDetails.annotations(applying:)`: review exclusion alone, rule exclusion alone, both, neither with the note copied. Red: the method does not exist, so the first red run uses a stub that returns default annotations and fails the exclusion expectations. Check: `swift test --jobs 4 -Xswiftc -warnings-as-errors --filter AcceptedAnnotationsTests`.
- [ ] 5.2 Implement the method in `DraftReviewDetails.swift`. Check: the same filter passes.

## 6. Close

- [ ] 6.1 Update `docs/domain-model.md` and `docs/data-model.md` for the changed rules.
- [ ] 6.2 Run the full tests, `./tools/lint.sh`, strict validation and `./tools/check-specs.sh`; confirm a clean tree.
