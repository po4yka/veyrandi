# life-time-display Specification

## Purpose
Show a cost as the work time that the person gave for it, so that the person reads spending as time of their life. One display unit switch changes each amount in the reporting currency between money and life time, from one default earning basis

## Requirements

### Requirement: Life-time wording

The app SHALL name the work time of a cost as life time that the person spent, for example "6 hours of your life". The app SHALL NOT state or imply that a purchase shortens life, that it changes the time of death, or that saving extends life.

#### Scenario: Wording of a cost

- **WHEN** the app shows the work time of a cost in English or in Russian
- **THEN** the text names it as hours or days of the person's life
- **AND** the text contains no statement that the purchase reduces the length of life

### Requirement: Default earning basis

The app SHALL let the person select one default earning basis for a space: one job, or one entered rate for each eligible hour. Each life-time value outside a saved work-time comparison SHALL use this basis. A selected job SHALL have priority over an entered rate, and an archived or deleted job SHALL give way to the entered rate. When no default earning basis is selected, the earning basis SHALL be unavailable for these values.

#### Scenario: Select a rate

- **WHEN** a person enters a default rate of 20 for each eligible hour
- **THEN** a cost of 120 shows 6 hours of life in the life-time unit

#### Scenario: No default basis

- **WHEN** a person has selected no default earning basis
- **THEN** each cost row shows the amount with no life time

#### Scenario: Saved comparison keeps its inputs

- **WHEN** a person changes the default earning basis
- **THEN** a saved work-time comparison shows the same result as before the change

### Requirement: Dated job rate

For a selected job the app SHALL use its net pay terms effective on the record date, balance as-of date, or calculation date for a planned cost or converter. Fixed and piece pay SHALL use the reference hours of those terms. Missing terms, missing required reference hours, or a nonpositive net rate SHALL make the equivalent unavailable. An entered rate SHALL use the selected rate directly.

#### Scenario: Pay changes after a purchase

- **WHEN** a job pays EUR 10 net per hour in January and EUR 20 from February and purchases of EUR 120 occur in each month
- **THEN** the January purchase represents 12 hours and the February purchase represents 6 hours
- **AND** reopening January after the raise still gives 12 hours

#### Scenario: Job with no applicable rate

- **WHEN** the selected job has fixed pay with no reference hours on the date of a purchase
- **THEN** the app shows the monetary value and identifies the missing hours in the detail

### Requirement: Period totals across rate changes

The app SHALL sum exact signed time equivalents for the records included by the monetary report and round only the total for display. A linked refund SHALL reverse the covered part at the original purchase's pay and exchange basis, in the period where the monetary report includes the refund. A missing equivalent for any included record SHALL make the complete time total unavailable.

#### Scenario: Two rates in one report

- **WHEN** a report includes the January and February purchases above
- **THEN** the period total is 18 hours

#### Scenario: Full refund after a raise

- **WHEN** the January purchase of EUR 120 is fully refunded in February
- **THEN** the refund subtracts 12 hours from the February total and the two records together contribute zero hours

### Requirement: Currency of the earning basis

The hourly rate SHALL be positive and carry its currency. Before division the app SHALL align currencies with the space's accepted FX policy at the record date (original purchase date for the covered part of a linked refund), balance as-of date, or calculation date for a planned cost or converter. Matching currencies need no quote. The app SHALL retain the source and date of each quote and round only for display.

#### Scenario: Pay and purchase in different currencies

- **WHEN** a purchase is EUR 100, the basis is USD 20 per hour, and the accepted quote on the purchase date is EUR 0.80 for USD 1
- **THEN** the rate in EUR is 16 per hour and the purchase represents 6.25 hours
- **AND** a new quote for a later date does not change the purchase equivalent

#### Scenario: Missing or future quote

- **WHEN** the only quote for that purchase is dated after the purchase
- **THEN** the purchase shows EUR 100 and the detail identifies the missing quote
- **AND** a category or period that includes this purchase shows no complete time total

### Requirement: Life time in cost views

When the earning basis is available and the display unit is life time, the app SHALL show the life time in place of the amount in each cost row and in each period summary. The cost detail SHALL show the amount and the life time in both units. One day of life SHALL be 24 hours of work time. These values SHALL need no life-time profile.

