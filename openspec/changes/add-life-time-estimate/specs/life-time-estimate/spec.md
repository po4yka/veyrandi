## ADDED Requirements

### Requirement: Opt-in life-time profile

The app SHALL keep the life-time estimate off until the person creates a life-time profile. The profile SHALL require only the country of residence, the birth year, and a life-table choice. The app SHALL offer only the choices that the table of that country provides, from female, male, and combined. The person SHALL be able to change or delete the profile at any time.

#### Scenario: No profile

- **WHEN** a person has no life-time profile, amounts are visible, and a cost of 120 has an earning basis of 20 per eligible hour
- **THEN** the cost shows 6 hours of life
- **AND** the remaining-life estimate, counter, and percentage are absent
- **AND** existing earning-time and saving-time calculations retain their numeric results

#### Scenario: Create a minimal profile

- **WHEN** a person enters a country of residence, a birth year, and the combined life table, and states no optional input
- **THEN** the app saves the profile
- **AND** the estimate uses the baseline life table with no risk adjustment

#### Scenario: Country without a combined table

- **WHEN** the table of the selected country has a female table and a male table and no combined table
- **THEN** the profile offers only the female and the male choice

#### Scenario: Invalid birth year

- **WHEN** a person enters a birth year that is in the future or that gives an age outside the ages of the selected table
- **THEN** the app does not save the profile
- **AND** the app shows which input is not valid

#### Scenario: Delete the profile

- **WHEN** a person deletes the life-time profile
- **THEN** the app removes the profile and its in-app estimate
- **AND** no in-app screen shows a life-time estimate or a life-time share and both system outputs are revoked

### Requirement: Optional profile inputs

The smoking status, the weekly alcohol band, the body-mass band, and the physical activity band SHALL be optional, and each SHALL have a "not stated" value. The app SHALL NOT request location, Health, or contacts permission for the profile.

#### Scenario: Leave an optional input empty

- **WHEN** a person saves a profile and does not select a smoking status
- **THEN** the smoking status is "not stated"
- **AND** the app shows no permission request

### Requirement: First-launch offer

At first launch the app SHALL offer the minimal profile once: the country of residence, the birth year, and the life-table choice. The offer SHALL have a skip action and SHALL NOT ask for an optional input. The full profile SHALL stay available in the personal facts area.

#### Scenario: Skip the offer

- **WHEN** a person selects the skip action in the first-launch offer
- **THEN** the app saves no profile and continues to its first screen
- **AND** the app does not show the offer again

#### Scenario: Accept the offer

- **WHEN** a person completes the first-launch offer with valid inputs
- **THEN** the app saves the minimal profile with each optional input "not stated"

### Requirement: Device-only profile and restricted display values

The app SHALL store profile inputs only on the device of entry. It SHALL exclude inputs and estimates from book sync, shared books, exports, AI requests, logs and diagnostics. For an enabled widget or reminder, it MAY give the system the counter, the period work-time total and their display dates. Its payload SHALL contain no profile inputs or ledger records.

#### Scenario: Sync with a profile

- **WHEN** a device with a life-time profile completes a personal book sync
- **THEN** the synced data contains no profile input and no estimate
- **AND** the app on a second device cannot calculate the estimate from the synced book

#### Scenario: AI request from a cost card

- **WHEN** a person opens Ask AI from a card that shows a life-time share
- **THEN** the request scope contains no profile input, no estimate, and no life-time share

### Requirement: Baseline from an approved life table

The app SHALL calculate the baseline from a bundled life table for the country of residence and the selected life-table choice. Each bundled table SHALL record its source, its reference year, and the reuse terms that permit distribution in a commercial app. The app SHALL NOT use a table of another country, a regional average, or a network request as a substitute. When no approved table covers the profile, the estimate SHALL be unavailable and the app SHALL state the reason.

#### Scenario: Supported country

- **WHEN** the profile names a country with an approved bundled table
- **THEN** the estimate uses that table
- **AND** the estimate detail shows the source name and the reference year of the table

