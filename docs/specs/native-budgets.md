---
paths:
  - Sources/VeyrandiUI/Destinations/PlanningRoot.swift
  - Sources/VeyrandiUI/Planning/NativeBudgetDetail.swift
  - Sources/VeyrandiUI/Planning/NativeBudgetForm.swift
  - Sources/VeyrandiUI/PlanningDashboard/NativePlanningMenu.swift
  - Sources/VeyrandiUI/PlanningDashboard/NativePlanningStartHint.swift
  - Sources/VeyrandiUI/CashBudgets
  - Sources/VeyrandiUI/Planning/NativeBudgetCycleFields.swift
  - Sources/VeyrandiUI/Planning/NativeCashBudgetStandingSection.swift
  - Sources/VeyrandiApplication/Planning/NativeBudgetPreparation.swift
  - Sources/VeyrandiApplication/Planning/NativeBudgetBarShares.swift
  - Sources/VeyrandiApplication/Planning/NativeCashBudgetStanding.swift
  - Sources/VeyrandiApplication/Entry/NativeEntryBudgetProjection.swift
  - Sources/VeyrandiUI/Entry/NativeEntryBudgetLine.swift
---
# native-budgets Specification

## Purpose
Tell a person on iPhone and iPad how much is left in each budget, or by how much it is over, for the same period that the rest of the app counts.

## Requirements

### Requirement: A new budget starts with the calendar month
A new budget, from Planning or from Overview, SHALL start on the first day of the current month, repeat each month and end on the last day of the eleventh month after it. Its spent figure SHALL then count the same records as the month on Overview. The form SHALL use the words Start date, Repeat every and Repeat until.

#### Scenario: New budget in the middle of a month
- **WHEN** a person makes a new budget on 17 December 2026
- **THEN** it starts on 1 December 2026, repeats every month and repeats until 30 November 2027
- Test: `NativeBudgetNewMonthTests.aNewBudgetStartsOnTheFirstDayOfTheMonthAndRunsTwelveWholeMonths`

#### Scenario: New budget from Overview
- **WHEN** a person makes a budget with New budget in the budget block of Overview
- **THEN** its start date is the first day of the month and it repeats until the last day of the twelfth month
- Test: `NativeBudgetDateAccessibilityTests.testBudgetFromOverviewStartsWithTheMonth`

#### Scenario: Spent equals the expense of the month
- **WHEN** a monthly budget has expenses of 40.10 and 55.90 in September and others in August and October
- **THEN** its spent figure for September is 96.00, the same as the expense total of September
- Test: `NativeBudgetNewMonthTests.spentInAMonthlyBudgetEqualsTheExpenseOfTheSameMonth`

### Requirement: Amount fields name themselves once
Each amount field of a budget, an envelope, a cash budget, and a scheduled payment SHALL show its name one time, before the value. An empty field SHALL show 0. While amounts are hidden, a field with a saved amount SHALL show "•••". VoiceOver SHALL read the name of the field.

#### Scenario: Envelope with hidden amounts
- **WHEN** amounts are hidden and a person opens the editor of a budget with the envelope Groceries
- **THEN** the row shows Groceries one time and "•••" at the trailing edge
- **AND** VoiceOver reads the field as Groceries
- Test: `NativeBudgetEnvelopeTests.testRemovingAnEnvelopeInTheEditorSavesAndUndoes`

### Requirement: The category list stays behind its title
The budget form SHALL present Choose a category, so that at the accessibility text sizes the categories that scroll below its title row are not readable through that row.

#### Scenario: Choose a category at the largest size
- **WHEN** a person at the largest text size opens Add an envelope in a new budget and scrolls the category list
- **THEN** the title row reads only Choose a category
- Test: `NativeBudgetEnvelopeTests.testCategoryListStaysUnreadableBehindTheTitleAtTheLargestTextSize`

### Requirement: Planning shows every budget without a contradiction
The Budgets group of Planning SHALL list each active budget, an expense budget and a cash budget alike, with its left or over figure. It MUST NOT say that there is no budget while it lists one.

#### Scenario: Only a cash budget
- **WHEN** the book holds one cash budget and no expense budget
- **THEN** Planning lists the cash budget with its figure and shows no "No budget yet" text

### Requirement: Planning starts with what needs attention
Planning SHALL show the Budgets group first, so that an overspent budget is the first fact on the page, and Upcoming with the next payment after it. Goals, the open trip, subscriptions and repeating payments SHALL follow. When the book has no budget, goal, subscription or repeating payment, Planning SHALL say "Budgets, goals, and subscriptions show here." and "To make one, open More." The More menu SHALL list the budget command first and New goal second. A new budget, cash budget or goal from Planning SHALL start with the reporting currency.

#### Scenario: Budgets before goals
- **WHEN** the book holds a cash budget and a goal
- **THEN** the budget row is above the goal row
- Test: `NativePlanningFirstTests.testBudgetsComeFirstAndAGoalTakesFourTapsToSetMoneyAside`

