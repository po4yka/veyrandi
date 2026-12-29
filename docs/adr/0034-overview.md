# 0034. Decisions in Overview

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiApplication: Backup restore

- An expired source stays unavailable. It must never attach to an unrelated destination event. (`Sources/VeyrandiApplication/Overview/NativeOverviewArchiveRemapping.swift`)
- A planned category that the restore did not keep leaves the plan. (`Sources/VeyrandiApplication/Overview/NativeOverviewArchiveRemapping.swift`)

### VeyrandiApplication: Capital projection

- A report exclusion changes presentation only. Every economic cash movement still needs a bridge. (`Sources/VeyrandiApplication/Overview/NativeOverviewCapitalProjection.swift`)
- Points are the six months before the selected month and the selected month. The month before the first point is read only as the basis of its change. (`Sources/VeyrandiApplication/Overview/NativeOverviewCapitalProjection.swift`)
- A debt that cannot be evaluated is a row without a value, so other rows still read and net worth shows the gap. A stale read still fails the whole read. (`Sources/VeyrandiApplication/Capital/NativeOverviewCapitalSources.swift`)
- A valuation with no reporting value has a price and lacks only the rate. (`Sources/VeyrandiApplication/Capital/NativeOverviewCapitalSources.swift`)
- A position counts from its first valuation. A position that names a row already counted adds nothing when both state one value. When they differ, the value is unknown instead of a guess. (`Sources/VeyrandiApplication/Capital/NativeOverviewCapitalSources.swift`)
- `quoteInstant` judges a past cutoff at the end of its own day. Today's instant would make every past provider quote stale. (`Sources/VeyrandiApplication/Capital/NativeOverviewCapitalSources.swift`)
- A pre-opening balance is unknown. The aggregate uses the first complete balance basis. (`Sources/VeyrandiApplication/Overview/NativeOverviewLiabilityProjection.swift`)

### VeyrandiApplication: Net worth history

- A row without a net worth is an incomplete snapshot. It breaks the line and shows as unavailable in the list. (`Sources/VeyrandiApplication/Overview/NativeNetWorthHistory.swift`)
- The change of the first snapshot is unavailable. A change across an incomplete snapshot is also unavailable, so no change is inferred across a gap. (`Sources/VeyrandiApplication/Overview/NativeNetWorthHistory.swift`)
- The change of the first snapshot and a change that crosses an incomplete snapshot are dropped, because the snapshot they start from is not in the list. (`Sources/VeyrandiApplication/Overview/NativeNetWorthHistory.swift`)
- An incomplete snapshot between the first and last complete snapshot of a range breaks the line. A gap outside the range does not. (`Sources/VeyrandiApplication/Overview/NativeNetWorthHistory.swift`)
- A row carries the assets and the liabilities of its snapshot for the hem. They can be absent while the net worth is known, because the capital sources give no sides when a position has an unknown sign. Such a row is complete. (`Sources/VeyrandiApplication/Overview/NativeNetWorthHistory.swift`)
- `firstShown(in:)` is the index of the first row of a range in the full list of rows. The rows of a range are always the newest rows, so the index is the count of the rows before the range. (`Sources/VeyrandiApplication/Overview/NativeNetWorthHistory.swift`)
- The capital balance bar is the assets of today. Net worth is the ink segment. Liabilities are the outlined segment (DESIGN.md section 5). A negative net worth leaves liabilities only. Incomplete totals give no shares. (`Sources/VeyrandiApplication/Overview/NativeNetWorthHistory.swift`)

### VeyrandiApplication: Overview

- Explicit inputs make a dashboard repeatable and independent of the device clock. (`Sources/VeyrandiApplication/Overview/NativeOverviewModels.swift`)
- Largest remainder operates on the exact ratio. No rounded money becomes its weight. (`Sources/VeyrandiApplication/Overview/NativeOverviewShares.swift`)
- `NativeOverviewState` holds personal noncash inputs and layout. Saving it never posts a ledger event. (`Sources/VeyrandiApplication/Overview/NativeOverviewStore.swift`)
- Recorded future actuals are not unpaid schedules. Distinct currencies never share one total. (`Sources/VeyrandiApplication/Overview/NativeOverviewUpcomingTotals.swift`)

