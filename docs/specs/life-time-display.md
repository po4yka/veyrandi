---
paths:
  - Sources/VeyrandiApplication/Life/NativeLifeTime.swift
  - Sources/VeyrandiApplication/Life/NativeLifeTimeRecord.swift
  - Sources/VeyrandiApplication/Life/NativeLifeTimeRefunds.swift
  - Sources/VeyrandiApplication/Life/NativeLifeTimeState.swift
  - Sources/VeyrandiCore/Domain/Analytics/LifeTimeModels.swift
  - App/NativeDisplayUnitPreference.swift
  - Sources/VeyrandiUI/Chrome/NativeUnitSwitch.swift
  - Sources/VeyrandiUI/Shell/LumenUnitPhase.swift
  - Sources/VeyrandiUI/Finance/NativeRecordLifeTimeSection.swift
  - Sources/VeyrandiUI/Preferences/NativeLifeTimeRatePage.swift
  - Sources/VeyrandiUI/Preferences/NativeTimeExchange.swift
  - Sources/VeyrandiUI/Preferences/NativeTimeExchangeFields.swift
  - Sources/VeyrandiUI/Preferences/NativeTimedCost.swift
  - Sources/VeyrandiUI/Preferences/WorkSpool.swift
  - Sources/VeyrandiUI/Preferences/WorkSpoolMark.swift
  - Sources/VeyrandiUI/Purchases/NativeEarningBasisPage.swift
---
# life-time-display Specification

## Purpose
Show a cost as the work time that the person gave for it, so that the person reads spending as time of their life. One display unit switch changes each amount in the reporting currency between money and life time, from one default earning basis

## Requirements

### Requirement: Life-time wording

The app SHALL name the work time of a cost as life time that the person spent, for example "6 hours of your life". The app SHALL NOT state or imply that a purchase shortens life, that it changes the time of death, or that saving extends life. A compact row MAY use a short unit, for example "6 h", and its spoken text SHALL use the full wording.

#### Scenario: Wording of a cost

- **WHEN** the app shows the work time of a cost in English or in Russian
- **THEN** the text names it as hours or days of the person's life
- **AND** the text contains no statement that the purchase reduces the length of life

### Requirement: Default earning basis

The app SHALL let the person select one default earning basis for a space: one job that is not archived, or one entered rate for each eligible hour. Each life-time value outside a saved work-time comparison SHALL use this basis. A selected job SHALL have priority over an entered rate, and an archived or deleted job SHALL give way to the entered rate. The entered rate SHALL be a valid amount above zero. Its currency SHALL be the currency of the earlier rate, or else the reporting currency. The app SHALL NOT save an empty, zero, negative or invalid rate when no job is selected. When no default earning basis is selected, the earning basis SHALL be unavailable for these values.

The page that sets the entered rate SHALL say why the app asks for it and that 8 hours of work are one work day. Each screen SHALL name this value Hourly rate.

#### Scenario: First visit to the rate page

- **WHEN** a person opens the hourly rate page with no rate
- **THEN** the page says that costs can show as work time and asks for the pay of one hour after tax

#### Scenario: Select a rate

- **WHEN** a person enters a default rate of 20 for each eligible hour
- **THEN** a cost of 120 shows 6 hours of life in the life-time unit

#### Scenario: No default basis

- **WHEN** a person has selected no default earning basis
- **THEN** each cost row shows the amount with no life time

#### Scenario: Saved comparison keeps its inputs

- **WHEN** a person changes the default earning basis
- **THEN** a saved work-time comparison shows the same result as before the change

#### Scenario: Invalid rate

- **WHEN** a person enters a zero, negative or invalid rate and selects no job
- **THEN** the save action is not available

#### Scenario: Job with no entered rate

- **WHEN** a person selects a job and enters no rate
- **THEN** the person can save the basis

### Requirement: Dated job rate

For a selected job the app SHALL use its net pay terms effective on the record date, balance as-of date, or calculation date for a planned cost or converter. Fixed and piece pay SHALL use the reference hours of those terms. Missing terms, missing required reference hours, or a nonpositive net rate SHALL make the equivalent unavailable. An entered rate SHALL use the selected rate directly. A linked refund SHALL use the terms effective on the date of the original purchase. A refund with no link to a purchase, and the part of a refund that no link covers, SHALL use the refund date and the refund amount.