#### Scenario: Period total

- **WHEN** the display unit is life time, the costs of a month are 4,800, and the earning basis is 20 for each eligible hour
- **THEN** the period summary shows 10 days of life

#### Scenario: Cost row in the money unit

- **WHEN** the display unit is money
- **THEN** the cost row shows the amount and no life time

#### Scenario: Cost row without an earning basis

- **WHEN** the earning basis is unavailable
- **THEN** the cost row shows the amount with no life time

### Requirement: Unit of a life-time value

A life-time value below 1 hour SHALL show whole minutes, a value below 48 hours SHALL show hours, and a value from 48 hours SHALL show days. Hours and days SHALL show at most one fraction digit. The value SHALL be rounded first, and the rounded value SHALL select the unit.

#### Scenario: Hours below two days

- **WHEN** a cost represents 30 hours
- **THEN** the value shows 30 hours

#### Scenario: Days from two days

- **WHEN** a cost represents 60 hours
- **THEN** the value shows 2.5 days

#### Scenario: Rounded value at a limit

- **WHEN** a cost represents 47.96 hours
- **THEN** the value shows 2 days

#### Scenario: Minutes below one hour

- **WHEN** a cost of 15 has an earning basis of 20 for each eligible hour
- **THEN** the value shows 45 minutes

### Requirement: Display unit scope

The selected unit SHALL apply to costs, income, and balances on these surfaces: each transaction row and transaction detail, the Overview Difference card and period summaries, account balances, the purchase check, and the converter. Each other screen, and the Mac app, SHALL show money until a later change gives it the life-time unit.

#### Scenario: Screen outside the scope

- **WHEN** the life-time unit is selected and a person opens a budget
- **THEN** the budget shows its amounts in money

### Requirement: Display unit switch

The Overview lead SHALL have one switch between the money unit and the life-time unit. The selected unit SHALL apply on each surface of "Display unit scope". It SHALL stay selected across launches on the device. While the life-time unit is selected, each root screen SHALL show the switch, so that one action returns to the money unit. An amount entry field SHALL always use money.

#### Scenario: Select the life-time unit

- **WHEN** a person selects the life-time unit on Overview and opens Transactions
- **THEN** each cost row shows its life time
- **AND** the switch is on the Transactions screen

#### Scenario: Return in one action

- **WHEN** the life-time unit is selected and a person uses the switch on any root screen
- **THEN** each amount shows money again

#### Scenario: Switch without a default earning basis

- **WHEN** a person uses the switch and no default earning basis is selected
- **THEN** the app opens the selection of the default earning basis
- **AND** the unit stays money until a basis is selected

### Requirement: Life time for income and balances

In the life-time unit an income amount SHALL show its work-time equivalent at the selected earning rate, and a balance SHALL be named as time that the person has stored. Each value SHALL be the amount divided by the default earning basis, with one day as 24 hours. A negative balance SHALL keep its sign.

#### Scenario: Balance

- **WHEN** the display unit is life time, a balance is 9,600, and the earning basis is 20 for each eligible hour
- **THEN** the balance shows 20 days

#### Scenario: Income

- **WHEN** the display unit is life time, an income is 2,400, and the earning basis is 20 for each eligible hour
- **THEN** the income shows the equivalent of 5 days at the selected rate

#### Scenario: Interest and mixed income

- **WHEN** a person receives 240 in interest and 240 in pay, in the earning currency at 20 per hour
- **THEN** the interest shows the equivalent of 12 hours and the income total shows the equivalent of 24 hours
- **AND** the visible and spoken labels identify both as equivalents

#### Scenario: Negative balance

- **WHEN** the display unit is life time, a balance is -480, and the earning basis is 20 for each eligible hour
- **THEN** the balance shows -24 hours

### Requirement: Money widgets keep the money unit

A widget that shows amounts SHALL show money in each display unit. Only the day-count widget SHALL show life-time values, under its own opt-in.

#### Scenario: Life-time unit with a cash flow widget

- **WHEN** the life-time unit is selected in the app
- **THEN** the cash flow widget shows its amounts in money

### Requirement: Unit switch transition

