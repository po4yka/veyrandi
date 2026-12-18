---
paths:
  - Sources/VeyrandiUI/Destinations/PlanningRoot.swift
  - Sources/VeyrandiUI/CashBudgets
  - Sources/VeyrandiUI/Planning/NativeBudgetCycleFields.swift
  - Sources/VeyrandiUI/Planning/NativeCashBudgetStandingSection.swift
  - Sources/VeyrandiApplication/Planning/NativeBudgetPreparation.swift
  - Sources/VeyrandiApplication/Planning/NativeBudgetBarShares.swift
  - Sources/VeyrandiApplication/Planning/NativeCashBudgetStanding.swift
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

### Requirement: Planning shows every budget without a contradiction
The Budgets group of Planning SHALL list each active budget, an expense budget and a cash budget alike, with its left or over figure. It MUST NOT say that there is no budget while it lists one.

#### Scenario: Only a cash budget
- **WHEN** the book holds one cash budget and no expense budget
- **THEN** Planning lists the cash budget with its figure and shows no "No budget yet" text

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
