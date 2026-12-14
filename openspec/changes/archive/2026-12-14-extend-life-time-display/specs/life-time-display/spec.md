## MODIFIED Requirements

### Requirement: Display unit scope

The selected unit SHALL apply to each amount of the person's money on each screen of the iPhone and iPad app, except the values of "Values that keep money". Investments, the capital lead, net worth, noncash capital, and AI answers SHALL show money. The purchase check and the converter SHALL show the time of the entered amount in each display unit. The Mac app SHALL show money.

#### Scenario: Budget in the life-time unit

- **WHEN** the life-time unit is selected, a budget has a limit of 1,200 and spending of 480, and the earning basis is 20 for each eligible hour on each date
- **THEN** the budget shows 2.5 days for the limit, 24 hours for the spending, and 36 hours left

#### Scenario: Converter in the money unit

- **WHEN** the money unit is selected, amounts are visible, and a person enters 120 in the converter with an earning basis of 20 for each eligible hour
- **THEN** the converter shows 6 hours of life

#### Scenario: Screen outside the scope

- **WHEN** the life-time unit is selected on the iPhone and the person opens the Mac app
- **THEN** the Mac app shows each amount in money

#### Scenario: Investment in the life-time unit

- **WHEN** the life-time unit is selected and a person opens an investment with a market value of 9,600 and a gain of 1,440
- **THEN** the investment shows both amounts in money

#### Scenario: AI answer in the life-time unit

- **WHEN** the life-time unit is selected and an AI answer names spending of 480
- **THEN** the answer shows 480 in money

## ADDED Requirements

### Requirement: Values that keep money

In the life-time unit a value that is not an amount of the person's money SHALL keep its money or number form: a unit price or quote, an exchange rate, an interest rate, a percent or share, a quantity, a duration, an amount entry field, the review of entered values before a save, and an amount in an original currency next to a converted amount. The purchase check and the converter keep their own rule. Notifications, exports, and the request to an AI provider SHALL use money in each unit.

#### Scenario: Investment price

- **WHEN** the life-time unit is selected and a person opens an investment with a share price of 50
- **THEN** the share price shows 50 in money

#### Scenario: Percent of a goal

- **WHEN** the life-time unit is selected and a goal is 30 percent reached
- **THEN** the goal shows 30 percent

#### Scenario: Review before a save

- **WHEN** the life-time unit is selected and a person reviews a debt repayment of 300 before saving it
- **THEN** the review shows 300 in money

### Requirement: Time form of a figure

In the life-time unit a figure SHALL keep the sentence, the label, and the sign of its money form, and only its value SHALL change to time. An estimated figure SHALL keep its estimate mark in time: the shown value starts with "≈" and the spoken value starts with "About". A caption of a time figure SHALL not name a currency code. A figure with no equivalent SHALL show its money form. Hide amounts SHALL show the existing currency mask in each unit, and no time value SHALL be shown or spoken.

#### Scenario: Owed debt

- **WHEN** the life-time unit is selected, a debt screen shows "You owe 9,600", and the earning basis is 20 for each eligible hour
- **THEN** the debt screen shows "You owe 20 days"

#### Scenario: Hidden goal

- **WHEN** the life-time unit is selected and Hide amounts is on
- **THEN** each goal figure shows the same mask as in the money unit and no time value is shown or spoken

#### Scenario: Budget without an earning basis

- **WHEN** the life-time unit was selected and the earning basis is no longer available
- **THEN** each budget figure shows money

### Requirement: Comparison block in time

A block that combines figures, such as a limit with its spending and the amount left, or a target with its savings and the amount to go, SHALL value a sum of records at the dates of the records, SHALL value each other figure at the basis date of the block, and SHALL calculate a difference of figures from their time values. The basis date SHALL be the current day for a current or future period and the last day for a past period. The bar SHALL use the ratio of the shown values.

#### Scenario: Pay change inside a budget period

- **WHEN** the life-time unit is selected, a monthly budget has a limit of 1,200, the selected job paid 16 for each eligible hour until the 15th and 20 after it, today is after the 15th, and spending is 320 before the 15th and 200 after it
- **THEN** the budget shows 2.5 days for the limit, 30 hours for the spending, and 30 hours left
- **AND** the bar shows one half