#### Scenario: Pay changes after a purchase

- **WHEN** a job pays EUR 10 net per hour in January and EUR 20 from February and purchases of EUR 120 occur in each month
- **THEN** the January purchase represents 12 hours and the February purchase represents 6 hours
- **AND** reopening January after the raise still gives 12 hours

#### Scenario: Job with no applicable rate

- **WHEN** the selected job has fixed pay with no reference hours on the date of a purchase
- **THEN** the app shows the monetary value and identifies the missing hours in the detail

#### Scenario: Refund with no purchase link

- **WHEN** a refund of EUR 120 has no link to a purchase and the job pays EUR 20 net per hour on the refund date
- **THEN** the refund represents 6 hours

### Requirement: Period totals across rate changes

The app SHALL sum exact signed time equivalents for the records included by the monetary report and round only the total for display. A linked refund SHALL reverse the covered part at the original purchase's pay and exchange basis, in the period where the monetary report includes the refund. A partial refund SHALL reverse the same share of the purchase time as the share of the purchase that it covers, and each classification of the refund SHALL receive its share of that time. The time total of the income side and the time total of the expense side SHALL each be complete or unavailable: a missing equivalent for any included record of a side SHALL make the time total of that side unavailable. When one side is unavailable, the time difference SHALL be unavailable and the other side SHALL keep its time total. An unavailable expense total SHALL remove the category shares of the period.

#### Scenario: Two rates in one report

- **WHEN** a report includes the January and February purchases above
- **THEN** the period total is 18 hours

#### Scenario: Full refund after a raise

- **WHEN** the January purchase of EUR 120 is fully refunded in February
- **THEN** the refund subtracts 12 hours from the February total and the two records together contribute zero hours

#### Scenario: One side without a quote

- **WHEN** one expense of a month has no usable quote and the income of the month has a time total
- **THEN** the time difference of the month is unavailable
- **AND** the income keeps its time total

#### Scenario: Partial refund

- **WHEN** a purchase of EUR 120 represents 12 hours and a linked refund covers EUR 60 of it
- **THEN** the refund subtracts 6 hours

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

When the earning basis is available and the display unit is life time, the app SHALL show the life time in place of the amount in each cost row and in each period summary. The cost detail SHALL show the amount and the life time in both units. One day of life SHALL be a work day of 8 hours of work time, and the text SHALL name it a work day (owner decision 9 of 2026-12-16). These values SHALL need no life-time profile. A cost with parts in several currencies SHALL show one life-time total: the sum of the exact hours of its parts. When a part has no equivalent, the cost detail SHALL show the reason and no total. A list of transactions SHALL show the time of the income, of the spending and of their difference for its records, and each day header SHALL show the time of its day. A cost row with no equivalent SHALL keep the amount in money.

#### Scenario: Period total

- **WHEN** the display unit is life time, the costs of a month are 4,800, and the earning basis is 20 for each eligible hour
- **THEN** the period summary shows 30 work days of life

#### Scenario: Income of a month in work days

- **WHEN** the display unit is life time, the income of a month is 3,410, and the earning basis is 20 for each eligible hour
- **THEN** the period summary shows the equivalent of 21.3 work days, which is 170.5 hours of work

#### Scenario: Cost row in the money unit

- **WHEN** the display unit is money
- **THEN** the cost row shows the amount and no life time

#### Scenario: Cost row without an earning basis

- **WHEN** the earning basis is unavailable
- **THEN** the cost row shows the amount with no life time

#### Scenario: Cost with two currencies

- **WHEN** a cost has one part of EUR 60 and one part of USD 60, and each part represents 3 hours
- **THEN** the cost detail shows 6 hours of life

#### Scenario: Cost part with no quote

- **WHEN** one part of a cost has no usable quote on the record date
- **THEN** the cost detail identifies the missing quote and shows no time total

### Requirement: Unit of a life-time value

