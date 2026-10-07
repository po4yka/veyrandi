# Evidence

Record each behavior test with its real command and observed red and green result. Mark test-gap and documentation items with the check used instead of a red result.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F67 | blankDigestRejected, replayIgnoresRevisionOrder | swift test --filter LedgerRecoveryTests | 3 digest cases returned an identity; reordered != identity and replay threw conflict | 9 tests passed |
| F68 | unrepresentableTotalFailsAtomically, representableTotalsPass, trashedOversizedEventDoesNotCount | swift test --filter LedgerBookCommandSafetyTests | the second 38-digit expense and the restore were accepted (no error thrown) | 6 tests passed |
| F127 | basisIDIsUniqueByValue | swift test --filter ManualExchangeRateTests | two events with one basis ID and rates 1.10 and 1.20 built a book | 5 tests passed; identical shared basis still passes |
