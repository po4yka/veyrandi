# Design

## Context

Reference: the mockups at commit `dbf3c51f` of main (`docs/design/mockups/root-screens.html`, `upcoming-calendar.html`, `widgets.html`) and their handoffs. DESIGN.md sections 4, 5, 9, 10, 11, and 12 and `docs/design/chart-recipes.md` decide the forms. The chart skill (`.agents/skills/ios-charts/`) maps each form to Swift Charts or SwiftUI shapes. The native Overview already has Over time, Flow, the share strip, and the six tiles (`Sources/VeyrandiUI/Overview/`). This change adds the other charts and corrects two tiles.

## Goals and non-goals

Implement every chart that the mockups draw and that has a native data source, with its states, interactions, accessibility equivalent, and motion. Do not add a widget extension, a persisted subscription type, or an even-pace basis; those need owner decisions. Do not change financial rules: every value comes from the existing Core engines and Application projections.

## Decisions

- **Projection first.** Each chart has a projection in `VeyrandiApplication` (or a platform-neutral helper in `VeyrandiUI`) that turns exact domain values into chart rows: the plotted `Double` for geometry, the exact `Money` for text, the selection key, the color role, and the spoken text. Swift Testing tests cover the projection on the host. `Double` never becomes a shown or spoken amount.
- **Shared kit.** `Sources/VeyrandiUI/Charts/` holds `NativeChartGeometry` (axis steps, runs, nearest point), `NativeChartStyle` (track alpha, stroke widths, gaps), `NativeShareTrack`, `NativePlannedStripes`, `NativeChartReadout`, and `NativeTrendLineChart`. New charts reuse `OverviewColors` for the color roles, `Motion` for the motion tokens, `OverviewAmount` and `OverviewPresentation` for amounts, and `Localizer` for text. The kit track is the ink at 8 percent alpha in light and 14 percent in dark (DESIGN.md section 9, the token `trackAlpha`); the existing Overview charts still draw a fixed 10 percent and are not changed in this change, and a token-sourced track color set is a later owner question.
- **Trend lines.** Net worth history, account balance history, and the Liabilities tile use one `NativeTrendLineChart`. The current period starts at the last point before it, so the two lines share that point. A missing value breaks the line into runs.
- **Budget pace series.** The cumulative daily series needs the spending of each day of the period under the budget's rules. `BudgetEngine` exposes one public per-day spending helper that reuses the existing selection and conversion logic (`BudgetEngine.spend` and `BudgetSpendingIndex`), so the chart and the period total agree. The even-pace line and tick stay out until the domain model defines the basis (DESIGN.md section 5); the readout shows spent, left, or over.
- **Budget bar color.** A budget whose rules select exactly one category uses that category's identity color (`OverviewColors.category`); any other budget uses the ink.
- **Net worth history source.** `NativeOverviewSnapshot.capital.monthly` (six month ends and today, each with the actual historical cutoff) is the series. The range control offers the recent months (the last three month ends and today) only when at least three complete points fall in it and the whole history has more; otherwise it is absent. Selection opens the existing snapshot rows.
- **Account balance history.** A projection accumulates the unit's movements by financial day from the opening date to today in one pass over the ledger events, in the unit's currency, with no conversion. It runs off the main actor. The section shows only in a window about 1100 pt wide or wider; the shell root reads its width into the environment (`nativeWindowWidth`), because a page beside a sidebar cannot measure the window.
- **Subscription plan.** For each active subscription plan, `ObligationCalendar.expand` gives the charge dates of the 12 months from the month of today, and the effective `SubscriptionTerms` give the charge of each date. Charges in the plan's reporting currency enter the plot; a plan in another currency is listed with its original amount and stays out of the plot (no conversion is invented). Shares use the largest remainder at whole percents. The what-if is view state only.
- **Cost views.** The renewal calendar, the charge stream, the share of the month, and the what-if read the same plan projection. The comparison with the last 12 months is deferred: the ledger persists no `SubscriptionActualLink` records, so the recorded series has no source (deviation table). Months by type stays out: the native `Subscription` record has no stored type.
- **Swift Charts versus shapes.** Pace chart, trend lines, charge stream, and price history use Swift Charts (scale, axis, selection). Budget bars, share tracks, the balance bar, the hours bar, and the what-if bars are SwiftUI shapes. The radial plan is a `Canvas` with button overlays, because Swift Charts has no polar scale.
- **Selection.** Selection lives in view state and clears on a period step or a scope change. Each chart with a selection has visible Clear selection and detail actions. A tap selects; a second tap on the radial plan clears. Pointer hover is not added to the new charts in this change.
- **Routes.** The pages that the charts push are typed shell routes: the Subscription costs page, the budget days list, and the snapshot detail of the Net worth history; a route carries identifiers and the root of its stack, and the page resolves its subject from the current result.
- **Hidden amounts.** Every view reads `amountsHidden`. Tracks, gridlines, and dates stay; marks, rules, annotations, readout values, percents, direction words, and spoken values hide; the subscription views hide and keep their names.

## Mockup to native deviations

