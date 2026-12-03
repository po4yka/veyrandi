## Context

See proposal.md for the reason. This design builds on the archived stage 1 (`openspec/changes/archive/2026-11-28-add-life-time-display/design.md`) and the current `openspec/specs/life-time-display/spec.md`. Those rules stay: the earning basis, dated job rates, the currency of the basis, the unit of a value (minutes, hours, days from 48 hours), the wording ("of your life", "equivalent of", "stored"), the switch, the light, and Hide amounts.

How stage 1 shows time today (read on 2026-12-03):

- The environment has `lifeTimeUnit: Bool` and `nativeLifeTime: NativeLifeTime?` (`Sources/VeyrandiUI/Privacy/AmountsHidden.swift`); `AppShell` sets them, and `App/NativeDisplayUnitPreference.swift` keeps the unit per space on the device.
- Each stage-1 view reads both values and branches by itself: `NativeTransactionRow`, `LumenAccountRow`, `NativeTransactionSummary`, `NativeOverviewCashFlow`, `NativeAnalyticsCategoriesPage`, `NativeTransactionDayLineRow`, `NativeRecordLifeTimeSection`. Each one repeats the gap check, the money fallback, and the choice of wording.
- A single value is converted in the view with `NativeLifeTime.value(of:on:)`. A total is converted while the screen loads, off the main actor, as dated parts (`NativeLifeTimeFlow`, `day.totals.life`).
- Wording lives in `Localizer+LifeTime.swift`: `lifeTime`, `lifeTimeLong`, `lifeTimeRow`, `lifeOfYours`.
- Money is formatted by `Localizer.money(_:signed:)`: 371 call sites in 179 files of `VeyrandiUI` (count of `\.money\(` on 2026-12-03). By family: `Planning` 57 in 34 files (budgets, goals, subscriptions, charges), `Purchases` 47 in 19, `Overview` 47 in 17, `Finance` 44 in 22, `Capital` 36 in 22, `DesignSystem` 25 in 5, `Analytics` 16 in 4, `Plans` 12 in 8, `Analysis` 11 in 4. `HeroFigure.parts` has 19 more sites. `Localizer.money` takes a `Money` only: it knows neither the date of the amount nor what the amount means. That is the missing change point.
- AI answers are typed already: `NativeConversationSentence.Part` is `.text(String)` or `.amount(Money)`, with evidence that names records (dated) or values. The app renders the amount parts (`NativeConversationTurn`, `NativeAnalysisHistory`).
- Charts plot `Double` values from `NativeChartValue.plotted(_:)` and label the money axis at the call site (`NativeOverviewDailyChart`, `NativeBudgetPacePlot`, `NativeTrendLineChart`, `NativeSubscriptionPriceHistory`, `NativeChargeStream`).

## Goals / Non-Goals

**Goals:**

- One change point, so that a screen family gets the unit by changing its call sites once, mechanically, and a new screen cannot add a private unit branch.
- Each figure that is an amount of the person's money follows the unit; each figure that is a price, a rate, a percent, or an entry keeps money.
- Arithmetic that the screen shows stays true in time: "left" equals "limit − spent", "to go" equals "target − saved".

**Non-Goals:**

- The Mac app, widgets, notifications, exports, and the AI request (all stay money).
- A new mood of the light, or a change to the switch. New strings are only the time values inside the existing sentences of each figure, and a per-cycle suffix where the money form has one; EN and RU go through the String Catalog.
- Converting the model-written text of an AI answer.

## Decisions

### 1. The seam: a typed figure and one renderer

Three shapes were compared.

**A. A unit-aware `Localizer.money`.** `Localizer.money` reads the unit and the basis and converts each amount. No call site changes. Rejected: `Money` has no date, so every historical amount would use today's rate, which breaks the dated-rate requirement. It has no meaning either, so it would also convert unit prices, exchange rates, entry echoes, and review rows, and it could not choose "equivalent of" or a cycle. All 371 sites would change behavior at once with no review.

**B. A branch in each view (the stage-1 pattern).** Each view reads `lifeTimeUnit` and `nativeLifeTime` and formats time itself. Explicit, but each site repeats about ten lines of gap handling, fallback, wording, and hidden state; for 300 sites this is about 3,000 lines that can drift, and each new screen is one more place to forget Hide amounts. Rejected for scale; stage 1 used it for seven views.

**C. A typed figure and one renderer (selected).** The Application layer gets one value type, for example `NativeFigure`:

- `amount`: a `Money`, or an exact capital quantity in a currency (`ExactQuantity` with a money unit, which `Localizer.capitalAmount` formats today; `NativeLifeTime.hours(_:in:on:)` converts it);
- `time`: how to value it, one of: `on(FinancialDate)` for one dated amount, `parts(ExactRational?)` for hours that the loader already summed off the main actor from dated parts (nil when a part has no equivalent), or `planned(FinancialDate)` for an amount valued at a calculation date that the loader supplies (the renderer never reads the clock);
- `meaning`: `cost`, `income` (shown as an equivalent), `level` (a balance, value, or target: sign as the money form; an account row keeps the stage-1 word "stored"), or `change` (a signed gain, loss, or difference, shown as an equivalent);
- `cycle`: an optional period for a recurring amount ("each month"), independent of the meaning, so that recurring income and a monthly payment both have a form.