A life-time value below 1 hour SHALL show whole minutes, a value below 48 hours SHALL show hours, and a value from 48 hours SHALL show work days of 8 hours. Hours and days SHALL show at most one fraction digit. The value SHALL be rounded first, to the nearest value with a tie to the even digit, and the rounded value SHALL select the unit. A value that rounds to 60 minutes SHALL show 1 hour. A value of zero SHALL show 0 hours.

#### Scenario: Hours below two days

- **WHEN** a cost represents 30 hours
- **THEN** the value shows 30 hours

#### Scenario: Days from two days

- **WHEN** a cost represents 60 hours
- **THEN** the value shows 7.5 work days

#### Scenario: Rounded value at a limit

- **WHEN** a cost represents 47.96 hours
- **THEN** the value shows 6 work days

#### Scenario: Minutes below one hour

- **WHEN** a cost of 15 has an earning basis of 20 for each eligible hour
- **THEN** the value shows 45 minutes

#### Scenario: Minutes that round to an hour

- **WHEN** a cost represents 59.6 minutes
- **THEN** the value shows 1 hour

#### Scenario: Zero

- **WHEN** a cost represents no time
- **THEN** the value shows 0 hours

### Requirement: Display unit scope

The selected unit SHALL apply to each amount of the person's money on each screen of the iPhone and iPad app, except the values of "Values that keep money". Investments, the capital lead, net worth, noncash capital, and AI answers SHALL show money. The purchase check and the converter SHALL show the time of the entered amount in each display unit. The Work days page, the Promised time page, and the work time of an owned item SHALL show time in each display unit, with the unit and the wording of [life-time-threads](life-time-threads.md). They name earned time as a plain length of work of 8 hours a day, for example "Earned: 21 work days", because the earned time and the spent time are parts of one mark. The Mac app SHALL show money.

#### Scenario: Budget in the life-time unit

- **WHEN** the life-time unit is selected, a budget has a limit of 1,200 and spending of 480, and the earning basis is 20 for each eligible hour on each date
- **THEN** the budget shows 7.5 work days for the limit, 24 hours for the spending, and 36 hours left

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

### Requirement: Display unit switch

The Overview root SHALL have one switch between the money unit and the life-time unit. The switch SHALL have one button for each unit, and assistive technology SHALL read each button with its name and its selected state. The selected unit SHALL apply on each surface of "Display unit scope". It SHALL stay selected across launches on the device. In the money unit only Overview SHALL show the switch. While the life-time unit is selected, each root screen SHALL show the switch, also during a search, so that one action returns to the money unit. An amount entry field SHALL always use money. The life-time unit SHALL have effect only while a default earning basis is available. On a root that shows a period row, the switch SHALL be at the trailing edge of that row, so that the switch takes no row of its own. On a root with no visible period row, and on each root at an accessibility text size, the switch SHALL be in a row of its own below the large title. In each place the switch SHALL be reachable by assistive technology, and each unit SHALL keep a touch target of at least 44 by 44 points.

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

#### Scenario: Save a basis from the switch

- **WHEN** a person uses the life-time button with no default earning basis and saves a basis in the selection that opens
- **THEN** the life-time unit becomes selected

#### Scenario: Switch during a search

- **WHEN** the life-time unit is selected and a person searches Transactions
- **THEN** the switch stays on the screen

#### Scenario: Money unit on another root

- **WHEN** the money unit is selected and a person opens Transactions
- **THEN** the Transactions screen shows no switch

#### Scenario: Switch in the period row

- **WHEN** Overview is shown on an iPhone at the default text size at the top of its content
- **THEN** the period row is the first row below the large title
- **AND** the switch is at the trailing edge of the period row

#### Scenario: Switch at an accessibility text size

- **WHEN** Overview is shown at an accessibility text size
- **THEN** the switch is in a row of its own between the large title and the period row

#### Scenario: Switch on a root with no period row

- **WHEN** the life-time unit is selected and Capital is shown
- **THEN** the switch is in a row of its own below the large title

### Requirement: Life time for income and balances

In the life-time unit an income amount SHALL show its work-time equivalent at the selected earning rate, and a balance SHALL be named as time that the person has stored. Each value SHALL be the amount divided by the default earning basis, with one work day as 8 hours. A negative balance SHALL keep its sign.

#### Scenario: Balance

