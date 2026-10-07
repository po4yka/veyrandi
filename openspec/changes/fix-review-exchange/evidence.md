# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to documentation-only items; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F139 | FXCapabilitiesTests | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FXCapabilitiesTests` | compile failure: `rateKinds(variant:)` missing (API absent) | 5 tests pass; `rg supportsDate\|supportsRange` finds nothing |
| F158 | FXCacheTests.queriesThatDifferOnlyInCurrenciesShareOneSlot, offlineFallbackServesAWiderCurrencySet | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter FXCacheTests` | slot test: load returned nil; fallback test: threw `.transport` | both pass after `FXCacheKey` |
| F154 | FXQueryTests.providerNameCaseDoesNotChangeIdentity | `swift test --jobs 3 --filter FXQueryTests` (upper-casing temporarily removed) | 3 issues: variants and cache keys differ | passes; full `swift test` green (525 + 17 tests) |
