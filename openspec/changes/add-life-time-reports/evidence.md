# Evidence: add-life-time-reports

Worktree `perf-overview-light-cost-040c8b`, branch `claude/upbeat-kare-1ddf03`, base `1a372b68f`. Logs are in `.local-output/life-time-reports/` of the worktree (not committed). UI tests ran on the dedicated Simulator "iPhone 17 iOS 27.0 life-time-reports" (F4F99372-0205-4DAF-814A-51B48B54CF1A), English, example data, earning basis `-native-test-pay-rate 20 EUR`. The host load average was 100 to 180 during the runs.

## Scenario map

| Scenario | Evidence |
| --- | --- |
| Category in the life-time unit (2,400 at 20 per hour gives 5 days) | `NativeAnalyticsReportTests.aCategoryInTheLifeTimeUnitShowsFiveDays` (category total from a real `NativeAnalyticsReport`, value 5, unit days). UI: `NativeLifeTimeReportsTests.testTheCategoryReportFollowsTheDisplayUnit`: each category row and the Expense total speak a time, no row speaks euros. |
| Category across a pay change (two EUR 120 costs at EUR 10 and EUR 20 per hour give 18 hours, and the period total includes the same 18 hours) | `NativeAnalyticsReportTests.aCategoryAcrossAPayChangeUsesThePayOfEachDate`: category hours 18, period expense hours 18, shown as 18 hours. The page shows the same `flow.expense` as the Expense row (`native.analytics.categories.lifeTotal`). |
| Money unit | `NativeLifeTimeReportsTests.testTheCategoryReportFollowsTheDisplayUnit`, second half: after the switch to money, each row speaks an amount in euros, no row speaks a time, and the Expense time row is absent. |
| Month paragraph (4,800 at 20 per hour gives 10 days, then the question) | `NativeAnalyticsReportTests.theCostsOfAMonthShowTenDays` (month expense of 4,800 gives 10 days through `NativeLifeTimeReportParts`, the type that the story uses). UI: `NativeLifeTimeReportsTests.testTheMonthStoryStatesTheLifeTimeThenAsksAndHidesBoth`: the paragraph starts with "You spent " and ends with "of your life. Was it worth the time?". `testTheMonthStoryHasNoLifeTimeWithoutAnEarningBasis`: no paragraph without a basis. |
| Hide the month review values | `testTheMonthStoryStatesTheLifeTimeThenAsksAndHidesBoth`, second half: after Hide amounts the story shows "This story shows amounts. Amounts are hidden.", the life-time paragraph and the question are not in the accessibility tree, and no text shows a time. Limit: Hide amounts is in the More menu of the root, so the test turns it on at the root and opens the story again; the story view reads the same `amountsHidden` value on each render. |

## Checks

| Command | Revision | Exit | Log |
| --- | --- | --- | --- |
| `swift build --build-tests` | working tree on `1a372b68f` | 0 | `.local-output/life-time-reports/swift-build.log` |
| `swift test --skip-build --filter "NativeAnalyticsReportTests|NativeLifeTimeTests"` (40 tests) | same | 0 | `.local-output/life-time-reports/swift-test.log` |
| `VEYRANDI_SIMULATOR_ID=F4F99372-0205-4DAF-814A-51B48B54CF1A ./tools/test-ios.sh ui VeyrandiUITests/NativeLifeTimeReportsTests` (3 tests) | tree before the "Other" fix | 0 | `.local-output/life-time-reports/ui-4.log` |
| `mise exec -- ./tools/check.sh` (after `npm ci`; 1782 package tests, line coverage 95.91%) | final working tree | 0 | `.local-output/life-time-reports/check.log` |
| `VEYRANDI_SIMULATOR_ID=F4F99372-0205-4DAF-814A-51B48B54CF1A ./tools/test-ios.sh ui VeyrandiUITests/NativeLifeTimeReportsTests VeyrandiUITests/NativeLifeTimeUnitTests/testTheSwitchChangesEachRowAndReturnsInOneActionFromAnotherRoot` | final working tree | 0 (4 of 4 passed) | `.local-output/life-time-reports/ui-5.log` |
| `./tools/openspec.sh validate add-life-time-reports --strict --no-interactive` | final working tree | 0 | terminal |

Earlier UI runs (`ui-1.log` to `ui-3.log`) failed in test steps, not in product code: the test looked for Hide amounts in the toolbar (it is in the More menu), switched the unit on a scrolled Analytics root, and checked a spoken amount for "€" (VoiceOver reads "euros"). The rendered screens of run 1 show the category report in hours and the story paragraph.

## Accessibility (task 1.2)

Checked with `.agents/skills/ios-accessibility/SKILL.md` against the source and the accessibility tree of the UI runs:

- Labels: a category row speaks "name, percent, time" with the long unit ("37.6 hours"), and "About" before an estimated time. The Expense row combines to one element. The story paragraph is one text; VoiceOver reads the time, then the question, in that order.
- Dynamic Type: the rows reuse the accessibility-size layouts of the money rows; the story paragraph wraps (`fixedSize(horizontal: false, vertical: true)`).
- Range reading: these screens show no range. The estimate range of `add-life-time-estimate` does not show here.
- Hidden mode: the unit is forced to money while amounts are hidden, and the story keeps its single hidden sentence.
- Not done: no VoiceOver run on a device, no xxxL render, no Russian or dark render. The Russian strings exist ("Вы потратили примерно %@.", "Это стоило потраченного времени?", "Расход").

Finding fixed: the first build put the question in a separate paragraph; it now ends the life-time paragraph (also a design finding, below).

## Design review (task 1.3)

`veyrandi-automation:design-reviewer` on the rendered category report and month story. Blocking finding B1: the story had six paragraphs (rule: three to five) and the question stood alone. Fixed: one paragraph, the time is a data span in the label color (N1), the estimate mark counts costs only (N2), and the spec says "paragraph" instead of "page" (N4). Open, not blocking:

- N3: when one cost has no time equivalent, the Expense row and every category row show "Unavailable" with no reason. This follows the completeness rule of the spec.
- Owner questions: whether a day total next to rows in hours keeps "≈" only for a conversion; whether the story needs a life-time source row.
- The "By account" rows of the category report stay in money in the life-time unit.

## Money review

`veyrandi-automation:money-reviewer` on the diff. The move of the parts into `NativeLifeTimeReportParts` keeps the Overview behavior; sums are exact and round once. Medium finding fixed: the "Other" readout showed 0 hours when the time total was unavailable; it now shows Unavailable. Low findings recorded, not changed:

- The estimate wording of the story uses the reporting-currency rule of the Overview card (recorded in `design.md`).
- When one cost has no time equivalent, the story leaves out the paragraph with no state (recorded in `design.md`).
- No unit test covers a missing quote in the report path, a linked refund in the category report, the "Other" time sum, or a filter on `report.life`. The flow rules have tests in `NativeLifeTimeTests`.

## Spec verification (task 2.2)

`veyrandi-automation:spec-verifier` mapped each scenario to the tests above and found no missing scenario. Weak points it named: the month scenario is split between the unit test (10 days) and the UI test (sentence shape on example data); the hidden scenario checks the accessibility tree, not the layout.