`VeyrandiUI` gets one renderer next to `Localizer+LifeTime.swift`, with four outputs:

- `Localizer.figure(_:signed:)` returns a shown and a spoken string, as `lifeTimeRow` and `money`/`spokenMoney` do today; a `FigureText` view wraps it for rows;
- `HeroFigure.Value` gets a time case, so that a lead keeps its attributed runs and its hidden variant;
- `Localizer.figures(_:)` takes the figures of one comparison block and returns all of them in time or all in money (the block fallback);
- `NativeChartValue` gets the axis rule: one unit for the axis from the largest absolute plotted hours, and plotted values in that unit.

The renderer is the only place that combines the unit, the basis, and Hide amounts for a figure. It returns money when the unit is money, when no basis exists, or when the figure has no equivalent; the time forms otherwise; and the existing currency mask when amounts are hidden. Today `AppShell` already sets `lifeTimeUnit` to false while amounts are hidden; the renderer does not depend on that.

A call site that must follow the unit changes from `text.money(amount)` to `text.figure(.cost(amount, on: date))`. A call site that must stay money does not change. So the migration is opt-in, family by family, and each diff is small and mechanical. The seven stage-1 views move to the renderer in the first stage and delete their branches; their tests must pass unchanged.

**D. Time as one more currency inside `Money`** (a pseudo-currency code). Considered because stage 1 says time "behaves as one more display currency". Rejected: it puts a non-ISO unit into the Core money type, lets arithmetic mix time and money, and breaks `docs/numerical-contracts.md`.

Why C: it is the smallest seam that knows the three facts the unit needs (amount, date, meaning). The date and the meaning come from the view model, which has them already; the view only names them. The renderer is one file to test in EN and RU, and one file to change if the day of life changes (owner question 7). A fitness check keeps the rule: a test lists each file that reads `\.lifeTimeUnit` or `\.nativeLifeTime` and fails on a file that is not in its allowlist. The allowlist starts as today's readers minus the views that stage 1 moves (it keeps the renderer, `AppShell`, `RootChrome`, `TransactionsRoot`, `NativeUnitSwitch`, `LumenUnitRing`, `NativeConverterSheet`, `NativeMonthStoryBody`, and the purchase check), and it can only shrink.

Cost: the loaders of comparison blocks and charts must compute hours off the main actor, as stage 1 does for day totals, because a figure over many records must not convert in `body`.

### 2. Values that keep money

A value changes unit only when it is an amount of the person's money. These keep money in each unit: a unit price or a quote (the price of one share, one litre, or one unit of a holding), an exchange rate, an interest rate, a percent or a share, a quantity, an amount entry field, the review of entered values before a save (it must echo what the person typed), the money and time rate itself, an amount in an original currency next to a converted one, exports, notifications, widgets, and the AI request. A percent or a ratio needs no unit: it is the same in both.

### 3. A comparison block in time

A budget, a goal, and a debt each show figures that the screen combines: limit, spent, left; target, saved, to go; principal, paid, remaining.

Decision: a figure that is a sum of records keeps the per-record dates of "Dated job rate" and "Period totals across rate changes", so the budget's spent in time equals the Transactions total for the same records. Each other figure (a limit, a target, a principal) uses the basis date of the block: today for a current or future period, the last day for a past period. A difference ("left", "to go", "over") is calculated from the time values, so "left" always equals "limit − spent" on the screen. The bar uses the ratio of the shown values. When the pay changed inside the period, the time ratio differs from the money ratio; this is true at the dated rates and visible only in the life-time unit.

Rejected: one basis date for every figure of the block. It keeps the money ratio, but it contradicts the per-record rule of the current spec for "spent", needs both requirements modified, and makes the budget's spent differ from the Transactions month total. The owner can still choose it (owner question 1).

If any figure of a comparison block has no equivalent, the whole block shows money (`Localizer.figures`), so that one block never mixes units.

### 4. Future amounts

A planned payment, a goal contribution, a renewal, a scheduled charge, a debt schedule, and a plan estimate have no earned rate yet. They use the earning basis of the calculation date, as the purchase check and the converter do in stage 1 (owner question 2). No caption on the screen; the detail names the basis.

### 5. Screen families