#### Scenario: Table that is a model estimate

- **WHEN** the source marks the mortality data of the profile country as estimated from incomplete death registration or from surveys
- **THEN** the estimate detail states that the table is a model estimate

#### Scenario: Unsupported country

- **WHEN** the profile names a country with no approved bundled table
- **THEN** the estimate is unavailable with the reason that no approved data covers the country
- **AND** each cost shows its earning-time equivalent with no life-time share

#### Scenario: No network

- **WHEN** the device has no network connection
- **THEN** the estimate for a supported country is the same as with a connection

### Requirement: Single-age table coverage

The table SHALL give single-age probabilities up to the open class. For a valid open class, the baseline probability at every later age SHALL be `1 - exp(-M)`, with finite positive source death rate `M`. Profiles may start at ages 0 through 110. Survival SHALL continue beyond the maximum entry age until it crosses all three percentile thresholds. The detail SHALL give the start age of the extension.

#### Scenario: Open top age class

- **WHEN** the source table gives single ages to 99 and an open class from age 100 with a death rate of 0.30
- **THEN** the bundled table gives a death probability of 0.2592 for age 100 and for each later age
- **AND** the estimate detail states that ages from 100 use an extension of the source table

#### Scenario: Profile near the maximum entry age

- **WHEN** a profile starts at age 109 inside an open class with rate 0.30 and multiplier 1
- **THEN** the remaining-time median is 3 years and the 10th to 90th percentile range is 1 to 8 years

#### Scenario: Open class without a usable death rate

- **WHEN** the source open-class rate is absent, nonfinite, zero, or negative
- **THEN** the app bundles no table from that source and uses the unsupported-country result if no approved table remains

#### Scenario: Source without single ages

- **WHEN** a source gives only five-year age groups and no recorded method converts them to single ages
- **THEN** the app bundles no table from that source

### Requirement: Verified risk coefficients

A model SHALL have a primary citation, study population, reference group, and evidence that its bounded adjustments reproduce observed absolute risk for its table population and covered factor combinations. A reference-group hazard ratio alone SHALL NOT enable a factor.

#### Scenario: Coefficient without a verified source

- **WHEN** a factor has no coefficient that was read in its primary publication
- **THEN** the profile does not offer that factor

#### Scenario: Relative risk without calibration

- **WHEN** the only evidence for a factor is a published hazard ratio of 2 against a reference group
- **THEN** the profile does not offer the factor, and the estimate uses the population median and range

#### Scenario: Unvalidated combination

- **WHEN** the person states two factors and the table has only single-factor calibrations for that age
- **THEN** the engine uses the population probability and the detail identifies that age as unadjusted

#### Scenario: Coefficient record without a citation

- **WHEN** a coefficient record has no citation
- **THEN** the app does not load that record

### Requirement: Coefficient applicability

A model SHALL match the country, life-table choice, table version, age, and combination of stated levels. The profile SHALL offer only levels with verified calibration for its population. At ages without a matching model the app SHALL use the population probability and state this in the detail.

#### Scenario: Factor with no coefficient for the country

- **WHEN** the profile country is China and each smoking coefficient lists only other countries
- **THEN** the profile does not offer the smoking factor
- **AND** the estimate uses the baseline table for that factor

#### Scenario: Age outside the coefficient range

- **WHEN** a stated factor has a coefficient for ages 25 to 79 and the calculation reaches age 80
- **THEN** the multiplier of that factor is 1 from age 80

### Requirement: Risk adjustment calculation

For each age use the adjusted probability `1 - (1 - q)^m`, where `q` is the population probability. The multiplier SHALL be the matched model’s ratio of group to population cumulative hazard, limited to 0.5 to 5. With no stated factor or no matching model the multiplier SHALL be 1.

#### Scenario: No stated factor

- **WHEN** each optional factor is "not stated"
- **THEN** `m` is 1
- **AND** the adjusted table is equal to the baseline table

