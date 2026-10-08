# Evidence

TDD applies to the FX read tests and the funding test. Rows marked "mutation" cover behavior that already works at HEAD; their red result comes from a temporary change of the guard under test, which was reverted before the commit.

| item | test or check | command | red | green |
| --- | --- | --- | --- | --- |
| F169 remainder | FXCredentialFailureTests (3 tests: lockedStoreWithoutACacheIsThrownUnchanged, lockedStoreWithACachedTableIsTheRefreshError, rejectedKeyWithACachedTableStaysUnauthorized) | swift test --jobs 4 -Xswiftc -warnings-as-errors --filter FXCredentialFailureTests | mutation: FXRateService mapped credentialStoreUnavailable to unauthorized; 2 tests failed with 3 issues | 3 tests pass on the unmodified service; no source change needed |