### VeyrandiApplication: Trip balance

- `net` is paid minus share plus settlements made minus settlements received. Positive is owed to the member. (`Sources/VeyrandiApplication/Overview/NativeTripBalance.swift`)
- `transfers` pay the largest debt to the largest credit first, so there are at most one fewer payments than people. This is not always the smallest possible number. (`Sources/VeyrandiApplication/Overview/NativeTripBalance.swift`)
- `NativeTripBalance` counts the records that the trip spent figure counts. Each linked expense is split equally. The remainder in minor units goes to the first members. Amounts stay in their own currency with no conversion. (`Sources/VeyrandiApplication/Overview/NativeTripBalance.swift`)
- The balance uses the report rule of the trip spent figure: no record after today and none excluded from reports. (`Sources/VeyrandiApplication/Overview/NativeTripBalance.swift`)
- A settled currency stays visible after its last linked record is unlinked. (`Sources/VeyrandiApplication/Overview/NativeTripBalance.swift`)
- `split` gives equal parts in whole minor units. The first members take the remainder. A negative amount splits by its size and keeps its sign, so the parts add up. (`Sources/VeyrandiApplication/Overview/NativeTripBalance.swift`)
- `removingMembers` removes only people who paid and settled nothing. Later people move up with every payer and settlement index. Fewer than two people leave a trip without sharing. (`Sources/VeyrandiApplication/Overview/NativeTripSharing.swift`)

### VeyrandiApplication: Trip travel currency

- A trip travel currency is temporary. It does not change the reporting currency or other records (F-008). (`Sources/VeyrandiApplication/Overview/NativeTripSharing.swift`)

### VeyrandiApplication: Work comparison

- The work-time comparison uses the viewing person's own jobs and pay (owner decision 2026-10-16). In a shared space the app reads the jobs of the viewer's Personal book, read-only; the shared space never stores or shows them. (`App/NativeLifeComposition.swift`)
- The saved inputs are references, not copies: a plan, an accepted purchase record, or an entered price, and the chosen jobs with net or gross pay and hours from observed shifts or from the reference hours of the pay terms. The app resolves them at each read, so a correction of a job, a plan, or a refund changes the result. A record cost is the purchase less its linked refunds; a purchase that is fully refunded gives a gap. Observed shifts give the earnings and paid hours of the dates, so work hours are the cost divided by the earnings, multiplied by the hours, and the card shows the share of pay. Pay terms give an exact rate an hour for each job (pay divided by its unit hours, less the deduction for net pay); work hours are the cost divided by the average rate of the chosen jobs, and the card shows no share of pay, because a rate is not pay for the dates. An input that is missing gives a named gap, not a result. Until the person saves inputs, the cost follows the first priced purchase plan of the space. (`Sources/VeyrandiApplication/Overview/NativeWorkComparison.swift`)

### VeyrandiPersistence: Storage restore

- Only the restore transaction calls SwiftDataOverviewStore.install, for a destination directory that it allocated exclusively. (`Sources/VeyrandiPersistence/Overview/SwiftDataOverviewStore.swift`)

### VeyrandiUI: Amount display

- The spoken amount of a net worth snapshot comes from the exact Money. The plotted Double never reaches this text. (`Sources/VeyrandiUI/NetWorth/NativeNetWorthHistorySpeech.swift`)
- Each amount in NativeNetWorthHistoryText comes from the amount formatter of the exact Money. The plotted Double never reaches a text. (`Sources/VeyrandiUI/NetWorth/NativeNetWorthHistoryText.swift`)
- NativeOverviewCategory.fraction is a geometry hint for a strip or bar only. The shown text comes from percent. (`Sources/VeyrandiUI/Overview/NativeOverviewCategories.swift`)
- OverviewChartGeometry holds renderer-only numbers. Financial labels keep their own exact money formatting. (`Sources/VeyrandiPresentation/Charts/OverviewChartGeometry.swift`)
- The components of an ExactRational can each have 4096 digits. Convert only bounded leading significands and their relative exponent to Double. Never divide infinity by infinity. (`Sources/VeyrandiPresentation/Charts/OverviewChartGeometry.swift`)

