# Tasks

The owner answered the open questions on 2026-12-03 (proposal.md). Each stage merges alone; a family that has not landed shows money.

## 1. Stage 1: the seam, with no visible change

- [x] 1.1 Add the typed figure `NativeFigure` to `Sources/VeyrandiApplication/Life` (valuation: dated, summed hours, or refund; meaning: cost, income, level, change; the block rule), and verify it with `NativeFigureTests` for each valuation, a figure with no equivalent, and a block.
- [x] 1.2 Add the renderer `FigureRenderer` with the `@Figures` property wrapper next to `Localizer+LifeTime.swift`, and `Localizer.figure(_:as:)` in place of `lifeTimeRow`; verify it with the parameterized EN and RU suite `FigureRendererTests`: each meaning, signs, zero, the 48-hour limit, minutes, and the money result in the money unit, with no basis, with Hide amounts, with no equivalent, and for a block.
- [x] 1.3 Move `NativeTransactionRow`, `NativeTransactionDayLineRow`, `NativeTransactionSummary`, `NativeRecordLifeTimeSection`, `LumenAccountRow`, `NativeOverviewCashFlow`, and `NativeAnalyticsCategoriesPage` to the renderer and delete their unit branches; verify that the existing life-time unit and UI tests pass unchanged with `./tools/test-ios.sh ui` filtered to their classes.
- [x] 1.4 Add a fitness test with an allowlist of the files that read `\.lifeTimeUnit` or `\.nativeLifeTime` (today's readers minus the moved views), and verify that it fails on a planted read and passes on the tree.
- [x] 1.5 Update `.agents/skills/ios-amount-display/SKILL.md` with the rule "a figure that follows the unit uses the renderer" and the table of values that keep money, and verify that the skill names the renderer file.

## 2. Stage 2: budgets, subscriptions, and charges

- [x] 2.1 Add `NativeBudgetTime` and `NativeBudgetPace.time(in:today:)`: the spent hours sum the loaded daily spending of the pace at each day's earning basis, the limit hours use the basis of the block (today, or the last day of a past period), and left is limit minus spent in time. The pace loader already holds one total for each day, so the conversion is at most one for each day of the period, not one for each record. Verify "Budget in the life-time unit", "Pay change inside a budget period", and "Figure with no equivalent in a block" in `NativeBudgetTimeTests`.
- [x] 2.2 Add a time form to `LumenMoneyText` (the budget lead uses it, not `HeroFigure`), and move the budget lead figure, the lead sentence, the even pace line, the envelope left and over rows, the envelope over sentence, and the cash budget pool and balance rows to the renderer. Keep in money: the budget terms and period rows of the budget detail, the budget check warnings (limits against income), forms, percents, and covers. Budgets have no daily allowance figure. Verify with `NativeCardSystemTests/testPlanningLeadStatesTheBudgetInLifeTime` and the budget UI test classes.
- [x] 2.3 Move the subscription prices with a cycle suffix ("each month", "each year") and the planned yearly cost by type to the renderer, valued at the calculation date. The money form already has a separate suffix, so the renderer needs no per-cycle form. Keep in money the comparison with the last 12 months, because its recorded total has no record dates. Verify "Monthly subscription" in `FigureRendererTests` and run `NativeSubscriptionTests`.

## 3. Stage 3: goals and debts

- [x] 3.1 Move the goal detail amounts (target, monthly contribution, minimum reserve, funded, still needed, overfunded) to the renderer as one comparison block at the basis date of the calculation day, with `FigureRenderer.texts(_:)`; the unassigned pool is a separate figure. Funded is the balance of assigned cash, not a sum of spending records, so it uses the basis date of the block, and still needed and overfunded equal the time difference of target and funded at that basis. Move the contribution suggestion (calculation date), each contribution and release (the day of its record), and the remaining amount (calculation date). The percent reached and the goal lead stay as they are. Verify "Goal", "Hidden goal", and "Figure with no equivalent in a block" in `FigureRendererTests`, and `NativeGoalTests/testGoalShowsItsTargetInLifeTime`.
- [x] 3.2 Move the debt detail amounts to the renderer: remaining principal and overpayment credit as `level`, accrued interest, fees, minimum payment, the next payments (calculation date), and each repayment (its date) as `cost`; the repayment plan sentences (total, interest, remaining) and the payment schedule at the calculation date. `NativeDebtAmountRow` shows time only when the caller gives a date, so the review sheet and the forms keep money ("Review before a save"). Keep in money: the interest rate, term, the entry forms, and the debt rows of the Capital root, because Capital stays one money screen (owner answer of 2026-12-03). No debt screen has a "You owe" sentence; the principal row keeps the sign of its money form. Verify "Debt interest", "Owed debt", and "Scheduled debt payment" in `FigureRendererTests`, and run `NativeDebtTests` and `NativeDebtInterestTests`.

## 4. Stage 4: charts

- [x] 4.1 Add the shared axis rule `NativeChartTimeAxis` to `Sources/VeyrandiUI/Charts`: one unit (minutes, hours, or days) from the largest absolute plotted value with the thresholds of "Unit of a life-time value", values plotted in that unit so automatic ticks are round, and each tick label in that unit. The readout rule is the renderer (`FigureRenderer.text`), which picks the unit of each value; `FigureRenderer.hours(_:on:)` gives the plotted hours. `NativeChartReadout` and `OverviewAmount` take an optional time form. Verify "Axis of a daily chart" and "Readout of a point" in `NativeChartTimeAxisTests`.
- [x] 4.2 Plot time in `NativeOverviewDailyChart` (columns, category split, average line, axis, callouts, day scrubber, chart descriptor), `NativeBudgetPacePlot` and its readout, the account balance history (`NativeTrendLineChart` through `NativeBalanceHistorySection`, and its opening, lowest, and latest rows), `NativeSubscriptionPriceHistory`, the subscription plan readout, and `NativeChargeStream`. A chart with one plotted amount with no equivalent shows money as a whole, and its readouts and descriptor follow the chart. Past points use the basis of their date; planned steps and charges use the basis of the calculation date. The daily average line converts the money average with the ratio of the absolute hours and money of the plotted days. Known limits: the budget pace descriptor summary sentence and the over-limit segments keep the money rule (a time sentence needs a new catalog string; a day can be over in money and not in time); the subscription plan bar chart and plan rows of the costs page stay in money until stage 6. Verify with `NativeLifeTimeUnitTests/testTheDailyChartPlotsTimeInTheLifeTimeUnit`, `NativeChartTests` (both units and hidden), and `NativeLifeTimeUnitTests`.

## 5. Stage 5: plans

- [x] 5.1 Move option costs, estimates, and scenario totals of `Plans` to the renderer at the calculation date, and verify with the plan unit tests and one plan UI test in both units. `NativePlanAmount` takes a meaning and renders time at the calculation date: cost lines, estimate, quote range, cost and funding figures, payment stages, the plans summary and row cash, and option comparison totals are `cost`; the comparison difference and the scenario balances are `level`. Forms, entry and estimate sheets, templates, and linked records stay in money. UI test `NativePlansTests/testPlanCostShowsInMoneyAndInLifeTime`.

## 6. Stage 6: the other surfaces

- [ ] 6.1 Move the amounts of Calendar, the month story, Places, trips, Purchases tools (challenges, commitments, wait list), the Analytics lead and report pages, Overview tiles and upcoming to the renderer; keep runway months and independence dates; verify each family in both units and hidden with its existing UI test class.
- [ ] 6.2 Search `VeyrandiUI` outside Capital and AI answers for `Localizer.money` and `HeroFigure` call sites that are an amount of the person's money and not in "Values that keep money", and verify that none remains.

## 7. Integration

- [ ] 7.1 Run `./tools/openspec.sh validate extend-life-time-display --strict --no-interactive`, map each scenario to its test, and record the map and the device check of one root in each unit in `evidence.md`.

## Workflow follow-up

- Archive the change after stage 6 and the review of the money and design reviewers.
