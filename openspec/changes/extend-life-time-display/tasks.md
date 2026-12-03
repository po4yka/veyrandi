# Tasks

The tasks follow the recommended answers to the owner questions in proposal.md. A different answer changes only the stage that the question names (1: stages 2 and 3; 2: stages 2, 3, and 6; 3: stage 4; 4: stage 3; 5: stage 7; 7: stage 1). Each stage merges alone; a family that has not landed shows money.

## 1. Stage 1: the seam, with no visible change

- [ ] 1.1 Add the typed figure to `Sources/VeyrandiApplication/Life` (a `Money` or an exact capital quantity; valuation: dated, summed hours, or planned at a supplied date; meaning: cost, income, level, change; an optional cycle), and verify it with a Swift Testing suite for each valuation, a capital quantity, and a figure with no equivalent.
- [ ] 1.2 Add the renderer next to `Localizer+LifeTime.swift` (`Localizer.figure` with shown and spoken forms, a `FigureText` view, a time case of `HeroFigure.Value`, and `Localizer.figures` for the block fallback), and verify it with a parameterized EN and RU suite: each meaning, a cycle, signs, zero, the 48-hour limit, minutes, the money fallback, the block fallback, and the hidden mask in each unit.
- [ ] 1.3 Move `NativeTransactionRow`, `NativeTransactionDayLineRow`, `NativeTransactionSummary`, `NativeRecordLifeTimeSection`, `LumenAccountRow`, `NativeOverviewCashFlow`, and `NativeAnalyticsCategoriesPage` to the renderer and delete their unit branches; verify that the existing life-time unit and UI tests pass unchanged with `./tools/test-ios.sh ui` filtered to their classes.
- [ ] 1.4 Add a fitness test with an allowlist of the files that read `\.lifeTimeUnit` or `\.nativeLifeTime` (today's readers minus the moved views), and verify that it fails on a planted read and passes on the tree.
- [ ] 1.5 Update `.agents/skills/ios-amount-display/SKILL.md` with the rule "a figure that follows the unit uses the renderer" and the table of values that keep money, and verify that the skill names the renderer file.

## 2. Stage 2: budgets, subscriptions, and charges

- [ ] 2.1 Make the budget loaders compute, off the main actor, the spent hours at the record dates and the limit hours at the block's basis date, with left and over from the time values, and verify the scenarios "Budget in the life-time unit", "Pay change inside a budget period", and "Figure with no equivalent in a block" in unit tests.
- [ ] 2.2 Move the budget lead, envelope figures, over sentence, daily allowance, and cash budget detail to the renderer; keep forms, percents, and covers in money; verify with the budget UI test classes in both units and with Hide amounts.
- [ ] 2.3 Move subscription and charge amounts to the renderer as per-cycle figures at the calculation date, and verify "Monthly subscription" in a unit test and one UI test.

## 3. Stage 3: goals and debts

- [ ] 3.1 Move goal target, saved, to go, and contribution to the renderer as one comparison block, and verify "Goal", "Percent of a goal", "Hidden goal", and "Figure with no equivalent in a block" in tests.
- [ ] 3.2 Move debt balance, interest, payment, and payoff saving to the renderer for owed and receivable debts, with the sign and sentence of each money form; keep the interest rate, term, and repayment review in money; verify "Debt interest", "Owed debt", "Scheduled debt payment", and "Review before a save".

## 4. Stage 4: investments and the capital lead

- [ ] 4.1 Move market value, capital total, net worth, and gain or loss to the renderer; keep price, quantity, return percent, and trade forms in money; verify "Gain", "Loss", and "Investment price" in tests and one Capital UI test.

## 5. Stage 5: charts

- [ ] 5.1 Add the shared axis rule (one unit from the largest absolute plotted value) and the readout rule to `Sources/VeyrandiUI/Charts`, and verify "Axis of a daily chart" and "Readout of a point" in unit tests.
- [ ] 5.2 Plot time in the charts of families already in the unit (`NativeOverviewDailyChart`, `NativeBudgetPacePlot`, `NativeTrendLineChart`, `NativeSubscriptionPriceHistory`, `NativeChargeStream`), keep the chart descriptors spoken in the same unit, and verify each chart in both units and hidden with its existing snapshot or UI test.

## 6. Stage 6: plans

- [ ] 6.1 Move option costs, estimates, and scenario totals of `Plans` to the renderer at the calculation date, and verify with the plan unit tests and one plan UI test in both units.

## 7. Stage 7: AI answers

- [ ] 7.1 Value an `.amount` part that equals an evidence value of its sentence by the value kind (record sums at record dates; balance, limit, charge, and planned payment at the answer date; spending change and every other part in money), and verify "Answer with record evidence" and "Amount with no matching value" in unit tests.
- [ ] 7.2 Render the amount parts of `NativeConversationTurn` and `NativeAnalysisHistory` through the renderer, check that the AI request and the saved answer do not change, and verify "Switch back to money" in a UI test.

## 8. Stage 8: the other surfaces

- [ ] 8.1 Move the amounts of Calendar, the month story, Places, trips, Purchases tools (challenges, commitments, wait list), the Analytics lead and report pages, Overview tiles, the net-worth chart and upcoming, and noncash capital to the renderer; keep runway months and independence dates; verify each family in both units and hidden with its existing UI test class.
- [ ] 8.2 Search `VeyrandiUI` for `Localizer.money` and `HeroFigure` call sites that are an amount of the person's money and not in "Values that keep money", and verify that none remains.

## 9. Integration

- [ ] 9.1 Run `./tools/openspec.sh validate extend-life-time-display --strict --no-interactive`, map each scenario to its test, and record the map and the device check of one root in each unit in `evidence.md`.

## Workflow follow-up

- Archive the change after stage 8 and the review of the money and design reviewers.
