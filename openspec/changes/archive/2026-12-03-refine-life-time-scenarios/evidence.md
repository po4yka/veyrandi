# Evidence for refine-life-time-scenarios

Owner decisions of 2026-12-03 are in `docs/design/decision-log.md`. Interface commit d72fefb2e; the shared Show amounts view and the test fixes are in the next commit on `feat/life-time-scenarios-polish`.

## Interface (task 1.1)

`python3 tools/screen_text_lint.py --check` exits 0.

UI tests on the dedicated Simulator A0632AC0-CF8D-4FF3-A4F8-DA52C9A29B0B with `mise exec -- ./tools/test-ios.sh ui <filters>`:

| Run | Filters | Result | Log |
| --- | --- | --- | --- |
| 1 | `NativeLifeTimeScenarioTests`, `NativeLongevityTests` | 2 failures: `testHideAKnownDelay` (the purchase check did not open on Planning) and the shares test (the healthy-years row was off screen) | `.local-output/tests-ui-20261203T075122Z-42471.log` |
| 2 | `NativeLifeTimeScenarioTests/testHideAKnownDelay` | Passed with no change: the run 1 failure was a flaky navigation step | `.local-output/tests-ui-20261203T080635Z-57849.log` |
| 3 | `NativeLifeTimeScenarioTests`, `NativeLongevityTests`, `NativeEntryDefaultPrivacyTests` (after the shared Show amounts view) | 26 tests, 1 failure: the shares test dragged on the open keyboard | `.local-output/tests-ui-20261203T081631Z-20107.log` |
| 4 | `NativeLifeTimeScenarioTests/testThePurchaseCheckShowsTheSharesAsRowsUnderTheTime` (the drag starts above the keyboard) | Passed | `.local-output/tests-ui-20261203T084544Z-9538.log` |

After run 4, only a line wrap changed in the test file.

| UI test | What it shows |
| --- | --- |
| `testPersonalFactsShowsTheTargetTheTimeAndTheDelayOfACost` | Target "€600,000" with no fraction digits; 25.0 years; "37 days later" |
| `testThePurchaseCheckShowsTheDelayWithTheRates` | "37 days later", "Withdrawal rate 4%", "real return 0%"; no spending, saving, or savings amount |
| `testShowAmountsFromTheHiddenPage` | The hidden page shows Show amounts; a tap shows the target |
| `testHideAKnownDelay` | Hidden amounts: no delay, rate, or amount on the page or the line |
| `testThePurchaseCheckShowsTheSharesAsRowsUnderTheTime` | The life share row and the healthy-years row are under the Time row |
| `NativeEntryDefaultPrivacyTests` | The entry settings still reveal amounts through the shared view |

## Design review (task 1.2)

`veyrandi-automation:design-reviewer` on the changed states: no blocking finding. Two minor findings, both fixed: the Show amounts action was duplicated (now `NativeShowAmountsButton`, used by the independence page and the entry settings with one caption style), and the spec had no scenario for the share rows (added).

## Verification (tasks 2.1 and 2.2)

- `mise exec -- ./tools/lint.sh`: exit 0, log `.local-output/lint-polish.log`.
- `./tools/openspec.sh validate refine-life-time-scenarios --strict --no-interactive`: exit 0.

Gaps: no check at the largest text size, in dark appearance, or with VoiceOver speech; the change moves text and adds no color or surface.
