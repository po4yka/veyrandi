# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to dead-field removal and documentation-only items; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F121 | none (dead-field removal, TDD not applicable) | `rg netWorth Sources Tests`; `swift build --build-tests --jobs 3 -Xswiftc -warnings-as-errors` | field read nowhere outside AccountModels.swift | build complete, rg finds nothing |
| F94 | `LedgerAccountPolicyTests.liquidFundingRejectedForNonCashTypes` | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'LedgerAccountPolicyTests\|FundingEngineBoundaryTests\|LedgerAccountTypeAuditTests'` | credit and investment with liquidFunding accepted (2 issues) | 18 tests in 3 suites passed |
| F114 | `LedgerBalanceTests.bookBalancesMatchPerUnitBalances` (characterization) | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'LedgerBalanceTests\|LedgerBookProjectionTests'` | n/a: behavior-preserving, test green before the rewrite | green after the single-pass rewrite (8 tests in 2 suites) |
| F103 | `LedgerCaptureTests` (ambiguousPurposesAreIncomplete, reviewedStatesNeedCompleteCandidate, invalidDraftNeedsIssue) | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'LedgerCaptureTests\|LedgerRecoveryTests\|ObligationCalendar'` | 8 issues: five purposes complete, ready/accepted with empty candidate and empty invalid issues accepted | 30 tests in 4 suites passed |
| F125 | `LedgerCaptureTests` (invalidColumnMapsAreRejected, unknownDateFormatsAreRejected, validMappings) | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'LedgerCaptureTests\|LedgerRecoveryTests'` | 9 issues: empty, partial, blank, shared columns and four unpinned date formats accepted | 14 tests in 2 suites passed |
| F98 | `LedgerCaptureTests` (priorAcceptanceIsFound, acceptedRowCannotBeSelectedAgain) | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'LedgerCaptureTests\|LedgerRecoveryTests'` | API missing (compile error); with the API added and `priorResults` returning nothing: 3 issues | 16 tests in 2 suites passed |
| F100 | `LedgerCaptureTests.inactiveRowsAreNotSelectable` | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'LedgerCaptureTests\|LedgerRecoveryTests'` | 2 issues: trashed and archived ready rows returned | 17 tests in 2 suites passed |
