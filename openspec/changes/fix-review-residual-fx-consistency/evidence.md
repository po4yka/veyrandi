# Evidence

TDD applies to the FX read tests and the funding test. Rows marked "mutation" cover behavior that already works at HEAD; their red result comes from a temporary change of the guard under test, which was reverted before the commit.

| item | test or check | command | red | green |
| --- | --- | --- | --- | --- |
| F169 remainder | FXCredentialFailureTests (3 tests: lockedStoreWithoutACacheIsThrownUnchanged, lockedStoreWithACachedTableIsTheRefreshError, rejectedKeyWithACachedTableStaysUnauthorized) | swift test --jobs 4 -Xswiftc -warnings-as-errors --filter FXCredentialFailureTests | mutation: FXRateService mapped credentialStoreUnavailable to unauthorized; 2 tests failed with 3 issues | 3 tests pass on the unmodified service; no source change needed |
| Cache write paths | FXCacheWritePathTests (4 tests: failedRefreshWritesNothingAndLeavesTheCachedTable, tableOfAnotherSourceIsNotSavedAndIsNotAResult, olderRefreshResultDoesNotReplaceTheNewerCachedTable, emptyRefreshResultDoesNotReplaceCachedObservations) | swift test --jobs 4 -Xswiftc -warnings-as-errors --filter FXCacheWritePathTests | mutation, one per guard: save also on failure (1 issue); fetched-source guard removed (2 issues); older-table guard removed (2 issues); empty-table guard removed (1 issue) | 4 tests pass on the unmodified service; no source change needed |
| F158 | confirmation, no new test: FXCacheTests.queriesThatDifferOnlyInCurrenciesShareOneSlot, offlineFallbackServesAWiderCurrencySet, FXCoalescingTests.readsThatDifferOnlyInCurrenciesShareOneFetchAndKeepTheirOwnCoverage, FXQueryTests.providerNameCaseDoesNotChangeIdentity | rg -n 'cacheKey' Sources/VeyrandiApplication/Exchange/FXQuery.swift; git log -1 689c584 | n/a (not reproduced) | FXCacheKey holds source, period and variant only; commit 689c584 removed the currency set; the four tests pass in the full run |
| Funding exchange selection | FundingEngineBoundaryTests.fundingReadRejectsASecondRateForOneOrderedPair; GoalProgressBoundaryTests.directContextRateWinsOverANonReciprocalSameDayInverse and unequalSameDayContextRatesOfOneOrientationConflict; existing FundingEngineBoundaryTests.directRateWinsOverNonReciprocalSameDayInverseAtEvaluation | swift test --jobs 4 -Xswiftc -warnings-as-errors --filter 'FundingEngineBoundaryTests\|GoalProgressBoundaryTests' | mutation, one per rule: inverted quote preferred over direct (2 issues, including the existing test); conflict check disabled (1 issue); ordered-pair uniqueness removed (1 issue) | 38 tests pass on the unmodified code; no source change needed. A first draft of the test expected a conflict from FundingEngine.evaluate and got duplicateIdentity, which showed that the funding read rejects the second same-orientation rate before selection |

## Final gate

All commands ran in the residual-fx-consistency worktree on the final tree.

| command | result |
| --- | --- |
| swift test --jobs 4 -Xswiftc -warnings-as-errors | pass: 1637 tests in 262 suites, plus 178, 91 and 9 tests in the other targets; no issues |
| ./tools/lint.sh | pass, exit 0 |
| ./tools/openspec.sh validate fix-review-residual-fx-consistency --strict --no-interactive | valid |
| ./tools/check-specs.sh | 31 passed, 1 failed. This change passes. The failure is the archived change 2026-10-08-fix-review-reporting-ui-app (2 incomplete tasks, 60/62), which this branch does not touch; it is also present on origin/main |
