## Why

The display unit switch changes money into time of life only on transactions, Overview, accounts, the purchase check, and the converter. Budgets, goals, debts, investments, subscriptions, charts, plans, and AI answers still show money, so in the life-time unit one app speaks two units, and the person cannot see a debt's interest or a goal as time of life. Stage 1 stopped here because the app formats amounts at about 370 call sites in 179 files with no shared point that knows the date and the meaning of a figure (`2026-11-28-add-life-time-display`, design decision 4).

## What Changes

- Add one shared display seam: a typed figure (the amount, its valuation date or dated parts, and its meaning) and one renderer that owns the unit, the time wording, the gap fallback, and Hide amounts. A call site that must change unit moves to the seam; a call site that must stay money does not change. The stage-1 surfaces move to the seam first with no behavior change.
- Give the life-time unit to budgets, subscriptions and recurring charges, goals, debts, charts, plans, and the other surfaces that show the person's money (Calendar, month story, Places, trips, Purchases tools, Analytics reports, Overview tiles), each family in its own stage. In the life-time unit a figure keeps the sentence, the label, and the sign of its money form; only its value changes.
- Define which values never change unit: unit prices, exchange and interest rates, percents, quantities, amount entry and the review of entered values, exports, notifications, and widgets.
- Define a block that compares figures (a limit and its spending, a target and its savings, a principal and its payments) in time: a sum of records keeps its record dates, each other figure uses the basis date of the block, and a difference is calculated from the time values, so that "left" equals "limit − spent" on the screen.
- Define the basis of a future amount: the earning basis of the calculation date.
- Capital (investments, the capital lead, net worth, noncash capital), AI answers, and the Mac app stay in money (owner answers of 2026-12-03; for the Mac also 2026-11-28).

## Capabilities

### New Capabilities

None.

### Modified Capabilities

- `life-time-display`: the display unit scope grows to each amount of the person's money in the iPhone and iPad app; new requirements set the values that keep money, the time form of a figure, comparison blocks, the basis of future amounts, and the rules of goals, debts, and charts. No existing requirement other than the scope changes.

## Impact

- Code: `Sources/VeyrandiApplication/Life` (the typed figure), `Sources/VeyrandiUI/SummaryCard` (the renderer next to `Localizer+LifeTime.swift`), and the view models and views of `Planning`, `Capital/NativeDebt*`, `Plans`, `Subscriptions`, `Charts`, `Overview`, `Analytics`, `Calendar`, `Places`, `Story`, `OverviewContent`, and `Purchases`. The seven stage-1 views (`NativeTransactionRow`, `NativeTransactionDayLineRow`, `NativeTransactionSummary`, `NativeRecordLifeTimeSection`, `LumenAccountRow`, `NativeOverviewCashFlow`, `NativeAnalyticsCategoriesPage`) lose their own unit branches.
- No storage, schema, sync, export, AI request, or widget change. No new dependency.
- Tests: one parameterized formatter suite for the renderer in EN and RU, one allowlist check of the files that read the unit and the basis, and targeted UI tests for each stage. New strings are only the time values in existing sentences and a per-cycle suffix, in EN and RU.

## Owner answers (2026-12-03)

1. Comparison block: spending keeps the record dates, as the Transactions total does; the limit or target uses the block's basis date; "left" is calculated in time.
2. Future amounts: the earning basis of the calculation date.
3. Investments and capital: money only. Investments, the capital lead, net worth, and noncash capital do not change unit.
4. Debts: the sentence and sign of the money form ("You owe 20 d"), with no dedicated wording.
5. AI answers: money only.
6. Mac app: stays in money; no later change is planned.
7. Day of life: 24 hours for now; the divisor stays in one place so that a later waking-time or free-time decision changes one file.
