## Why

The display unit switch changes money into time of life only on transactions, Overview, accounts, the purchase check, and the converter. Budgets, goals, debts, investments, subscriptions, charts, plans, and AI answers still show money, so in the life-time unit one app speaks two units, and the person cannot see a debt's interest or a goal as time of life. Stage 1 stopped here because the app formats amounts at about 370 call sites in 179 files with no shared point that knows the date and the meaning of a figure (`2026-11-28-add-life-time-display`, design decision 4).

## What Changes

- Add one shared display seam: a typed figure (the amount, its valuation date or dated parts, and its meaning) and one renderer that owns the unit, the time wording, the gap fallback, and Hide amounts. A call site that must change unit moves to the seam; a call site that must stay money does not change. The stage-1 surfaces move to the seam first with no behavior change.
- Give the life-time unit to budgets, subscriptions and recurring charges, goals, debts, investments and the capital lead, charts, plans, AI answers, and the other surfaces that show the person's money (Calendar, month story, Places, trips, Purchases tools, Analytics reports, Overview tiles, noncash capital), each family in its own stage. In the life-time unit a figure keeps the sentence, the label, and the sign of its money form; only its value changes.
- Define which values never change unit: unit prices, exchange and interest rates, percents, quantities, amount entry and the review of entered values, exports, notifications, and widgets.
- Define a block that compares figures (a limit and its spending, a target and its savings, a principal and its payments) in time: a sum of records keeps its record dates, each other figure uses the basis date of the block, and a difference is calculated from the time values, so that "left" equals "limit − spent" on the screen.
- Define the basis of a future amount: the earning basis of the calculation date.
- The Mac app stays in money (owner decision 2026-11-28). This change does not reopen it; see the owner questions.

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `life-time-display`: the display unit scope grows to each amount of the person's money in the iPhone and iPad app; new requirements set the values that keep money, the time form of a figure, comparison blocks, the basis of future amounts, and the rules of goals, debts, investments, charts, and AI answers. No existing requirement other than the scope changes.

## Impact

- Code: `Sources/VeyrandiApplication/Life` (the typed figure), `Sources/VeyrandiUI/SummaryCard` (the renderer next to `Localizer+LifeTime.swift`), and the view models and views of `Planning`, `Capital`, `Plans`, `Subscriptions`, `Charts`, `Overview`, `Analytics`, `Analysis`, and `Destinations/AskAI*`. The seven stage-1 views (`NativeTransactionRow`, `NativeTransactionDayLineRow`, `NativeTransactionSummary`, `NativeRecordLifeTimeSection`, `LumenAccountRow`, `NativeOverviewCashFlow`, `NativeAnalyticsCategoriesPage`) lose their own unit branches.
- No storage, schema, sync, export, AI request, or widget change. No new dependency.
- Tests: one parameterized formatter suite for the renderer in EN and RU, one allowlist check of the files that read the unit and the basis, and targeted UI tests for each stage. New strings are only the time values in existing sentences and a per-cycle suffix, in EN and RU.

## Owner questions

1. Basis of a comparison block. The proposal keeps the record dates for spending (as the Transactions total does), values the limit or target at the block's basis date, and calculates "left" in time, so the bar in time can differ from the bar in money after a pay change inside the period. The alternative values every figure of the block at one date: the bar matches money, but the budget's spent in time then differs from the Transactions total, and two existing requirements must change. Keep the record dates?
2. Future amounts. The proposal values a planned payment, a goal contribution, a subscription renewal, or a plan estimate at the earning basis of the calculation date, with no caption on the screen and the basis in the detail. A job with a known future pay term could use that term instead. Keep the calculation date?
3. Investment gain and loss. The proposal shows an unrealized or realized gain as an equivalent ("equivalent of +3 d"), like income, and keeps the return percent and every price in money. Is a gain in life time wanted at all, or does Capital keep only the stored value in time?
4. Wording of debts. The proposal keeps the sentence and sign of each money form ("You owe 20 d"), with no new word such as "owed", so that the Accounts row of a loan and its Debts screen agree. Is a dedicated debt wording wanted?
5. AI answers. The proposal changes only the amount parts that the app renders; the model text, the request, and the stored answer stay unchanged. If the model text names an amount in its own words, the answer mixes units. Accept this, or keep AI answers in money?
6. Mac app. It stays in money. Should a later change give it the unit switch, which needs the earning basis on the Mac first?
7. Day of life. One day is 24 hours today. A waking-time or free-time day is in preparation in another session; the seam keeps the divisor in one place, but the owner decides which day the wording names.