#### Scenario: One stated factor

- **WHEN** the baseline death probability at an age is 0.010 and the calibrated group-to-population multiplier for the only stated factor is 2
- **THEN** the adjusted death probability at that age is 0.0199

#### Scenario: Multiplier above the limit

- **WHEN** the matching model gives a multiplier of 6 and its calibration covers the upper limit
- **THEN** the calculation uses 5
- **AND** the estimate detail states that the limit was applied

#### Scenario: Multiplier below the limit

- **WHEN** the matching model gives a multiplier of 0.4 and its calibration covers the lower limit
- **THEN** the calculation uses 0.5

### Requirement: Estimate shown as a group range

The app SHALL show a median and the 10th and 90th percentiles in whole years. The label SHALL name the population and identify any adjustments used. The detail SHALL list each input, the sources and years, the method, and a statement that this group estimate is not medical advice or a personal forecast. The app SHALL NOT show a date or single year of death.

#### Scenario: Show the estimate

- **WHEN** the adjusted table gives the survival of the group from the current age as 0.9 after 30 years, 0.5 after 40 years, and 0.1 after 50 years
- **THEN** the app shows a median of 40 years and a range of 30 to 50 years
- **AND** the text states that the result is a group average and not a personal forecast

#### Scenario: Open the estimate detail

- **WHEN** a person opens the detail of the estimate
- **THEN** the detail lists the profile inputs, the table source and year, each applied coefficient with its citation, and the method
- **AND** the detail contains no date of death

### Requirement: Life-time share of a cost

When the earning-time equivalent of a cost is available and the estimate is available, the app SHALL show the work time of the cost as a share of the estimated remaining life time. The share SHALL be the work hours divided by the remaining years multiplied by 8,766 hours. The app SHALL show the share as a range that uses the 90th and the 10th percentile of the remaining years, together with the work time itself.

#### Scenario: Share of a large cost

- **WHEN** a cost of 87,660 has an earning basis of 20 for each eligible hour and the estimate has a range of 30 to 50 years
- **THEN** the work time is 4,383 hours
- **AND** the life-time share is shown as 1.0% to 1.7%

#### Scenario: Linked refund

- **WHEN** a linked refund changes the net cost
- **THEN** the work time and the life-time share use the net cost

### Requirement: Small life-time share

When the upper bound of the life-time share of a cost is below 0.01%, the app SHALL show the life time of the cost and SHALL NOT show a percent.

#### Scenario: Small cost

- **WHEN** a cost of 120 has an earning basis of 20 for each eligible hour and the estimate has a range of 30 to 50 years
- **THEN** the app shows 6 hours of life
- **AND** the app shows no life-time percent for this cost

### Requirement: Unavailable life-time share

When the earning-time equivalent or the estimate is unavailable, the life-time share SHALL be unavailable and the cost record SHALL NOT change.

#### Scenario: Earning basis unavailable

- **WHEN** the pay input is zero, negative, missing, or incompatible
- **THEN** the earning-time equivalent and the life-time share are unavailable
- **AND** the cost record does not change

#### Scenario: Estimate unavailable

- **WHEN** the earning-time equivalent is available and the estimate is unavailable
- **THEN** the cost shows its earning-time equivalent with no life-time share

### Requirement: Life-time wording

The app SHALL name the work time of a cost as life time that the person spent, for example "6 hours of your life". The app SHALL NOT state or imply that a purchase shortens life, that it changes the time of death, or that saving extends life.

#### Scenario: Wording of a cost

- **WHEN** the app shows the work time of a cost in English or in Russian
- **THEN** the text names it as hours or days of the person's life
- **AND** the text contains no statement that the purchase reduces the length of life

### Requirement: Remaining-time counter

