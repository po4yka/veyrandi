# Evidence

Record each behavior test with its real command and observed red and green result. Mark test-gap and documentation items with the check used instead of a red result.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F67 | blankDigestRejected, replayIgnoresRevisionOrder | swift test --filter LedgerRecoveryTests | 3 digest cases returned an identity; reordered != identity and replay threw conflict | 9 tests passed |
