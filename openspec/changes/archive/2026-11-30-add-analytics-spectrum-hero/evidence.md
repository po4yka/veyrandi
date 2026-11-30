# Evidence

Revision: the branch `claude/lumen-spectrum-audit-db909a` at the commit that adds this file. Logs are in `.local-output/spectrum-hero/` of the worktree `lumen-spectrum-audit-db909a` (local only).

## Checks

| Check | Command | Result | Log |
| --- | --- | --- | --- |
| Host tests of the math | `swift test --build-system native --filter LumenSpectrumMathTests` | 10 tests, exit 0 | `host-tests-2.log` |
| Host test target with warnings as errors | `swift build --build-system native --jobs 4 --target VeyrandiMotionTests -Xswiftc -warnings-as-errors` | exit 0 | `warnings-build.log` |
| Snapshot comparison | `./tools/test-ios.sh snapshot VeyrandiSnapshotTests/LumenSpectrumSnapshotTests` | 13 of 13, exit 0 | `snapshot-compare-2.log` |
| UI tests of the Analytics root | `./tools/test-ios.sh ui VeyrandiUITests/NativeAnalyticsRootTests` | 8 of 8, exit 0 | `ui-analytics-2.log` |
| Lint | `mise exec -- ./tools/lint.sh` | exit 0 | `lint-final.log` |
| Screen text | `python3 tools/screen_text_lint.py --check` | exit 0 | `screen-text.log` |
| Recording inventory | `./tools/record-snapshots.sh` | The complete inventory was recorded and verified one time; no earlier baseline changed | `record-3.log` |
| OpenSpec | `./tools/openspec.sh validate add-analytics-spectrum-hero --strict --no-interactive` | Valid | |

The first run of the UI class failed in `testStoryCashFlowLinkMovesTheScopeToTheStoryMonth` (7 of 8). The cause was in this change: a hold and drag gesture on the whole mark stopped a scroll that started on the mark. After the correction the class passes.

## Scenarios

| Scenario | Evidence |
| --- | --- |
| Five groups; Small category; One category | Host tests `threadCounts` and `grouping`; snapshot cases `testSpectrumLight`, `testSpectrumSmallTail`, `testSpectrumOneCategory`; the UI test reads five groups whose whole percents add up to 100 |
| Open a category | UI test `testSpectrumSpeaksEachShareAndOpensTheRecordsOfACategory` |
| Spoken value | The UI test reads the label and the value of each group on the Analytics root. AXe on the lab page with the production mark shows one button for each group, for example the label "Housing" with the value "€752.50, 52 %" (`axe-final.txt`) |
| Hidden amounts | Host test `hiddenLeaksNothing`; snapshot cases `testSpectrumHidden` and `testSpectrumHiddenDark` |
| Incomplete total; Negative category | Host test `states`; snapshot cases `testSpectrumIncomplete` and `testSpectrumNegativeCategory` |
| Accessibility text size | Snapshot case `testSpectrumAccessibility3` |
| Increase Contrast | Snapshot cases `testSpectrumIncreasedContrast` and `testSpectrumIncreasedContrastDark` |
| Reduce Motion; one loop on the root | A read of the source: the light of the spectrum is in `LumenHeroClock`, which gives no time with Reduce Motion, and no other view of the Analytics root has a timeline or a repeating animation; the page light is not a mark |
| Period change | Not covered by a test. The code moves one animatable vector of the thread points; no person saw the motion |

Each of the thirteen recorded images was inspected. The first image of the accessibility text size showed rows on top of each other; the row was corrected and the image was recorded again.

## Gaps

- No device ran the mark: the frame rate with the loop and with a tilt, the cost of the loop, and the look of the owner in motion are open (gates 4, 5, and 7 of the integration record).
- The baselines exist only in the profile `xcode27.1-ios27.0`. The profiles `xcode27-ios26.5` and `xcode27-ios27` have no image for the thirteen cases.
- The highlight band did not show in a check: the Analytics root has no tilt source today.
- AXe could not read the Overview root on the Simulator of this session, so the AXe read is from the lab page and not from the Analytics root.
- No test covers the period change, the hold and drag focus, or a right-to-left layout.
- The caption of a negative category is a new string in English and Russian; no person reviewed the Russian text.