A change of the display unit SHALL start one effect of light at the switch that covers the whole screen, and each amount SHALL change its unit as the effect passes it. While the life-time unit is selected, the light behind each root screen SHALL have its own mood, and each value SHALL carry its unit, so that the state is clear with no color.

#### Scenario: State with no color

- **WHEN** the life-time unit is selected and the light is at its lowest strength for Increase Contrast
- **THEN** each cost value shows a time unit and the switch shows the life-time state

### Requirement: Unit switch fallbacks

With Reduce Motion the values and the light SHALL change with a cross-fade and no moving effect. With Hide amounts the values SHALL stay hidden and the light SHALL stay neutral.

#### Scenario: Reduce Motion

- **WHEN** Reduce Motion is on and a person changes the display unit
- **THEN** the values and the light change with a cross-fade
- **AND** no effect moves across the screen

#### Scenario: Hide amounts in the life-time unit

- **WHEN** the life-time unit is selected and a person turns on Hide amounts
- **THEN** each cost value is hidden and the light has the neutral mood

### Requirement: Hide amounts in life-time views

Hide amounts SHALL take priority over every financial display rule in this change. Before rendering a screen, preview or accessibility element, the app SHALL suppress work hours and days, period totals, money and time rates, and conversion results. The active amount field SHALL use the existing entry privacy rule. The underlying calculation SHALL retain its inputs.

#### Scenario: Hidden purchase with a known hourly rate

- **WHEN** a cost is 120, the earning basis is 20 per hour, and the person turns on Hide amounts
- **THEN** no cost row, detail, period summary, or planned-cost check displays or speaks the six hours or any equivalent in days

#### Scenario: Reveal the period total

- **WHEN** the display unit is life time and the person shows amounts again for a period with costs of 4,800 and an earning basis of 20 per hour
- **THEN** the summary displays and speaks 10 days for that period

### Requirement: Life time before a planned cost

When a person checks a planned cost and the earning basis is available, the app SHALL show the life time that the cost represents, in each display unit. The check SHALL show no question and no recommendation about the cost.

#### Scenario: Check a planned cost

- **WHEN** a person checks a planned cost of 1,440 with an earning basis of 20 for each eligible hour
- **THEN** the app shows 3 days of life with no question
- **AND** the person can continue or cancel with no further step

### Requirement: Reflection question

The app SHALL show one question that asks whether the time was worth it after the period total on Overview and in the detail of a cost of more than one day of life. The question SHALL follow its visible time value. Hide amounts SHALL suppress the question, its layout space and its accessibility element in both display units. The only other surface permitted to show it is the life-time page provided by the life-time-reports capability.

#### Scenario: Review the Overview total

- **WHEN** a person views the visible period total in life time on Overview
- **THEN** the reflection question follows that total

#### Scenario: Cost of more than one day

- **WHEN** a cost is 600 and the earning basis is 20 for each eligible hour
- **THEN** the cost detail shows 30 hours of life and the question

#### Scenario: Cost of less than one day

- **WHEN** a cost is 120 and the earning basis is 20 for each eligible hour
- **THEN** the cost detail shows 6 hours of life and no question

#### Scenario: Hidden costs on either side of the threshold

- **WHEN** the same cost detail is opened with Hide amounts on, at 20 per hour, for costs of 120, 480 and 600
- **THEN** all three details have the same visible and accessible financial content, layout and actions in either display unit
- **AND** none shows or speaks the question, its time or a hint that the cost exceeds 24 hours

#### Scenario: Hide a visible reflection

- **WHEN** Hide amounts turns on while the question is on the screen
- **THEN** the value and the question disappear together from the screen and VoiceOver, on Overview and in the cost detail

### Requirement: Money and time rate

When the earning basis is available, the app SHALL show the rate between money and work time in both directions: the work time for one unit of the earning currency, and the amount for one hour of work time. The app SHALL convert an entered amount to work time and an entered work time to an amount with this rate. When the earning basis is unavailable, the rate SHALL be unavailable.

#### Scenario: Rate in both directions

- **WHEN** the earning basis is 20 for each eligible hour
- **THEN** the app shows 3 minutes for one currency unit
- **AND** the app shows 20 for one hour

#### Scenario: Convert time to an amount

- **WHEN** the earning basis is 20 for each eligible hour and a person enters 90 minutes
- **THEN** the app shows 30
