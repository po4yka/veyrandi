# Evidence

Built on the branch `worktree-compact-root-header` (merged into `main` as `c6e5f5d7e`), Simulator "iPhone 18 Pro iOS 27.0 root-header" (`1641511F`), iOS 27.0. Logs and captures are in `.local-output/compact-root-header/` of the main checkout; the UI test logs are in its `ui-test-logs/` folder as `tests-ui-*.log`. The merged tree passed `./tools/lint.sh` and `xcodebuild … build-for-testing` (`.local-output/compact-root-header-merge/`).

## Checks

| Check | Command | Result |
| --- | --- | --- |
| Build of the app and the test bundles, final code | `xcodebuild … build-for-testing` (`build-5.log`) | exit 0, `TEST BUILD SUCCEEDED` |
| SwiftLint, changed files | `swiftlint lint --strict --quiet <files>` | exit 0 |
| Project lint and screen text, final code | `./tools/lint.sh`, `python3 tools/screen_text_lint.py --check` | exit 0, exit 0 |
| Project graph | `tools/test-ios.sh` start check | "Xcode project matches project.yml." |
| OpenSpec | `./tools/openspec.sh validate compact-root-header --strict --no-interactive` | valid |

## UI tests on the final code

The runs used `./tools/test-ios.sh ui <filters>` (`tests-ui-20261129T211203Z-24944.log` for the table). Other sessions loaded the machine during each run: the load average was between 190 and 740, and a query of the accessibility tree took 1 to 4 seconds.

| Test | Result |
| --- | --- |
| `NativeLifeTimeUnitTests` (7 tests) | 7 passed |
| `ShellDemoHeaderTests/testEnglishExampleHeaderAndSearchPreserveTheExistingExit` | Passed (827 s): five roots in two orientations, Search, the exit from the notice, and the relaunch |
| `NativeOverviewTests/testDemoRussianLargestTextAndHiddenAmounts` | Passed |
| `NativeOverviewTests/testEmptyReplacementExampleKeepsExitBeforeFirstAccount` | Passed |
| `ShellDemoHeaderTests/testRussianLargestExampleHeaderAndSearchPreserveTheExistingExit` | Not passed. See below. |

The Russian largest-text journey did not complete in 7 runs. In 5 runs it stopped in `waitForShellWindow` (4 frame samples in 10 s) before each assertion of the change: the launch took up to 43 s and one sample took about 4 s. In 2 runs it passed that wait and found two defects of the test support, which are fixed: a direct `isHittable` assertion on the label of the notice (in the menu form the control is hittable, not its label), and a count of one button for the menu (the menu has two nested button elements). No run reached the end after the second fix.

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
| iPad | `c-ipad-overview.png` (top tab bar); `g-ipad-life.png`: the life-time unit on Overview and on Transactions, a `List` root with the record pane |
| Switch on a second root in the life-time unit | `g-ipad-life.png`; `NativeLifeTimeUnitTests/testTheSwitchChangesEachRowAndReturnsInOneActionFromAnotherRoot` |

## Review

An independent review of the patch found no blocker. Three fixes followed: the period row keeps the free width when its content is empty, the test helper requires the accessory, and the dismiss tap runs only while the menu is open. One finding stays: the unit switch gets a new identity when the header changes between the joined row and the two rows (Search opens, or the text size crosses the accessibility sizes), so an open earning basis sheet closes at that moment.

## Gaps

- `ShellDemoHeaderTests/testRussianLargestExampleHeaderAndSearchPreserveTheExistingExit` needs one run on a machine with no other build; task 3.2 stays open for it.
- No capture of an iPad with the sidebar open.
- VoiceOver was not run. The Large Content Viewer of the notice was not observed.
- The complete `ui` lane was not run; it is an owner run.