- **WHEN** the display unit is life time, a balance is 9,600, and the earning basis is 20 for each eligible hour
- **THEN** the balance shows 60 work days

#### Scenario: Income

- **WHEN** the display unit is life time, an income is 2,400, and the earning basis is 20 for each eligible hour
- **THEN** the income shows the equivalent of 15 work days at the selected rate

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

With Reduce Motion, in Low Power Mode, and when the device cannot draw the effect, the values and the light SHALL change with a cross-fade and no moving effect. With Hide amounts the values SHALL stay hidden and the light SHALL stay neutral. A hidden figure SHALL keep the currency mask in each display unit, so that a hidden screen does not show which unit is selected.

#### Scenario: Reduce Motion

- **WHEN** Reduce Motion is on and a person changes the display unit
- **THEN** the values and the light change with a cross-fade
- **AND** no effect moves across the screen

#### Scenario: Hide amounts in the life-time unit

- **WHEN** the life-time unit is selected and a person turns on Hide amounts
- **THEN** each cost value is hidden and the light has the neutral mood

#### Scenario: Low Power Mode

- **WHEN** Low Power Mode is on and a person changes the display unit
- **THEN** the values and the light change with a cross-fade

#### Scenario: Hidden figure in the life-time unit

- **WHEN** the life-time unit is selected and Hide amounts is on
- **THEN** each hidden figure shows the same mask as in the money unit

### Requirement: Hide amounts in life-time views

Hide amounts SHALL take priority over every financial display rule in this change. Before rendering a screen, preview or accessibility element, the app SHALL suppress work hours and days, period totals, money and time rates, and conversion results. The active amount field SHALL use the existing entry privacy rule. The underlying calculation SHALL retain its inputs.

#### Scenario: Hidden purchase with a known hourly rate

- **WHEN** a cost is 120, the earning basis is 20 per hour, and the person turns on Hide amounts
- **THEN** no cost row, detail, period summary, or planned-cost check displays or speaks the six hours or any equivalent in days

#### Scenario: Reveal the period total

- **WHEN** the display unit is life time and the person shows amounts again for a period with costs of 4,800 and an earning basis of 20 per hour
- **THEN** the summary displays and speaks 30 work days for that period

### Requirement: Life time before a planned cost

When a person checks a planned cost and the earning basis is available, the app SHALL show the life time that the cost represents, in each display unit. The check SHALL show no question and no recommendation about the cost.

#### Scenario: Check a planned cost

- **WHEN** a person checks a planned cost of 1,440 with an earning basis of 20 for each eligible hour
- **THEN** the app shows 9 work days of life with no question
- **AND** the person can continue or cancel with no further step

### Requirement: Reflection question

The app SHALL show one question that asks whether the time was worth it. On Overview the question SHALL follow the sentences of the period summary in the life-time unit, when the time spent in the period is above zero. In the detail of a cost of more than one work day of 8 hours the question SHALL be the footer of the time section, in each display unit. The question SHALL follow its visible time value. Hide amounts SHALL suppress the question, its layout space and its accessibility element in both display units. The only other surface permitted to show it is the life-time page provided by the life-time-reports capability.

#### Scenario: Review the Overview total

- **WHEN** a person views the visible period total in life time on Overview
- **THEN** the reflection question follows that total

#### Scenario: Cost of more than one work day

- **WHEN** a cost is 200 and the earning basis is 20 for each eligible hour
- **THEN** the cost detail shows 10 hours of life and the question

#### Scenario: Cost of one work day or less

- **WHEN** a cost is 160 and the earning basis is 20 for each eligible hour
- **THEN** the cost detail shows 8 hours of life and no question

#### Scenario: Hidden costs on either side of the threshold

- **WHEN** the same cost detail is opened with Hide amounts on, at 20 per hour, for costs of 120, 480 and 600
- **THEN** all three details have the same visible and accessible financial content, layout and actions in either display unit
- **AND** none shows or speaks the question, its time or a hint that the cost exceeds 8 hours

#### Scenario: Hide a visible reflection

- **WHEN** Hide amounts turns on while the question is on the screen
- **THEN** the value and the question disappear together from the screen and VoiceOver, on Overview and in the cost detail

#### Scenario: Period with no time spent