#### Scenario: Figure with no equivalent in a block

- **WHEN** the life-time unit is selected and one figure of a goal block has no usable exchange quote
- **THEN** each figure of the goal block shows money

### Requirement: Block state follows money

If the over or under state of a comparison block, or the sign or zero of its amount left, its change, or a net or spent figure, in time differs from money, each figure of the block SHALL show money. A figure outside a block follows the same rule alone. A list of rows, a calendar grid, and a chart, with its points and its limit line, are each one block.

#### Scenario: Over state differs in time

- **WHEN** the life-time unit is selected, a monthly budget has a limit of 1,200, spending is 1,100 at 10 for each eligible hour, and the job pays 20 from today
- **THEN** the budget shows money, because it is not over in money and its spending of 110 hours is over its limit of 60 hours

#### Scenario: Net sign differs in time

- **WHEN** the life-time unit is selected and a week has an expense of 100 at 20 an hour and a linked refund of 110 for a purchase made at 40 an hour
- **THEN** the week total shows money, because the net is -10.00 in money and 2.25 hours of spending in time

#### Scenario: Chart point differs in time

- **WHEN** the life-time unit is selected and one day of a daily chart is +89.37 in money and -20 hours in time
- **THEN** the chart plots money for each day, with its money axis and readouts

### Requirement: Share in time

In the life-time unit a share shown next to time figures SHALL be calculated from their time values, and SHALL keep its percent form. Ranked rows and segments SHALL follow the time order in the life-time unit.

#### Scenario: Category share after a pay change

- **WHEN** the life-time unit is selected and a period has 3 days of Housing in a total of 4.3 days, while Housing is 52% of the money spending
- **THEN** the Housing share shows 70%

#### Scenario: Rank after a pay change

- **WHEN** the life-time unit is selected, Food is 480 of money spending at 10 an hour and Housing is 520 at 20 an hour
- **THEN** Food is ranked first with 48 hours, and Housing second with 26 hours

### Requirement: Basis of a future amount

A planned or future amount, such as a scheduled payment, a goal contribution, a renewal, a scheduled charge, or a plan estimate, SHALL use the earning basis of the calculation date in the life-time unit.

#### Scenario: Monthly subscription

- **WHEN** the life-time unit is selected, a subscription costs 60 each month, and the earning basis today is 20 for each eligible hour
- **THEN** the subscription shows 3 hours each month

#### Scenario: Scheduled debt payment

- **WHEN** the life-time unit is selected, the next debt payment is 480 next month, and the earning basis today is 20 for each eligible hour
- **THEN** the payment shows 24 hours

### Requirement: Goals and debts in time

In the life-time unit a goal SHALL show its target, its savings, and its contribution in time. A debt SHALL show its balance, its interest, and its payments in time. A percent and an interest rate SHALL keep their form.

#### Scenario: Goal

- **WHEN** the life-time unit is selected, a goal has a target of 19,200 and savings of 5,760, and the earning basis is 20 for each eligible hour
- **THEN** the goal shows 12 days of 40 days

#### Scenario: Debt interest

- **WHEN** the life-time unit is selected, a loan has 1,440 of interest still to pay, and the earning basis is 20 for each eligible hour
- **THEN** the debt shows the interest as 3 days

### Requirement: Charts in the life-time unit

A chart of amounts in the life-time unit SHALL plot time and SHALL label its value axis in one unit, selected once from the largest absolute plotted value with the rule of "Unit of a life-time value". The readout of a selected point SHALL use the rule of "Unit of a life-time value" for its own value. Hide amounts SHALL hide the axis labels and the readout in each unit.

#### Scenario: Axis of a daily chart

- **WHEN** the life-time unit is selected and the largest day of a daily spending chart is 30 hours
- **THEN** each value label of the axis shows hours

#### Scenario: Readout of a point

- **WHEN** the life-time unit is selected, the axis shows days, and the person selects a day with 6 hours
- **THEN** the readout shows 6 hours
