# Evidence

Record each behavior test with its real command and observed red and green result. TDD is not applicable to documentation, spec archive, test removal and shell test code that this change cannot run; note the check used instead.

| issue | test | command | red | green |
| --- | --- | --- | --- | --- |
| F638 | `testRecognizedTextReadsTopToBottomWhateverTheObservationOrder` (HomeSnapshotTests; Simulator not run) | helper `RecognizedText.reading` extracted by sed from the real file and run with swiftc driver in scratchpad; `xcodebuild build-for-testing` for compile | unsorted join returned "build Ready  to Add accounts" | sorted, whitespace-collapsed join returned "Ready to build Add accounts"; build-for-testing succeeded. Hardening only: no failing Vision runtime was shown, so the live OCR test was not run |
| G-reporting-ui-app-10 | `tools/tests/test_app_identity.py` `test_constants_match_project_settings` | `python3 -m unittest discover -s tools/tests -p 'test_app_identity.py'` | with `PRODUCT_BUNDLE_IDENTIFIER` changed to `dev.po4yka.renamed` in project.yml (reverted): `AssertionError: 'dev.po4yka.veyrandi' != 'dev.po4yka.renamed'` | real files: 3 tests OK. The constants stay; `AppIdentityTests.swift` removal is F821 |
| F478 | `FinancialLedgerReadTests.resolvingEveryComponentOfALargeLedgerIsLinear`, `aTrashedEventHidesItsComponentAndAFutureOneThrows` | `swift test --jobs 3 -Xswiftc -warnings-as-errors --filter 'FinancialLedgerReadTests'` | 20000 lookups took 207 s (debug build), `.timeLimit(.minutes(1))` and the 10 s bound failed | whole suite 2.6 s including ledger construction; trashed and future cases pass; bill, business, report and card funding suites pass (54 tests) |