The day count SHALL start from the median at the first available estimate, and restart only when an estimate input or applicable data version changes. It SHALL subtract one per elapsed calendar day down to zero, including across birthdays and restarts. The app SHALL show "≈" before the count, spoken as "about", and the range with its calculation date. The current group estimate and cost share SHALL use the current age. The app SHALL NOT show a timer in hours, minutes, or seconds.

#### Scenario: Count of days

- **WHEN** a person born in 1990 first saves the profile on 1 July 2026 and the group estimate at that age is 40 years with a range of 30 to 50 years
- **THEN** the counter shows ≈ 14,610 days
- **AND** the range of 30 to 50 years is next to it with the calculation date of 1 July 2026

#### Scenario: Next day

- **WHEN** the date changes to 2 July 2026 and no input changes
- **THEN** the counter shows ≈ 14,609 days

#### Scenario: Birthday after a restart

- **WHEN** the person opens the app on 1 July 2027 with the same profile and data, one year after the initial count of 14,610 days
- **THEN** the counter shows ≈ 14,245 days even if the median at the new age is still 40 years
- **AND** the cost share uses the group range at the new age

#### Scenario: Revised estimate

- **WHEN** an edit to the profile produces a new median of 20 years
- **THEN** the counter starts at ≈ 7,305 days on the date of the edit and shows the range for that calculation

#### Scenario: Initial day count exhausted

- **WHEN** the elapsed calendar days equal or exceed the initial day count
- **THEN** the counter stays at zero and the app still calculates the group estimate for the current age

### Requirement: Day count in Personal facts

Personal facts SHALL show the day count by default when a new profile has an estimate. Its switch SHALL hide the count there and keep the profile, the group estimate and the cost share. The device SHALL retain this choice across launches. The switch SHALL leave widget and reminder settings independent.

#### Scenario: Hide and restore the day count

- **WHEN** a person hides the count in Personal facts, closes the app and opens it the next day
- **THEN** the count is absent from the screen and VoiceOver, and the group estimate and cost share are available
- **AND** the widget and reminder each follow their own setting
- **AND** turning the switch on shows the count for today from the original calculation date

### Requirement: Default earning basis

The app SHALL let the person select one default earning basis for a space: one job, or one entered rate for each eligible hour. Each life-time value outside a saved work-time comparison SHALL use this basis. When no default earning basis is selected, the earning basis SHALL be unavailable for these values.

#### Scenario: Select a rate

- **WHEN** a person enters a default rate of 20 for each eligible hour
- **THEN** a cost of 120 shows 6 hours of life in the life-time unit

#### Scenario: No default basis

- **WHEN** a person has selected no default earning basis
- **THEN** each cost row shows the amount with no life time

#### Scenario: Saved comparison keeps its inputs

- **WHEN** a person changes the default earning basis
- **THEN** a saved work-time comparison shows the same result as before the change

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

### Requirement: Display unit switch

The Overview lead SHALL have one switch between the money unit and the life-time unit. The selected unit SHALL apply on every screen to each amount that the app shows in the reporting currency: costs, income, and balances. It SHALL stay selected across launches on the device. While the life-time unit is selected, each root screen SHALL show the switch, so that one action returns to the money unit. An amount entry field SHALL always use money.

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

In the life-time unit an income amount SHALL be named as time that the person worked, and a balance SHALL be named as time that the person has stored. Each value SHALL be the amount divided by the default earning basis, with one day as 24 hours. A negative balance SHALL keep its sign.

#### Scenario: Balance

- **WHEN** the display unit is life time, a balance is 9,600, and the earning basis is 20 for each eligible hour
- **THEN** the balance shows 20 days

#### Scenario: Income

- **WHEN** the display unit is life time, an income is 2,400, and the earning basis is 20 for each eligible hour
- **THEN** the income shows 5 days

#### Scenario: Negative balance

- **WHEN** the display unit is life time, a balance is -480, and the earning basis is 20 for each eligible hour
- **THEN** the balance shows -1 day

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

