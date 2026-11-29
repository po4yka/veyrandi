# Evidence

Worktree branch `worktree-compact-root-header`, Simulator "iPhone 18 Pro iOS 27.0 root-header" (`1641511F`), iOS 27.0. Logs and captures are in `.local-output/compact-root-header/` of the worktree; the UI test logs are `.local-output/tests-ui-*.log`.

## Checks

| Check | Command | Result |
| --- | --- | --- |
| Build of the app and the test bundles, final code | `xcodebuild … build-for-testing` (`build-5.log`) | exit 0, `TEST BUILD SUCCEEDED` |
| SwiftLint, changed files | `swiftlint lint --strict --quiet <files>` | exit 0 |
| Project lint and screen text, final code | `./tools/lint.sh`, `python3 tools/screen_text_lint.py --check` | exit 0, exit 0 |
| Project graph | `tools/test-ios.sh` start check | "Xcode project matches project.yml." |
| OpenSpec | `./tools/openspec.sh validate compact-root-header --strict --no-interactive` | valid |

## UI tests before the review fixes

The runs used `./tools/test-ios.sh ui <filters>`. The machine had a load average between 235 and 724 from other sessions, and a query of the accessibility tree took 2 to 4 seconds.

| Test | Result |
| --- | --- |
| `NativeLifeTimeUnitTests` (7 tests) | 6 passed. `testTheLifeTimeUnitInDarkAppearance` failed in its cleanup: "Cannot restore the original system appearance: Settings did not open." The Settings app of the Simulator did not open; the assertions of the test before the cleanup passed. |
| `ShellDemoHeaderTests/testEnglishExampleHeaderAndSearchPreserveTheExistingExit` | Passed (1420 s): five roots in two orientations, Search, the exit from the notice, and the relaunch. |
| `NativeOverviewTests/testDemoRussianLargestTextAndHiddenAmounts` | Passed. |
| `ShellDemoHeaderTests/testRussianLargestExampleHeaderAndSearchPreserveTheExistingExit` | Failed 3 times in `waitForShellWindow` (10 s limit): the navigation bar appeared 6 s after the launch and each frame query took about 2 s. One earlier run passed this point and found the real defect below. |
| `NativeOverviewTests/testEmptyReplacementExampleKeepsExitBeforeFirstAccount` | Failed 2 times in `waitForNativeAction` for the deletion route in Settings: the control was enabled and hittable in each of 3 samples, and the samples took 10.6 s of a 10 s limit. |

Defects that the runs found, and their fixes:

- The switch in the large title area was absent from the accessibility tree (`shell.unitSwitch.time` did not exist). The switch moved to the period row; see `design.md`.
- At the largest accessibility text size the name of the notice did not fit in the accessory ("Пример д…"). The text of the notice now stops at `xxxLarge`, and `ViewThatFits` selects the form.
- In landscape the scroll gesture of the test support started on the accessory. The test viewport now excludes `shell.rootNotice`.

## Scenarios

| Scenario | Evidence |
| --- | --- |
| Switch in the period row | `c-overview-light.png`; accessibility tree: `shell.unitSwitch.money` and `.time`, 44 by 44 pt, in the row of `native.overview.period` |
| Switch at an accessibility text size | `f-overview-ax.png` |
| Select the life-time unit, return in one action, no earning basis | `NativeLifeTimeUnitTests` |
| Example roots keep their exit; Search keeps the notice; the notice command | `ShellDemoHeaderTests` (English journey); `search-states.png` |
| Notice at the largest text size | `f-overview-ax.png`; `NativeOverviewTests/testDemoRussianLargestTextAndHiddenAmounts` |
| iPad | `c-ipad-overview.png` (top tab bar) |

## Review

An independent review of the patch found no blocker. Three fixes followed: the period row keeps the free width when its content is empty, the test helper requires the accessory, and the dismiss tap runs only while the menu is open. One finding stays: the unit switch gets a new identity when the header changes between the joined row and the two rows (Search opens, or the text size crosses the accessibility sizes), so an open earning basis sheet closes at that moment.

## Gaps

- No capture of the switch on a `List` root in the life-time unit, and none of an iPad with the sidebar open: the Simulator automation did not respond under the load.
- VoiceOver was not run. The Large Content Viewer of the notice was not observed.
- The complete `ui` lane was not run; it is an owner run.
