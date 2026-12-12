# Financial screen checks

## Actions and privacy

On the iPhone 17 Simulator with synthetic data, the first goal stayed on its confirmation after Save. Done returned to the saved goal in Overview. The new-book, first-expense, chart customization, net worth detail, scrolling and income-only day tests passed (6 of 6).

In Russian, hiding amounts removed the first record, masked the account and added the hidden sentence to the screen and accessibility label. Opening net worth history kept its amounts masked. The calendar test found a record count for an income-only day without its amount. This check used the accessibility tree.

## Amounts

All 55 iOS tests in NativeAnalyticsReportTests, NativeOverviewProjectionRegressionTests, NativeLifeTimeBlockTests and NativeTransactionDayLineDataTests passed. Converted income left both spending totals exact. A converted expense in the earlier week marked only that week and the change. The hours test checked the displayed and spoken change. For an exact converted expense of 6.503, the chart used 7 and the currency amount stayed 6.50.

## Reports

The planning route to create, correct and reopen a goal passed. Comparison privacy, places, calendar hours and income-only activity passed. The first run of the weekly report test still looked for category list labels on the chart. The chart also exposed short units. After the correction, the money chart, category report and time comparison tests passed. The sample chart exposed five group names, full time units and percentages. All 13 distinct UI cases passed across the selected runs.

The unsigned iOS and Mac builds passed. SwiftLint analysis covered the original 92 changed Swift files. After the chart correction a fresh build of the affected targets and a strict analysis of its six files passed.
