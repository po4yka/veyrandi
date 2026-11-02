# Evidence

All checks ran on 2026-11-02 in the worktree branch `feat/bank-file-import`.

| Check | Command | Result |
| --- | --- | --- |
| Reader, evaluation, and commit tests | `swift test --filter "NativeImportEvaluationTests\|NativeBankFileReaderTests"` | 18 tests in 2 suites passed |
| Application and catalog tests | `swift test --filter "CatalogTests\|ShellCatalogTests\|VeyrandiApplicationTests"` | 386 application tests, 11 catalog tests, and 1 card catalog test passed |
| iOS compile of the sheet | `xcodebuild -scheme VeyrandiUI -destination 'generic/platform=iOS Simulator' OTHER_SWIFT_FLAGS=-warnings-as-errors build` | Exit 0; no diagnostic in the changed files |
| Host build with tests | `swift build --build-tests -Xswiftc -warnings-as-errors` | Exit 0 |
| Lint | `swiftlint lint --strict` and `xcrun swift-format lint --strict` on the changed files | No finding |
| Specifications | `./tools/openspec.sh validate add-native-bank-file-import --strict --no-interactive`; `./tools/check-specs.sh` | Valid; 0 blocking issues |

## Independent review

A static review of the patch found reader crash, hang, and memory paths (cell reference overflow, a DIFAT loop, a dense grid, an untrusted skip length), group spelling and same-name group defects, the OFX `ORIGCURRENCY` currency, a toolbar Done button that did not close, per-row scans of the book, and commit of rows that changed after review. Each is fixed; `ofxOriginalCurrency`, `hostileWorkbooks`, and `groupNames` cover the reader and group fixes.

## Scenario coverage

| Scenario | Test |
| --- | --- |
| Bank statement with two accounts | `NativeBankFileReaderTests.ofxMany` |
| Workbook with a title row | `NativeBankFileReaderTests.xlsx`, `NativeBankFileReaderTests.xls` (bytes written by the test, not by the reader) |
| Currency without an account unit | `NativeImportEvaluationTests.evaluation` (row 5) |
| Planned account | `NativeImportEvaluationTests.evaluation` |
| New category under a new group | `NativeImportEvaluationTests.commit` |
| Import the same file twice | `NativeImportEvaluationTests.commit` |
| Group spelling and a category named like a new group | `NativeImportEvaluationTests.groupNames` |
| Planned name clash blocks the commit | `NativeImportEvaluationTests.nameClash` |

## Gaps

- The sheet was compiled for iOS but not run in a Simulator: the file picker, VoiceOver order, Dynamic Type layout, and the retained review path in the app are not observed.
- Real bank exports were not used; every sample is synthetic.