### VeyrandiUI: Capital balance bar

- A segment shorter than its round cap stays hidden. The other segment then takes the whole bar. (`Sources/VeyrandiUI/OverviewTiles/NativeBalanceBarGeometry.swift`)
- The native projection has no converted share. The estimate flag of the figure marks a converted part with the approximate sign instead of stripes. (`Sources/VeyrandiUI/OverviewTiles/NativeCapitalBalanceBar.swift`)

### VeyrandiUI: Chart axis labels

- Compact notation shows exactly the fraction digits that the tick set needs, so no label is rounded and no two ticks share a label. A set that needs more than two digits uses whole units. Whole-unit notation keeps one precision per axis. (`Sources/VeyrandiUI/Charts/NativeAmountAxisLabels.swift`)

### VeyrandiUI: Motion

- Hide replaces the marks at once. Only the show fades them in (DESIGN.md section 10). (`Sources/VeyrandiUI/OverviewTiles/NativeCapitalTileCharts.swift`)

### VeyrandiUI: Net worth history

- The plot is the hem (`LumenHem`), on the Capital root and on the net worth page. It has no axis and no gridline label: the readout and the list below the chart carry each exact amount. (`Sources/VeyrandiUI/NetWorth/NativeNetWorthHistoryChart.swift`)
- The plot gets each row of the history and the index of the first row of the range, not only the rows of the range. The hem then knows the place of each ray in the old range and moves it on a change of range. (`Sources/VeyrandiUI/NetWorth/NativeNetWorthHistoryChart.swift`)
- The plot is one accessibility element. With no selection its value is the newest snapshot, so the adjustable increment does nothing then, and the decrement selects the snapshot before the newest. (`Sources/VeyrandiUI/NetWorth/NativeNetWorthHistoryChart.swift`)
- A row with a net worth and unknown sides gives a hem snapshot with no assets and no liabilities. The spoken value then says Unavailable for each of the two parts, and the readout gives them no amount. No text shows a zero for a part that is not known. (`Sources/VeyrandiUI/NetWorth/NativeNetWorthHistoryText.swift`)

### VeyrandiUI: Net worth tile

- An unavailable month change differs from a change of zero. It draws a dashed empty track. (`Sources/VeyrandiUI/OverviewTiles/NativeCapitalTileCharts.swift`)

### VeyrandiUI: Overview charts

- A period step requests the entrance before the new values arrive. NativeOverviewChartReveal holds the request until the chart period changes, then plays it once. (`Sources/VeyrandiUI/CashFlowCharts/NativeOverviewChartMotion.swift`)
- The reveal request waits for the new period first, because the allowed flag can depend on the values of that period. (`Sources/VeyrandiUI/CashFlowCharts/NativeOverviewChartMotion.swift`)
- The room above the plot for the callout is the same with and without a selection. A scrub then never moves the plot under the finger. (`Sources/VeyrandiUI/CashFlowCharts/NativeOverviewDailyChart.swift`)
- A chart mark has no blend mode. The breaks of clipped columns are an overlay in the compositing group of the plot, so the card surface shows in the gap. (`Sources/VeyrandiUI/CashFlowCharts/NativeOverviewDailyChart.swift`)
- pace is the spending as a part of the income and sets the speed of the current only. Spending with no income counts as more than the income. (`Sources/VeyrandiUI/CashFlow/NativeOverviewHeroFlow.swift`)
- The net worth tile chart shows the change of the last six months. The first month end of the history only gives the basis of the second month. (`Sources/VeyrandiUI/OverviewTiles/NativeOverviewTileChart.swift`)
- The goal mark fills its target point only when the target is reached. Below the target the light keeps its gap before the target point. (`Sources/VeyrandiUI/DesignSystem/LumenGoalMath.swift`)

### VeyrandiUI: Overview charts accessibility

