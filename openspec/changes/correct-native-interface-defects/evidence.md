# Evidence

Source: the native UI audit of 2026-11-02, items D1 to D16. Each item was checked against the code before the change. D4 was confirmed: `NativeCashFlowPanel` opened on the real current month while the example data is dated 2026-09-24.

## Checks

| Command | Result |
| --- | --- |
| `swift test --jobs 4 --filter NativeInterfaceLanguageStringsTests --filter ShellCatalogTests --filter CatalogTests --filter NativeAnalysisSession` | exit 0, 24 tests passed |
| `swift test --jobs 4 -Xswiftc -warnings-as-errors` | exit 0; 1722 + 70 + 366 Swift Testing tests passed |
| `./tools/lint.sh` | exit 0 |
| `./tools/build.sh` (unsigned Simulator build) | exit 0 |
| `./tools/openspec.sh validate correct-native-interface-defects --strict --no-interactive` | valid |

## Scenario coverage

| Scenario | Coverage |
| --- | --- |
| Russian interface on an English system; new strings have both languages | `NativeInterfaceLanguageStringsTests` (package) |
| Search by name (time zone) | `NativeInterfaceLanguageStringsTests.timeZoneSearch` (package); `NativeNotificationTests`, `NativeNotificationRetryTests` (Simulator, not run) |
| Russian interface starts Ask AI in Russian | `ShellNavigationTests.testRussianAnalysisCommands*` updated (Simulator, not run) |
| Restore on a fresh install | `NativeSetupTests`, `NativeBackupTests` (Simulator, not run); no new UI test |
| Analytics and Overview in example mode | `NativeOverviewTests`, `NativeChartTests` (Simulator, not run); no new UI test |
| Record detail order and metadata Close | `NativeRecordRecoveryTests`, `NativeRecordMetadataTests`, `NativeTransactionsTests` (Simulator, not run) |
| Increase Contrast toolbar ink | `ShellAddInkTests` (Simulator, not run) |

## Gaps

Simulator UI tests were not run in this lane. The native layout of the setup restore row, the record detail order, and the time zone list was not observed.
