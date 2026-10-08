# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to items already done and to the date basis removal; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F642 | ResidualEntryPrecisionTests.subMinorUnitAmountsAreRejected, minorUnitAmountsAreAccepted | swift test --jobs 4 -Xswiftc -warnings-as-errors --filter ResidualEntryPrecisionTests | 6 issues: no precisionLoss thrown for obligation due, debt principal, split bill total, bill share, business share, fixed manual tax (the accept test passed) | 2 tests passed; full suite then had 1 failure, fixed below |

F642 fixture note: `DebtPayoffCalculationTests.subMinorDebtCannotBecomeCompletedThroughDisplayRounding` built a debt with principal 0.004 USD, which entry precision now rejects (`precisionLoss`). The assertion is unchanged (a balance below one minor unit is not completed). The setup now uses principal 0.01 and a waiver of 0.006, which leaves the same exact 0.004 balance. Full suite after the fix: see the final line of this file.
| F8 | RecordMetadataTests.trashedUpdateCannotPrecedeRemoval | swift test --jobs 4 -Xswiftc -warnings-as-errors --filter RecordMetadataTests | 2 expectations failed: no error for updatedAt before removedAt (explicit and defaulted updatedAt) | passes; full suite 1637 tests passed after fixtures use `RecordMetadata.fixture`, which sets updatedAt to the removal time of a trashed state (Tests/VeyrandiCoreTests/Primitives/RecordMetadataFixture.swift, 61 test files); recovery window already one constant, pinned by `recoveryWindow` and `LedgerRecoveryTests` (purgeAfter - removedAt == 2_592_000) |
