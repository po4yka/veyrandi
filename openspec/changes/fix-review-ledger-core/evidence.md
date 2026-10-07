# Evidence

Record each behavior test with its real command and observed red and green result. Mark test-gap and documentation items with the check used instead of a red result.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F67 | blankDigestRejected, replayIgnoresRevisionOrder | swift test --filter LedgerRecoveryTests | 3 digest cases returned an identity; reordered != identity and replay threw conflict | 9 tests passed |
| F68 | unrepresentableTotalFailsAtomically, representableTotalsPass, trashedOversizedEventDoesNotCount | swift test --filter LedgerBookCommandSafetyTests | the second 38-digit expense and the restore were accepted (no error thrown) | 6 tests passed |
| F127 | basisIDIsUniqueByValue | swift test --filter ManualExchangeRateTests | two events with one basis ID and rates 1.10 and 1.20 built a book | 5 tests passed; identical shared basis still passes |
| F43 | foreignDebtPrincipal | swift test --filter LedgerTransferTests | book build threw currencyMismatch for 100 EUR principal with -110/+110 USD | 6 tests passed; zero-sum USD pair without a credit unit throws balanced debt credit side |
| F46 | rebuildFromIndependentRecords, commandRecordPairChecks, trashEntryPairChecks | swift test --filter LedgerRecoveryTests | the two types had only internal memberwise initializers, so the tests (no @testable) did not compile; after the fix, removing the identity, result-ID, distinct-prior and financial-effect guards turned 2 tests red | 12 tests passed |
| F801 | LedgerReadIntegrityTests (10 tests: removed unit account, opening unit, movement unit, counterparty, category, balanced debt, rewound generation, trash current effects, missing removal command, missing revision command) | swift test --filter LedgerReadIntegrityTests | test gap: green on first run, the guards already exist | 10 tests passed; mutation: disabling the movement-unit, balanced-debt and generation guards turned 3 tests red. Wrong prior trash effects are now rejected by the LedgerTrashEntry initializer (F46 test trashEntryPairChecks) |