Hide amounts SHALL take priority over every financial display rule in this change. Before rendering a screen, preview or accessibility element, the app SHALL suppress work hours and days, period totals, cost shares, money and time rates, conversion results, and financial independence figures. The active amount field SHALL use the existing entry privacy rule. The underlying calculation SHALL retain its inputs.

#### Scenario: Hidden purchase with a known hourly rate

- **WHEN** a cost is 120, the earning basis is 20 per hour, and the person turns on Hide amounts
- **THEN** no cost row, detail, period summary, or planned-cost check displays or speaks the six hours or any equivalent in days or percent
- **AND** this protection applies with or without a life-time profile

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

The app SHALL show one question that asks whether the time was worth it only in these places: the period total on Overview, the life-time page of the month review, and the detail of a cost of more than one day of life. The question SHALL follow the life time that it refers to. The app SHALL show no such question in the purchase check, in a widget, or in a reminder.

#### Scenario: Cost of more than one day

- **WHEN** a cost is 600 and the earning basis is 20 for each eligible hour
- **THEN** the cost detail shows 30 hours of life and the question

#### Scenario: Cost of less than one day

- **WHEN** a cost is 120 and the earning basis is 20 for each eligible hour
- **THEN** the cost detail shows 6 hours of life and no question

### Requirement: Day-count block on Overview

When a profile first has an estimate, the app SHALL add the day-count block to the Overview dashboard. The person SHALL be able to hide and reorder the block as each other block, and the app SHALL NOT add it again after the person hides it.

#### Scenario: First estimate

- **WHEN** a person saves a profile that has an estimate
- **THEN** the Overview dashboard shows the day-count block

#### Scenario: Hidden block

- **WHEN** a person hides the block and then changes the profile
- **THEN** the block stays hidden

### Requirement: Opt-in widget and reminder

Each enabled widget or reminder SHALL show the available counter and period work-time total. Each SHALL have a separate opt-in, off by default, that explains these values can appear on a lock screen or paired device. The widget SHALL mark them privacy sensitive. The app SHALL schedule the reminder locally and send no life-time data to a server.

#### Scenario: Enable only the widget

- **WHEN** the person enables only the widget with an available counter and period total
- **THEN** the widget shows both values for its timeline date and the app schedules no reminder

#### Scenario: Widget before opt-in

- **WHEN** a person adds the widget and has not turned on life-time values for widgets
- **THEN** the widget shows no counter and no life-time value

#### Scenario: Reminder turned on

- **WHEN** a person turns on the reminder and selects a weekly schedule
- **THEN** each scheduled notification uses the counter for its delivery date and identifies the period and as-of date of any total
- **AND** a change to the profile, period costs, or earning basis refreshes the affected future values

### Requirement: Revoke published life-time values

The app SHALL revoke an output when its switch turns off. Hide amounts and the app lock SHALL suppress both outputs. Deleting the profile SHALL turn both off. Widget revocation SHALL clear its published values and request a timeline reload. Reminder revocation SHALL remove owned pending and delivered life-time notifications and their values from the app inbox.

#### Scenario: Hide amounts or lock the app

- **WHEN** either protection activates while both outputs are on
- **THEN** the next widget render and its accessibility text contain no life-time value
- **AND** no pending or delivered life-time reminder remains on the source device

#### Scenario: Turn off the reminder

- **WHEN** both outputs are enabled and the person turns off only the reminder
- **THEN** its pending and delivered reminders are removed and the widget stays enabled

#### Scenario: Profile deleted

- **WHEN** the person deletes the profile after a reminder was delivered and a widget was rendered
- **THEN** the app clears the snapshot, requests a widget reload and removes its pending and delivered life-time reminders
- **AND** creating another profile leaves both outputs off

### Requirement: Money and time rate

When the earning basis is available, the app SHALL show the rate between money and work time in both directions: the work time for one unit of the earning currency, and the amount for one hour of work time. The app SHALL convert an entered amount to work time and an entered work time to an amount with this rate. When the earning basis is unavailable, the rate SHALL be unavailable.