- The audio graph uses Double coordinates. Never invent money text from an interpolated coordinate. Never pick one label when distinct exact amounts share a coordinate. (`Sources/VeyrandiUI/CashFlowCharts/NativeOverviewChartAccessibility.swift`)
- Only the rank list is visible to assistive technology. Calling accessibilityHidden(false) would make an element of each placeholder bar, and VoiceOver would stop on a bar with no words. (`Sources/VeyrandiUI/OverviewTiles/NativeOverviewTileChart.swift`)

### VeyrandiUI: Overview layout

- Tabular digits make the longest percent text the widest one. The percent column takes that width. (`Sources/VeyrandiUI/Overview/NativeOverviewCategories.swift`)
- The Income node and the target column share one height through a fixed vertical size. Each band then keeps its share of the height from end to end. (`Sources/VeyrandiUI/CashFlowCharts/NativeOverviewFlowChart.swift`)
- The tap gesture comes before the long press. The page scroll stays free when a swipe starts on the current. (`Sources/VeyrandiUI/CashFlow/NativeOverviewHeroFlow.swift`)
- A source edit or foreground return keeps the same month on screen while it recalculates. A month step keeps the outgoing month for LumenHeroMotion.hold. A currency change clears old figures at once. (`Sources/VeyrandiUI/Overview/NativeOverviewScreen.swift`)
- The system large title starts 16 points from the edge at compact width and 20 at regular width. The month row uses these insets. (`Sources/VeyrandiUI/Overview/NativeOverviewScreen.swift`)
- The Overview root is the only writer of NativeOverviewSnapshotSession. A pushed page reads it and resolves its own subject. A recalculation of the same month then refreshes the page instead of popping it. (`Sources/VeyrandiUI/ReportSummary/NativeOverviewSnapshotSession.swift`)
- Hidden mode numbers the accounts in the stored order. The Accounts card keeps that order and shows no account type. (`Sources/VeyrandiUI/Overview/NativeOverviewSources.swift`)

### VeyrandiUI: Overview routes

- A route subject that is no longer in the published result resolves to nil. The page then shows its recovery state, never another subject. (`Sources/VeyrandiUI/ReportSummary/OverviewRouteResolution.swift`)
- The Other row of the Overview strip groups the smaller categories. It is not in the ledger result, so the resolver rebuilds it with NativeOverviewProjection.chartCategories. (`Sources/VeyrandiUI/ReportSummary/OverviewRouteResolution.swift`)
- A missing result or subject shows the recovery page, never another subject. (`Sources/VeyrandiUI/Overview/OverviewRouteView.swift`)
- The Cash flow card opens its pages with buttons, not with `NavigationLink`. In the Analytics report the card is one list row, and a tap that a link takes in a list row starts each link of that row. The list also draws its own chevron on a link in place of the capsule. (`Sources/VeyrandiUI/CashFlow/NativeOverviewCashFlow.swift`, `Sources/VeyrandiUI/CashFlowCharts/NativeOverviewFlowChart.swift`)

### VeyrandiUI: Overview runway

- A due day outside selectable shows its bar but takes no selection. A selected day then never shows the rows of other days. (`Sources/VeyrandiUI/Overview/NativeOverviewRunway.swift`)
- A tap selects a day. A press and hold, then a drag, scrubs between due days. A plain vertical drag still scrolls the page. (`Sources/VeyrandiUI/Overview/NativeOverviewRunway.swift`)
- NativeRunwayWeights gives layout hints only; no figure comes from the Double. Only items in the most frequent currency have a weight, because amounts in two currencies do not compare. (`Sources/VeyrandiUI/Overview/NativeOverviewRunway.swift`)
- The currency code breaks a tie between currencies of equal count. The bar heights then stay the same from launch to launch. (`Sources/VeyrandiUI/Overview/NativeOverviewRunway.swift`)

## Checks

[Rules and their checks](../rules.md) maps the rules of this document to these checks:
[`overview-install-owner`](../rules.md#source-rules), [`accessibility-unhide`](../rules.md#source-rules).
