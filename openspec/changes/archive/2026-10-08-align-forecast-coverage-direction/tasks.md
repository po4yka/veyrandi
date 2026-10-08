# Tasks

Each behavior item has a failing-test task, then a fix task. Record real red and green results in evidence.md.

## 1. Forecast accounts

- [x] 1.1 Extend `aForecastReadReplacesLedgerOwnedCollectionsAndKeepsCallerOwnedOnes` in `FinancialEngineReadContractTests.swift` to supply an account and expect the ledger accounts. Add a test in `ForecastTransferCoverageTests.swift`: a direct forecast read with a unit whose account is missing fails with `missingReference("forecast unit account")`. Observe red.
- [x] 1.2 Add `accounts` to `ForecastRecords`, validate it, and copy the ledger accounts in `forecastRead`. Update the direct `ForecastRead` test call sites to supply accounts. Check: focused suites.

## 2. Same payer-side rule

- [x] 2.1 Add parity tests in `ForecastTransferCoverageTests.swift`: for a card repayment (`debtPrincipal`, `transferPrincipal`), a balanced receipt and an own-account transfer, for both obligation directions, the forecast run accepts the coverage exactly when `validatePlanning` accepts it, and each verdict equals the spec. Observe red.
- [x] 2.2 Move `CoverageSides` to `Planning/CoverageSides.swift` and use it in `ForecastRunState.captureActuals`. Check: focused suites.

## 3. Docs

- [x] 3.1 Update the forecast run and common read sections of `docs/financial-engines.md`: the forecast read carries accounts and the run follows the planning rule. TDD not applicable: documentation.

## 4. Review fixes

- [x] 4.1 Add parity rows for an unbalanced mixed principal, a `transferPrincipal` receipt and a retained deposit; check in accepted cases that planning reports `paid` and the forecast emits no obligation flow; add duplicate account and repeated component cases. Observe red.
- [x] 4.2 Move the full direction verdict into `CoverageSides.direction(of:component:)` and use it in both engines; require unique component identities in `ForecastRecords.validate`. Check: focused suites.

## 5. Finish

- [x] 5.1 Run the full `swift test`, `./tools/lint.sh` and strict OpenSpec validation of this change.