#### Scenario: Rate in both directions

- **WHEN** the earning basis is 20 for each eligible hour
- **THEN** the app shows 3 minutes for one currency unit
- **AND** the app shows 20 for one hour

#### Scenario: Convert time to an amount

- **WHEN** the earning basis is 20 for each eligible hour and a person enters 90 minutes
- **THEN** the app shows 30

### Requirement: Financial independence delay

The app SHALL show how long a cost delays financial independence when the person has entered the yearly spending, the yearly saving, the current savings, the withdrawal rate, and the real yearly return. The target SHALL be the yearly spending divided by the withdrawal rate. The delay SHALL be the time to reach the target with the cost minus the time without it. Each scenario at or above its target SHALL have a time of zero. The result SHALL show each assumption next to it.

#### Scenario: One-time cost with zero real return

- **WHEN** the yearly spending is 24,000, the withdrawal rate is 4%, the current savings are 100,000, the yearly saving is 20,000, the real return is 0%, and a one-time cost is 2,000
- **THEN** the target is 600,000
- **AND** the delay is 0.1 years

#### Scenario: Cost leaves savings above the target

- **WHEN** both targets are 600,000, savings are 650,000, yearly saving is 20,000, real return is zero, and a one-time cost is 2,000
- **THEN** both times and the delay are zero

#### Scenario: Cost takes savings below the target

- **WHEN** the same person spends 60,000 once
- **THEN** the time without the cost is zero and the delay is 0.5 years

#### Scenario: Reachable target at a negative return

- **WHEN** the target is 100, yearly saving is 20, real return is −10%, and a one-time cost reduces savings from 100 to 90
- **THEN** the delay is about 0.905 years

### Requirement: Unavailable financial independence delay

The delay SHALL be unavailable with a reason when inputs are missing or nonfinite, spending or cost is negative, saving or withdrawal rate is nonpositive, real return is at or below −100%, or either scenario cannot reach its target in finite time.

#### Scenario: Invalid withdrawal rate

- **WHEN** the withdrawal rate is zero
- **THEN** the delay is unavailable because the target cannot be calculated

#### Scenario: Target reached only in the limit

- **WHEN** savings are zero, yearly saving is 20, real return is −10%, and the target is 200
- **THEN** the delay is unavailable because savings approach the target without reaching it

#### Scenario: No positive saving

- **WHEN** the yearly saving is zero
- **THEN** the delay is unavailable
- **AND** the app creates no goal contribution and no cash allocation

### Requirement: Healthy years

The app SHALL show the estimated remaining healthy years, and the life-time share against them, only when an approved source with recorded reuse terms gives healthy life years for the country, the life-table choice, and the age of the profile, or a recorded method derives them from that source. The healthy years SHALL be shown separately from the remaining life time. In every other case the healthy years SHALL be unavailable and the remaining life time SHALL still be shown.

#### Scenario: Country without an approved healthy-years source

- **WHEN** no approved source gives healthy life years for the profile country
- **THEN** the healthy years are unavailable with a stated reason
- **AND** the remaining life time and the life-time share are still shown

### Requirement: Life time by category

When the display unit is life time, the category report SHALL show the same categories, period, and order of calculation as in money, and each value SHALL be the category total divided by the earning basis.

#### Scenario: Category in the life-time unit

- **WHEN** the display unit is life time, a category total for a month is 2,400, and the earning basis is 20 for each eligible hour
- **THEN** the category shows 5 days of life

#### Scenario: Money unit

- **WHEN** the display unit is money
- **THEN** the report shows each category total as an amount

### Requirement: Life time in the month review

When the default earning basis is available, the month review story SHALL have one page that states the life time of the costs of that month. The page SHALL follow the story rules: it opens only on a person's action and it states its period.

#### Scenario: Month page

- **WHEN** the costs of the reviewed month are 4,800 and the earning basis is 20 for each eligible hour
- **THEN** the page states 10 days of life for that month
