# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to documentation-only items; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F139 | FXCapabilitiesTests | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FXCapabilitiesTests` | compile failure: `rateKinds(variant:)` missing (API absent) | 5 tests pass; `rg supportsDate\|supportsRange` finds nothing |
| F158 | FXCacheTests.queriesThatDifferOnlyInCurrenciesShareOneSlot, offlineFallbackServesAWiderCurrencySet | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FXCacheTests` | slot test: load returned nil; fallback test: threw `.transport` | both pass after `FXCacheKey` |
| F154 | FXQueryTests.providerNameCaseDoesNotChangeIdentity | `swift test --jobs 3 --filter FXQueryTests` (upper-casing temporarily removed) | 3 issues: variants and cache keys differ | passes; full `swift test` green (525 + 17 tests) |
| F788 | FXCacheTests: invalidCapacity, boundaryCapacity, tableOfAnotherSource, olderTable, overwritingAKey, ignoredOlderSave | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FXCacheTests` | all green on unchanged code, including the ignored-older-save case (it only matters for an existing key, which never evicts); defect real as a test gap | green after the cache rewrite too |
| F143 | FXCacheTests.fullCacheEvictsTheLeastRecentlyUsedEntryEvenWhenRetrievalTimesAreEqual, recentlyLoadedEntrySurvivesEviction... | same | 6 issues (random victim) and 2 issues (oldest retrieval evicted although just loaded) | pass; use counter makes ties impossible |
| F147 | FXCacheTests.emptyTableDoesNotReplaceCachedEvidence, emptyTableIsStoredWhenNothingIsCached, emptyFetchIsReturnedButDoesNotHideLaterCacheFallback | same | empty table replaced the cached rows | pass |
| F160 | FXCoalescingTests (6 tests, gated provider) | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FXCoalescingTests` | 8 issues: provider called twice for identical reads, waiter cancellation not propagated | 6 tests pass, 5 repeated runs stable; `swift build` shows no concurrency warning |
| F161 | FXPeriodBoundsTests (4 tests, recording provider) | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FXPeriodBoundsTests` | 7 issues: future date and range start reached the provider; unclamped range key | 4 tests pass |
| F130 | FXCacheFailureTests.failedCacheSaveKeepsTheFreshNetworkTable | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FXCacheFailureTests` | 3 issues: origin cache, refresh error set, older table returned | passes; save failure is non-fatal |
| F137 | FXFailureMappingTests.untypedProviderErrorIsAnInvalidResponse, typedProviderErrorSurvivesAFailingCacheLoad | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FXFailureMappingTests` | threw `.transport` and the cache `LoadFailure` | both pass |
| F159 | FXFailureMappingTests.cancellationDuringTheCacheFallbackDoesNotReturnTheCachedTable | same | the read returned the cached table after the cancel | passes; `CancellationError` thrown |
| F132 | FXLatestCutoffTests (7 cases), FXUTCStampTests | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'FXLatestCutoffTests\|FXUTCStampTests'` | compile stub for `stampsUTCDay` returning false; 12 issues: UTC-stamped next-day rows unavailable, capability flags false | all pass; dated sources, tbcOfficial and date reads still exclude next-day rows |