- **WHEN** the display unit is life time and the period has no expense time
- **THEN** the Overview summary shows no question

### Requirement: Money and time rate

When the earning basis is available, the app SHALL show the rate between money and work time in both directions: the work time for one unit of the earning currency, and the amount for one hour of work time. The app SHALL convert an entered amount to work time and an entered work time to an amount with this rate. When the earning basis is unavailable, the rate SHALL be unavailable. The rate SHALL use the earning basis of the current day and its earning currency. The work time for one unit of the earning currency SHALL show in minutes with at most six fraction digits. An entered work time MAY have a fraction of a minute, and the amount SHALL be rounded to the minor unit of the currency.

The Money and time page SHALL show one exchange at a time: an amount, its work time, and a mark that draws the time. The exchange SHALL be the entered amount or the entered minutes, or else the selected cost, or else the latest cost, or else one hour of work and its pay. The page SHALL list at most five of the latest costs that have a work time, each with its date, its amount, and its time. It SHALL look for them in the 60 latest records, and it SHALL list only a cost with all its parts in one currency. A cost SHALL use the time of its own detail page, so that its rate is the rate of its date. A tap on a cost SHALL clear the entered values, select that cost, and bring the mark into view. The two entry fields SHALL convert at the rate of today: an entry in one field clears the other field, which then shows the converted value as its hint. With no entry each field SHALL show 0 as its hint. The page SHALL NOT show an example amount as a value of the person.

The mark SHALL be a spool: one thread that winds inward from the top, clockwise. One turn SHALL be one hour of work, and the first turn SHALL have the tint. A spool with 8 turns is one work day, and a pale track SHALL show these 8 turns in each state. Each earlier work day SHALL be one short line around the spool. When there are more than 40 earlier work days, one line SHALL be the smallest number of whole work weeks of 5 work days that keeps 40 lines or fewer, and the page SHALL state the work days and the pay of one line. The page SHALL show the pay of one turn and the pay of one line in adjacent rows below the entry fields. The mark SHALL use the widths and the colors of `LumenThreadPaint`. The mark SHALL be hidden from VoiceOver, because the text of the page states its values.

When the exchange or the rate changes, the thread SHALL wind from its old length to its new length one time. A change of the rate on the hourly rate page SHALL play after the return to this page. The first view of the page SHALL show the final mark at once. With Reduce Motion the old mark SHALL fade to the new mark, with no winding.

When no earning basis is available, the page SHALL show the spool with a dashed track and no thread, say what the rate gives, and offer the hourly rate page. After a save the app SHALL return to the Money and time page. When amounts are hidden, the page SHALL show the spool with no thread, no amount, no time, no list of costs, and no entry field. The hourly rate page SHALL stay available in each state.

#### Scenario: Rate in both directions

- **WHEN** the earning basis is 20 for each eligible hour
- **THEN** the app shows 3 minutes for one currency unit
- **AND** the app shows 20 for one hour

#### Scenario: Convert time to an amount

- **WHEN** the earning basis is 20 for each eligible hour and a person enters 90 minutes
- **THEN** the app shows 30

#### Scenario: Fraction of a minute

- **WHEN** the earning basis is 20 for each eligible hour and a person enters 1.5 minutes
- **THEN** the app shows 0.50

#### Scenario: Page with no hourly rate

- **WHEN** a person opens the Money and time page with no earning basis
- **THEN** the page shows the spool with a dashed track and no amount and no time
- **AND** the page offers the hourly rate page

#### Scenario: Set the rate from the page

- **WHEN** a person saves an hourly rate that they opened from the Money and time page
- **THEN** the app returns to the Money and time page and the thread winds to the time of the latest cost

#### Scenario: Select a cost

- **WHEN** a person entered an amount and taps one of the latest costs
- **THEN** the entry fields are empty and the exchange shows the amount and the time of that cost

#### Scenario: Cost of several work days

- **WHEN** the earning basis is 20 for each eligible hour and a person enters 1,250
- **THEN** the mark has 7 short lines and 6.5 turns

#### Scenario: Hide the page

- **WHEN** amounts are hidden and a person opens the Money and time page
- **THEN** the page says that amounts are hidden and shows no rate, no cost, and no entry field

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