#### Scenario: Empty Planning
- **WHEN** the book holds an account and no plan
- **THEN** Planning says that budgets, goals, and subscriptions show there and that More makes one
- Test: `NativePlanningFirstTests.testEmptyPlanningNamesBudgetsGoalsAndSubscriptions`

### Requirement: The budget page answers first
The page of an expense budget SHALL show the envelopes and the pace first. The periods SHALL follow, newest first, from the current period back; a period that has not started MUST NOT show. Each period SHALL use the words Spent, Carried to the next period and Left. The setup rows (Expense limit, Currency, Limit, Repeat every, Start date, Repeat until and the rollover) SHALL come after the periods. The budget form SHALL say "A budget limits what you spend in each period." and the cash budget form SHALL say "A cash budget sets money aside for one category before you spend it." The cash budget forms MUST NOT show the space name, the decimal separator, the check day or the time zone, because nobody chooses them.

#### Scenario: Setup after the answer
- **WHEN** a monthly budget that starts today is open
- **THEN** the envelopes and the pace come first, then the current period, then the setup rows, and none of the later periods shows
- Test: `NativePlanningContrastTests.testLightBudgetRegularLimitAndMeaningfulCaptionContrast`

### Requirement: A cash budget says what is left or how much it is over
For the current period, a cash budget SHALL count left as the money set aside less the money spent in its category. A negative result SHALL show as over, by the difference. The money set aside but not yet marked as used MUST NOT be shown as left. The page SHALL show this answer first. Each period row SHALL use the same rule and the words Left or Over. When a rate is missing, the page SHALL name the currency and offer to add a rate. A figure that uses a converted or rounded amount SHALL show the ≈ mark.

#### Scenario: Spent above the money set aside
- **WHEN** 20.00 is set aside in a weekly cash budget and 30.80 and 9.00 are spent in its category
- **THEN** the page and the Planning row say 19.80 over
- Test: `NativeCashBudgetStandingTests.spendingAboveTheMoneySetAsideIsOverByTheDifference`

#### Scenario: Spent below the money set aside
- **WHEN** 20.00 is set aside and 15.50 is spent
- **THEN** the page and the Planning row say 4.50 left
- Test: `NativeCashBudgetStandingTests.spendingBelowTheMoneySetAsideLeavesTheDifference`

#### Scenario: All of it spent
- **WHEN** 20.00 is set aside and 20.00 is spent
- **THEN** the page says 0.00 left
- Test: `NativeCashBudgetStandingTests.spendingExactlyTheMoneySetAsideLeavesZero`

### Requirement: A cash budget shows money in other currencies
The cash budget page SHALL show, for each other currency in the accounts that fund it, the amount in that currency. When a rate exists, the page SHALL show the value in the budget currency with the ≈ mark and the saved rate that was used, because that value adds to the money that is available. When no rate exists, the page SHALL say that the amount is not counted and offer to add a rate; it MUST NOT show such money as counted, even at zero. The money that is not set aside SHALL use the words Not set aside.

#### Scenario: One currency with a rate, one with none
- **WHEN** an EUR budget is funded by accounts that hold 500 EUR, 1000 USD at a rate of 0.92, 40, 60 and 0 GEL with no rate, and 0 RUB with no rate
- **THEN** the page shows 1000 USD counted as ≈ 920 EUR with the rate 1 USD = 0.92 EUR, one row of 100 GEL not counted, and no RUB row
- Test: `NativeCashBudgetStandingTests.moneyInOtherCurrenciesShowsItsValueAndRateOrThatItIsNotCounted`

### Requirement: The entry form shows what is left after the expense
Below the amount of an expense, the entry form SHALL show one line with the amount that is left in the budget after this record and the last day of the budget period, or the overspend in words. The budget engine SHALL calculate the value from the book with this record applied. An edit SHALL replace the saved amount and SHALL NOT count it two times. For a record on a later day of the period, the calculation SHALL include the saved records through that day. For a period that did not start, a balance that the period carries and that can still change SHALL make the value not complete. If more than one budget counts the record, the line SHALL use the first active budget with a spending limit in the order of the book. The line SHALL NOT show when no budget counts the record, when the value is not complete, for a period that ended, for a record that is not an expense, or when amounts are hidden. The value SHALL change with no digit animation.

#### Scenario: An expense inside the limit
- **WHEN** 30.00 of a budget of 100.00 is spent and the person types 12.50
- **THEN** the line shows that 57.50 is left until the last day of the period
- Test: `NativeEntryBudgetProjectionTests`

#### Scenario: An expense above the limit
- **WHEN** the budget is 80.00 and the person types 120
- **THEN** the line shows that the budget is over by 40.00
- Test: `NativeEntryTests.testExpenseShowsWhatIsLeftInTheBudgetWhileTyping`

#### Scenario: A rate is missing
- **WHEN** the record is in another currency and no rate gives its value in the budget currency
- **THEN** the form shows no line
- Test: `NativeEntryBudgetProjectionTests`
