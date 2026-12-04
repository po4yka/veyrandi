# life-time-estimate Specification

## Purpose

Give a person who opts in a group estimate of remaining life time from a bundled life table, with its range, sources, and method; show the work time of a cost as a share of it; keep the profile on the device.

## Requirements

### Requirement: Opt-in life-time profile

The app SHALL keep the life-time estimate off until the person creates a life-time profile. The profile SHALL require only the country of residence, the birth year, and a life-table choice. The app SHALL offer only the choices that the table of that country provides, from female, male, and combined. The person SHALL be able to change or delete the profile at any time.

#### Scenario: No profile

- **WHEN** a person has no life-time profile, amounts are visible, and a cost of 120 has an earning basis of 20 per eligible hour
- **THEN** the transaction row shows only 120 in the money unit and only 6 hours in the life-time unit
- **AND** the transaction detail shows the amount and its 6-hour equivalent in either unit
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
- **AND** no in-app screen shows a life-time estimate or a life-time share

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

The app SHALL calculate the baseline from an approved life table for the country of residence and the selected choice, source, and basis. Approved sources SHALL be UN WPP and, where they cover the country, Eurostat, ONS, and NCHS. Each table SHALL record its source, reference year, and reuse terms for commercial distribution. The app SHALL NOT substitute another country, a regional average, or another source. A table SHALL come from the app bundle or a validated retrieved release of its source.

#### Scenario: Supported country

- **WHEN** the profile names a country with an approved table
- **THEN** the estimate uses that table
- **AND** the estimate detail shows the source name and the reference year of the table

#### Scenario: Table that is a model estimate

- **WHEN** the source marks the mortality data of the profile country as estimated from incomplete death registration or from surveys
- **THEN** the estimate detail states that the table is a model estimate

#### Scenario: Unsupported country

- **WHEN** the profile names a country with no approved table
- **THEN** the estimate is unavailable with the reason that no approved data covers the country
- **AND** each cost row follows the selected display unit, and its detail shows the available earning-time equivalent without a share

#### Scenario: No network

- **WHEN** the device has no network connection
- **THEN** the estimate for a supported country uses the bundled table or the last valid retrieved table
- **AND** the estimate is the same as with a connection when no retrieval runs

#### Scenario: Source data with excluded reuse

- **WHEN** a source permits commercial reuse only for some countries
- **THEN** the app bundles and retrieves tables only for those countries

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

#### Scenario: Hide a share

- **WHEN** a cost has a calculated life-time share and the person turns on Hide amounts
- **THEN** neither the display nor VoiceOver reveals the work time or the percentage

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
- **THEN** the row follows the selected display unit and the detail shows its earning-time equivalent without a share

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

Personal facts SHALL show the day count by default when a new profile has an estimate. Its switch SHALL hide the count there and keep the profile, the group estimate and the cost share. The device SHALL retain this choice across launches.

#### Scenario: Hide and restore the day count

- **WHEN** a person hides the count in Personal facts, closes the app and opens it the next day
- **THEN** the count is absent from the screen and VoiceOver, and the group estimate and cost share are available
- **AND** turning the switch on shows the count for today from the original calculation date

### Requirement: Day-count block on Overview

When a profile first has an estimate, the app SHALL add the day-count block to the Overview dashboard. The person SHALL be able to hide and reorder the block as each other block, and the app SHALL NOT add it again after the person hides it.

#### Scenario: First estimate

- **WHEN** a person saves a profile that has an estimate
- **THEN** the Overview dashboard shows the day-count block

#### Scenario: Hidden block

- **WHEN** a person hides the block and then changes the profile
- **THEN** the block stays hidden

### Requirement: Life-table source and basis

The profile SHALL record a source and a basis, period or cohort. A new profile SHALL use the United Nations source and the period basis. The profile SHALL offer a source only when the country has a table from it, a sex choice only when the selected source has it, and the cohort basis only when the selected source has a projection. The estimate detail SHALL name the source and the basis.

#### Scenario: Default source and basis

- **WHEN** a person saves a profile and does not change the source or the basis
- **THEN** the profile uses the United Nations source and the period basis
- **AND** the estimate is the same as the estimate from the period table of that source

#### Scenario: Select a national source

- **WHEN** a person in Germany selects the Eurostat source and the combined choice
- **THEN** the estimate uses the Eurostat table for Germany
- **AND** the estimate detail names Eurostat and the reference year 2024

#### Scenario: Source without a combined table

- **WHEN** a person in the United Kingdom selects the ONS source
- **THEN** the profile offers only the female and the male choice

#### Scenario: Country with one source

- **WHEN** the country of the profile has a table only from the United Nations
- **THEN** the profile shows no source choice

### Requirement: Cohort basis

A cohort estimate SHALL use, at each later age, the projected probability of the calendar year in which the person reaches that age. Between two projection anchor years it SHALL interpolate the logarithm of the probability linearly. Before the first and after the last anchor year it SHALL use the nearest anchor year. The estimate detail SHALL give the projection years.

#### Scenario: Cohort basis with projected improvement

- **WHEN** a person selects the cohort basis and the projection lowers the probability of death at each age in later years
- **THEN** the cohort median is not shorter than the period median of the same source year
- **AND** the estimate detail states that the table uses projected mortality from the first to the last projection year

#### Scenario: Cohort probability between anchor years

- **WHEN** a projection gives a probability of 0.04 at an age in 2035 and 0.01 at the same age in 2075, and the person reaches that age in 2055
- **THEN** the estimate uses the probability 0.02 at that age

#### Scenario: Cohort years outside the projection

- **WHEN** the person reaches an age after the last anchor year
- **THEN** the estimate uses the probability of the last anchor year at that age

### Requirement: Retrieval of a newer life table

The app SHALL retrieve a newer table only for a source with a bounded public interface and only when the person requests it. The request SHALL contain no profile input. A failed, partial, or invalid response SHALL keep the tables in use, and the app SHALL state that the check failed. The estimate detail SHALL state whether the table is bundled or retrieved, with the retrieval date.

#### Scenario: Newer complete release

- **WHEN** a person requests a check and the response holds a valid table of the same country and sex choice with a later reference year
- **THEN** the app stores the release and uses the new table
- **AND** the estimate detail states that the table was retrieved and gives the date
- **AND** the remaining-time counter is calculated again from the new table

#### Scenario: Failed request

- **WHEN** the request fails, times out, or the response cannot be read
- **THEN** the estimate keeps the table in use
- **AND** the app states that the check failed and does not state that the table is current

#### Scenario: Request contents

- **WHEN** the app sends a retrieval request
- **THEN** the request names only the fixed list of approved countries and indicators and no profile input

### Requirement: Validation of a retrieved table

Before use, the app SHALL validate the type, the dimensions, the single ages, the open-class rate, and the published life expectancy of each retrieved table. The app SHALL replace a table only with a valid table of the same source, country, and sex choice with a reference year that is not earlier. It SHALL store the accepted release on the device in one atomic step before use.

#### Scenario: Partial release

- **WHEN** the response is valid for some tables and has no valid table for the country of the profile
- **THEN** the estimate keeps the table in use for that country

#### Scenario: No newer release

- **WHEN** the response holds no table with a later reference year or a changed release
- **THEN** the app keeps the table in use and states that no newer table is available