| Family | Life-time figures | Stays money | Meaning |
| --- | --- | --- | --- |
| Budgets (`Planning/NativeBudget*`, cash budgets) | limit, spent, left, over, daily allowance, pace chart | percent used, entry and cover forms | spent and limit `cost`, left and over by difference |
| Subscriptions and charges (`Subscriptions`, `Planning/NativeCharge*`) | price per cycle, yearly cost, price history points | price change percent | `cost` with a cycle, read "3 h each month" |
| Goals (`Planning/NativeGoal*`, `LumenTileGoal`) | target, saved, to go, contribution per month | percent reached, the date of reaching | target and saved `level`, contribution `level` with a cycle |
| Debts (`Capital/NativeDebt*`) | balance, interest paid and to pay, payment, payoff saving | interest rate, term | balance `level` (sign as the money form), interest and payment `cost` |
| Investments and capital lead (`Capital/NativeInvestment*`, `NativeCapitalLead`) | market value, net worth, gain or loss | return percent, share price, quantity, trade forms | value `level`, gain `change` (question 3) |
| Charts (`Charts`, chart views of each family) | plotted values, axis, readout | date axis | per the family |
| Plans (`Plans`) | option cost, estimate, scenario totals | probabilities, counts | `cost` at the calculation date |
| AI answers (`Analysis`, `Destinations/AskAI*`) | an `.amount` part that equals an evidence value of its sentence | model text, request, saved record, every other amount part | by value kind |
| Other surfaces: Calendar (`NativeCalendarGrid`, `NativePlannedRows`), month story, Places, trips (`OverviewContent/NativeTrip*`), Purchases tools (challenges, commitments, wait list), Analytics lead and report pages, Overview tiles, net-worth chart and upcoming, noncash capital | each amount of the person's money | runway months, the independence date and delay (`life-time-scenarios` owns them), counts | per figure |

Notes by family:

- Each figure keeps the sentence, the label, and the sign of its money form; only the value changes. So "720 left of 1,200" becomes "36 h left of 2.5 d", and a debt screen that says "You owe 9,600" says "You owe 20 d". This keeps the sign rule of "Life time for income and balances": the Accounts row of a loan and its Debts screen show the signs that their money forms show.
- Budgets. VoiceOver reads the long form. The over-budget sentence keeps its structure with a time value.
- Goals. "12 d of 40 d": the target is the price of the goal as time of work, which is the strongest new use. The target is not called stored.
- Debts. Interest is a cost the person pays. A receivable follows the same rule as an owed debt: the sign and the words of its money form.
- Investments. The market value and a negative net worth keep the sign of their money form. A gain is an equivalent, signed. A loss shows a minus sign; it is not a cost the person spent.
- Charts. A chart shows one unit on its value axis: the renderer picks minutes, hours, or days once from the largest absolute plotted value with the unit rule of the spec, and every tick uses that unit. The readout of a selected point uses the full value rule. Plotted values are hours, so the shape of a chart is the same in both units when one basis applies, and it can differ when the dated rates differ (as stage 1 accepted for Overview proportions). Hide amounts hides the axis labels and the readout, as today.
- AI answers. Evidence belongs to a sentence, not to an amount part (`NativeConversationSentence.evidence`), and a sentence can have two amounts. So an amount part follows the unit only when it equals the amount of one evidence value of its sentence. The value kind sets the basis: `spendingCurrent`, `spendingPrevious`, `totalCurrent`, `totalPrevious`, and `budgetSpent` are sums of their records at the record dates; `balance`, `budgetLimit`, `subscriptionCharge`, and `plannedPayment` use the date of the answer; `spendingChange` is a difference of two sums whose records the value does not split, so it stays money. Every other amount part stays money. The stored answer and the request do not change; the unit is display state (question 5).

No question here needs a SwiftUI comparison to settle: each figure keeps the sentence of its money form and takes a stage-1 time value ("6 h", "2.5 d", "equivalent of +12 h"). If the owner wants to see the budget lead in time before stage 2, `ios-ui-prototype` covers it.

### 6. Stages

Each stage is usable alone and merges alone:

1. The seam: `NativeFigure`, the renderer, the fitness check, and the move of the stage-1 views. No visible change.
2. Budgets, subscriptions, and charges.
3. Goals and debts.
4. Investments and the capital lead.
5. Charts: the shared axis rule, then the chart of each family that is already in time.
6. Plans.
7. AI answers.
8. The other surfaces of the table.

While the change is open, its delta is the contract: a family that has not landed shows money, and main code can be ahead of the main spec, whose scope still names fewer surfaces. The change is archived after stage 8, so the main spec never claims a surface that shows money.

## Risks / Trade-offs

- [A wrong meaning at a call site, for example a price marked as a cost] → The meaning is a required argument with no default; the review of each stage checks the table of decision 5; `money-reviewer` reviews each stage.
- [A figure over many records converts on the main actor] → Aggregates arrive as `parts` hours from the loader; the renderer converts only one dated amount.
- [After a pay change inside a period, the budget bar in time differs from the bar in money] → It is true at the dated rates; the detail names the basis date; owner question 1 offers the single-basis alternative.
- [Mixed units in an AI answer: a converted part next to a part in money, or model text that names an amount] → Owner question 5.
- [Life time on more screens becomes noise] → The switch stays off by default and returns in one action; a screen gains no new row, only a different unit in rows that exist.

## Migration Plan

No data migration: the unit is display state, and no store or schema changes. Each stage can be reverted alone; reverting stage 1 needs the later stages reverted first.

## Open Questions

The owner questions are in proposal.md. The tasks follow the recommended answers; an answer that differs changes only the stage it names.
