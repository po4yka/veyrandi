# Evidence

Branch `claude/lumen-dayline-variant-2d2601`. Each log is local and is not in Git: `.local-output/dayline/` and `.local-output/` of the worktree `lumen-dayline-variant-2d2601`. The Simulator is `iPhone 17 iOS 27.0 lumen-dayline` (`A89B545E-B134-4772-99F9-DDB866FA4F6A`), snapshot profile `xcode27.1-ios27.0`.

## Checks

| Check | Revision | Result |
| --- | --- | --- |
| `./tools/openspec.sh validate add-transactions-day-line --strict --no-interactive` | Final | Valid |
| `build-gate -- mise exec -- swift test --build-system native --jobs 4 --filter 'LumenDayLineMathTests\|NativeTransactionDayLineDataTests'` | `28c0c4114` | 15 tests in 2 suites passed, exit 0. Log: `dayline/prod-host-test-28c0c4114.log`. The later commits change one iOS-only drawing file and the UI test, so no code of the host build changed |
| Snapshot recording: `xcodebuild test -only-testing:VeyrandiSnapshotTests/DayLineSnapshotTests` with `VEYRANDI_RECORD_SNAPSHOTS=1` | `6b12ff89d` | Five candidates, exit 65 as a recording does by design. Log: `dayline/prod-record.log`. Each image was inspected |
| `./tools/test-ios.sh snapshot VeyrandiSnapshotTests/DayLineSnapshotTests` | `6b12ff89d` | 5 of 5 passed, exit 0. Log: `tests-snapshot-20261130T005227Z-22950.log` |
| `./tools/test-ios.sh ui VeyrandiUITests/NativeTransactionDayLineTests` | `d0a9a2456` | 1 of 1 passed, exit 0. Log: `tests-ui-20261130T010616Z-37718.log`. The test read the value at rest, "19 days with records", and the value of the selected day, "Wed, Sep 2, 1 record, Expense 25.00 euros, Income 0.00 euros". A run at `6b12ff89d` passed also |
| `mise exec -- ./tools/lint.sh` | Final | Exit 0. Log: `dayline/prod-lint-3.log` |
| `python3 -m unittest tools.tests.test_repository_rules tools.tests.test_recording_result` | Final | 16 tests, OK. Log: `dayline/prod-rules-2.log` |
| `./tools/check-specs.sh` | `daa32b48d` | 0 blocking issues. Log: `dayline/prod-specs-1.log` |
| The same three commands (host tests, snapshot comparison, UI test) after the merge of `main` (`9410fe2c3`) | `55bce96b5` | 15 host tests in 2 suites passed; 5 of 5 snapshot tests passed; 1 of 1 UI test passed; each exit 0. Logs: `dayline/prod-host-test-55bce96b5.log`, `tests-snapshot-20261130T033613Z-47286.log`, `tests-ui-20261130T033906Z-56382.log`. The full lint (`dayline/prod-lint-4.log`), the rule tests, and the spec check passed on the same tree |
| Static review of the patch by an independent reviewer | `b3dbe4947` with the patch | No blocker. One major finding (no tests of the data of a day) and the minor findings are corrected; the data tests are in the host run above |

A first host run at `daa32b48d` had 3 failures of the new data tests: the test book had no tag for a record with a tag. The fixture was corrected; the code did not change. Two builds for iOS failed before the run above: a call of the category color in the wrong type, and a missing import in the snapshot test. The first recording at `28c0c4114` showed the head of today cut at the edge of a period that ends today; `6b12ff89d` corrects it, and the candidates were recorded again.

## Scenarios

| Scenario | Evidence |
| --- | --- |
| Usual month; one large day; no records; hidden amounts; missing rate; Increase Contrast; right to left | The snapshot board of `DayLineSnapshotTests` in five configurations, and the screenshots of the example book in `dayline/prod-shots/app-sheet.png` |
| Category filter; missing rate; date range in weeks; first weekday | `NativeTransactionDayLineDataTests` |
| Open date range; more than 366 days; Draft, Planned, and Dated after today | `LumenDayLineMathTests.period` |
| The scale and the break mark; days after today; a month after today; the nearest day; the step of the adjustable action | `LumenDayLineMathTests` |
| Tap on a day; second tap; value at rest | `NativeTransactionDayLineTests`, and the taps that AXe made in the example book (`app-sheet.png`): the Day token is below the line, the line keeps its place, and the tiles show the day |
| Search | A read of the code: the key of the line is absent while Search is on. No test |
| Tap on a week | The dates of a week slot have a host test; the tap on a week was not operated |
| Increment | The step logic has a host test; the adjustable action was not operated |

## Gaps

- No build ran on a device. Gates 4, 5, and 7 of the integration plan (the trace, the cost of a loop, the look of the owner) are not a part of this change; the line has no loop.
- AXe shows the value of the element as "nan": the Simulator gives an adjustable element to the Mac accessibility interface as a slider with a number. The UI test reads the text value of the same element, and the test records it as an activity. VoiceOver did not run.
- The snapshot references exist for the profile `xcode27.1-ios27.0` only. The two older profiles have no reference of the day line, as they have none of the newest shell case.
- The changed test targets were not built with `-warnings-as-errors`. The host build and the Simulator builds show no warning in the files of this change.
- The tap on a week, the adjustable action, Search, the life-time unit, and a record with no rate were not operated in the app.
- No frame time was measured. The mark is one static canvas.