| Mockup element | Native choice | Reason |
| --- | --- | --- |
| Even pace line and tick (`paceChart`, `mini`) | Absent; readout shows spent, left, or over | DESIGN.md section 5: the domain defines the basis before implementation; no definition exists |
| Negative-colored part of the pace line above the limit | Kept, as the budget bar rule colors an overflow | The mockup marks it as a proposal (root-screens.html comment near `paceChart`); the owner can revert it |
| Limit rule at the stated limit | The effective capacity of the period, which includes rollover carry | `budRead` and the engine use the capacity; a carry would otherwise contradict the Remaining figure |
| Transactions day-total bar (handoff row of 2026-10-08) | Absent | The current mockup day header has no bar; the native list has no day headers, which is a separate Transactions change |
| Account balance history in a trailing column of the wide account page | A section of the account detail that shows only in a window about 1100 pt wide or wider | DESIGN.md section 11 (owner decision 2026-10-15) omits the history in a narrower window; the native account page has no records column yet, so the section sits inline in the wide window |
| Current period of a daily balance line | The month of today | DESIGN.md names the rule and no period unit; the month matches the net worth history |
| Twelve-month window of the plan | The 12 calendar months after the month of today | Both mockups use this window (`SC_MONTHS`, `fcMonths`); the terms are finite ranges, so a plan that ends inside the window says so |
| Comparison with the last 12 months (`svCompare`) | Deferred; not in this change | The ledger persists no subscription actual links, so the recorded series has no data source. The projection, chart, and tests were written and then removed rather than shipped inert; the follow-up is a persisted actual-link collection in the planning catalog |
| Envelope bars on every budget row | Bars with the status on the expense-limit budget rows of Planning and of the Overview Budget block; a cash-assignment budget row shows its name | The engine's remaining amount of a cash budget is the outstanding funded cash, so Left or Over would misstate it; owner question |
| Identifiers on the budget bar and the balance bar | None on the bars; a UI test reads the status from the combined row `native.budget.row.<uuid>`, and `native.chart.balanceBar` sits on the Net worth figure row | The bars are decorative and hidden from accessibility, and an identifier inside a combined row is not reachable either |
| Subscription names in hidden mode | The costs page keeps the names (spec and chart recipe); the Planning rows and the Overview block mask them as before | Two existing surfaces follow the earlier masking rule; the owner decides which rule wins |
| Price history step labels (`swPriceChart`) | Every step keeps its amount and start day, on two lines when steps are close | The spec asks for both on every step |
| What-if switches (`svWhatIf`) | A switch that is on keeps the subscription in the plan; off leaves it out; the saving headline shows once a switch is off, and the caption of the switches carries the prompt | The spec words the comparison as the plan without the switched-off subscriptions; one prompt instead of the same sentence twice |
| Radial spoke labels above about 23 subscriptions overlap | No cap; a comment and a 24-subscription preview record it | DESIGN.md names no grouping for the By subscription spokes; owner question |
| Months by type (`svByType`) | Absent | The native Subscription record stores no type |
| Hatched converted part of the balance bar | Absent; the estimate flag marks the figure with ≈ | The capital projection has no converted-share amount |
| Tint triangle at a price change (`svStream`) | Arrow symbol and new price in chart ink | Owner decision 2026-10-14 |
| Account history single ink line (`recAcctHistoryBlock`) | Neutral earlier months, tinted current month | DESIGN.md section 5 trend-line rule wins over the mockup |
| Large-dot threshold of EUR 20 (`svCalendar`) | A charge at least 60 percent of the largest charge | No currency constant in native rules |
| Shares in another currency (`scPageBody`) | Named rows with original amounts outside the plot | No invented conversion |
| JavaScript cents arithmetic | Core exact quantities; quantization at display only | Numerical contracts |
| CSS pixel sizes | Dynamic Type text styles and scaled metrics | Native text sizes |
| Review panels and scenario toggles | Not copied | Review layer |

## Motion plan

Trend lines, the pace chart, and the radial plan appear without motion on first view. A period or range change animates the marks on the settle curve (`Motion.settle()`, 0.35 s, no overshoot) through Swift Charts implicit animation keyed on the row array; a `Canvas` plan animates its radii with `animatableData`. Readouts update at once; the value uses a numeric text transition where it rolls between selections. The what-if bars animate their widths on the settle curve. Reduce Motion removes the animations; hidden mode shows the final state at once. No haptic is added: taps use native button feedback, and the new charts have no scrub.

## Public test boundaries

- Host Swift Testing: `NativeChartGeometry`; the budget per-day spending helper and the pace projection; the balance history projection; the subscription plan projection (months, by subscription, shares, other currency, calendar flags, stream spans, what-if arithmetic); the net worth range rule. Expected values are calculated by hand in each test.
- Previews: each new view has a `+Previews.swift` with loaded, empty or incomplete, hidden, Russian, and one accessibility size, from private synthetic fixtures with stated totals.
- Native: the unsigned Simulator build; the existing `NativeBudgetTests`, `NativeCapitalTests`, `NativeOverviewTests`, and subscription UI tests keep passing; new UI probes read the accessibility identifiers `native.chart.*` for the budget pace chart, the net worth history, the account history, and the subscription costs page.

## File ownership

Parallel workers own disjoint files. Shared files (`Localizable.xcstrings`, the component crosswalk, `tasks.md`, `evidence.md`, the root handoff) are merged by the parent. Kit files are read-only for workers; a kit change is a request to the parent.

## Risks

- A budget with many events and a long custom period makes a per-day series expensive; the projection runs once per basis off the main actor and the helper iterates the index once.
- The radial plan's touch targets are buttons in an overlay; a label that would overlap another needs a render check at the largest text size.
- Views compile only on iOS. The host `swift test` proves the projections; the Simulator build proves compilation; the native lanes and renders prove the behavior. The final report names each check that did not run.
