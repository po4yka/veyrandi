---
paths:
  - Sources/VeyrandiCore/Domain/Longevity/LifeTable.swift
  - Sources/VeyrandiCore/Domain/Longevity/LongevityEngine.swift
  - Sources/VeyrandiCore/Domain/Longevity/LongevityModel.swift
  - Sources/VeyrandiCore/Domain/Longevity/LongevityDayCount.swift
  - Sources/VeyrandiCore/Domain/Analytics/LifeTimeShare.swift
  - Sources/VeyrandiApplication/Longevity/NativeLifeTables.swift
  - Sources/VeyrandiApplication/Longevity/NativeEurostatRelease.swift
  - Sources/VeyrandiApplication/Longevity/NativeLongevityModel.swift
  - Sources/VeyrandiApplication/Longevity/NativeLongevityStore.swift
  - Sources/VeyrandiApplication/Longevity/NativeLongevityOverview.swift
  - Sources/VeyrandiApplication/Statistics/NativeAveragePay.swift
  - Sources/VeyrandiApplication/Resources/AveragePay.json
  - Sources/VeyrandiApplication/Resources/LifeTables.json
  - Sources/VeyrandiApplication/Resources/LifeTablesEurostat.json
  - Sources/VeyrandiApplication/Resources/LifeTablesNCHS.json
  - Sources/VeyrandiApplication/Resources/LifeTablesONS.json
  - tools/life_tables.py
  - tools/average_pay.py
  - Sources/VeyrandiUI/Longevity
  - App/NativeLongevityComposition.swift
  - App/NativeMacLifeTimeComposition.swift
---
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

#### Scenario: Birth year in the digits of the locale

- **WHEN** a person enters the birth year ١٩٩٠ in the region Egypt
- **THEN** the app saves the birth year 1990
- **AND** the form shows the saved year as ١٩٩٠

#### Scenario: Invalid birth year

- **WHEN** a person enters a birth year that is in the future or that gives an age outside the ages of the selected table
- **THEN** the app does not save the profile
- **AND** the app shows which input is not valid

#### Scenario: Delete the profile

- **WHEN** a person deletes the life-time profile
- **THEN** the app removes the profile and its in-app estimate
- **AND** no in-app screen shows a life-time estimate or a life-time share

### Requirement: Country selection and its scene

A profile form with no profile SHALL have no selected country. The country list SHALL have a search and SHALL show the region of the app first. The list SHALL NOT contain a union or a group of countries. A long country name SHALL wrap between words and become smaller, so that it takes three lines at most below the accessibility text sizes. When the person changes the country, the form SHALL show the new name and then play the scene of that country one time in the free part of the card. The scene SHALL stay as a still picture while the country is selected. A tap in the free part of the country row SHALL open the country list. A tap in the part of the card below that row SHALL start the entry of the birth year. Each country with a life table SHALL have its own scene; each other entry of the list SHALL use the neutral scene. When the selected entry has no life table from any source, the profile form SHALL say in one line below the card that there is no estimate for this country, before and after Save. The country question of the [first setup](first-setup.md) SHALL say the same in the line above Continue. After the selection, the VoiceOver focus SHALL return to the country, and VoiceOver SHALL speak the line with it. Save SHALL stay possible for such an entry: it replaces the country of a saved profile, so that no estimate of the earlier country stays in the app. The scene SHALL NOT change the height of the card, stop an input, or show a value. In a right-to-left layout the scene SHALL be a mirror image, so that its free side stays next to the text.

#### Scenario: Select a country

- **WHEN** a person selects Georgia in the country list
- **THEN** the form shows Georgia, and the scene of Georgia rises, plays one time, and stays
- **AND** the profile does not change before Save

#### Scenario: Select a territory with no life table

- **WHEN** a person selects a list entry that has no life table, such as Antarctica
- **THEN** the form shows the neutral scene and, below the card, the line "No estimate for this country."
- **AND** VoiceOver speaks the line, and the height of the card does not change

#### Scenario: Territory with no life table in the first setup

- **WHEN** a person selects Antarctica in the country question of the first setup
- **THEN** the line above Continue says "No estimate for this country." before the setup asks for the birth year
- **AND** the title, the answers, and Continue stay in place, and Continue is on

#### Scenario: Move to a territory with no life table

- **WHEN** a person with a saved profile and an estimate selects Antarctica and then Save
- **THEN** the app saves the country and removes the estimate, the day count, and each life-time share of the earlier country
- **AND** the line stays in the form and no second message shows

#### Scenario: Save with no country

- **WHEN** a person selects no country and selects Save
- **THEN** the app saves no profile and asks for a country
- **AND** the message leaves when the person changes an input

#### Scenario: Open a form with a saved profile

- **WHEN** a person opens the form of a saved profile, or returns to it from its detail
- **THEN** the form shows the still scene of the saved country, and no scene plays

#### Scenario: Right-to-left layout

- **WHEN** the app shows the form in Arabic
- **THEN** the scene is at the left edge of the card and its mirror image has the free side at the right, next to the country name

#### Scenario: Reduced motion and large text

- **WHEN** Reduce Motion or Low Power Mode is on
- **THEN** a change of the country fades the old scene out and the new scene in, with no movement
- **AND** at an accessibility text size the form shows no scene

### Requirement: Average pay of the selected country

On iPhone and iPad, the Life-time estimate page SHALL show the average pay of the country that the form has selected, below the fields of the profile. The value SHALL come from a table in the app bundle: OECD average annual wages, and Geostat average monthly earnings for Georgia. The app SHALL send no request for it. The page SHALL show the value in the currency and for the period of its source, rounded half-even to a whole unit, with the source, the year, and the group of employees. It SHALL NOT convert the value, rank countries, compare two countries, or compare the value with the income of the person. The value is a public statistic, so Hide amounts SHALL NOT hide it. The [first setup](first-setup.md) SHALL NOT show it. The About page SHALL show the attribution of the two sources.

#### Scenario: Country with a yearly value

- **WHEN** a person selects the United Kingdom in the form
- **THEN** the page shows the average pay a year of £46,511, with "OECD, 2025. Full-time work, before tax."
- **AND** the profile does not change before Save

#### Scenario: Georgia

- **WHEN** a person selects Georgia in the form
- **THEN** the page shows the average pay a month of GEL 2,165, with "Geostat, 2025. All employees."
- **AND** the text states no tax basis

#### Scenario: Country with no value

- **WHEN** the selected country has no row in the table, such as Cyprus
- **THEN** the page shows "Not available: No approved data covers this country"
- **AND** it shows no value of another country or region

#### Scenario: Old value

- **WHEN** the year of the value is more than three years before the current year
- **THEN** the page also shows "This data is more than three years old."

#### Scenario: No selected country

- **WHEN** the form has no selected country
- **THEN** the page has no average pay section

### Requirement: Optional profile inputs

The smoking status, the weekly alcohol band, the body-mass band, and the physical activity band SHALL be optional, and each SHALL have a "not stated" value. The app SHALL NOT request location, Health, or contacts permission for the profile.

#### Scenario: Leave an optional input empty

- **WHEN** a person saves a profile and does not select a smoking status
- **THEN** the smoking status is "not stated"
- **AND** the app shows no permission request

### Requirement: First-launch offer

The [first setup](first-setup.md) SHALL offer the minimal profile once, as its last questions: the country of residence, the birth year, and the life-table choice. No other place SHALL open the offer: not a launch, not the example, not a restored book, and not a change of the display unit. The offer SHALL have a skip action and SHALL NOT ask for an optional input. The full profile SHALL stay available in the personal facts area.

#### Scenario: Skip the offer

- **WHEN** a person selects the skip action on a life-time question of the setup
- **THEN** the app saves no profile and shows the last page of the setup
- **AND** the app does not show the questions again, also after a later launch or the first use of the life-time unit

#### Scenario: Accept the offer

- **WHEN** a person gives a country and a birth year and saves the estimate
- **THEN** the app saves the minimal profile with each optional input "not stated"

#### Scenario: The app closes before an answer

- **WHEN** the app closes after the first account is saved and before the person answers or skips
- **THEN** the next launch opens Overview, keeps the account, and shows no life-time question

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
- **THEN** the estimate is unavailable, and the profile form says that there is no estimate for this country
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

When the earning-time equivalent and the estimate are available, the app SHALL show the work time of a cost as a share of the hours of the selected base over the remaining years (all hours: years × 8,766). The share SHALL be a range from the 90th and the 10th percentile of the remaining years, shown with the work time, and its text SHALL name the base.

#### Scenario: Share of a large cost

- **WHEN** a cost of 87,660 has an earning basis of 20 for each eligible hour, the estimate has a range of 30 to 50 years, and the base is all hours
- **THEN** the work time is 4,383 hours
- **AND** the life-time share is shown as 1.0% to 1.7% of the remaining time

#### Scenario: Share in waking hours

- **WHEN** the same cost and estimate use the waking-hours base and the time-use table gives 8 hours of sleep in each age band
- **THEN** the life-time share is shown as 1.5% to 2.5% of the remaining waking time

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

### Requirement: Life-time share base

The life-time profile SHALL offer three bases for the life-time share: all hours, waking hours, and free hours. All hours SHALL be the default. The choice SHALL stay in the device-only profile. When the time-use table has no entry for the profile country, the waking and free bases SHALL use the estimate entry and the detail SHALL say "Estimate". When the person is younger than 15, the waking and free bases SHALL be unavailable, the share SHALL use all hours, and the app SHALL say why.

#### Scenario: Default base

- **WHEN** a person turns on the life-time profile and does not change the base
- **THEN** the share uses all hours

#### Scenario: Country without time-use data

- **WHEN** the profile country has no entry in the time-use table and the person selects waking hours
- **THEN** the share uses the sleep of the estimate entry for the person's sex
- **AND** the detail says that the value is an estimate and names the count of countries

#### Scenario: Younger than 15

- **WHEN** the person is 14 and selects waking hours
- **THEN** the waking and free bases are shown as unavailable with the reason
- **AND** the share uses all hours

#### Scenario: Hide the base source

- **WHEN** the person turns on Hide amounts
- **THEN** the base name stays visible and no hours per day of the base are shown

### Requirement: Hours of a life-time base

The app SHALL compute the hours of the waking or free base over a span of remaining years as the sum, for each year of the span, of the hours per day of the age band of that year multiplied by 365.25, with the last part year in proportion. Waking hours per day SHALL be 24 hours minus the sleep time ("Sleep from Apple Health" when it applies, else the band). Free hours per day SHALL be the leisure time of the band. The top band SHALL apply to each later age.

#### Scenario: Free hours across two bands

- **WHEN** a person is 60, the span is 10 years, and the time-use table gives 5 hours of leisure for ages 55 to 64 and 7 hours for ages 65 to 74
- **THEN** the free hours of the span are 21,915

#### Scenario: Top band

- **WHEN** a person is 80 and the top band of the table starts at 75
- **THEN** each remaining year uses the hours of the top band

### Requirement: Approved time-use table

The bundled time-use table SHALL come from Eurostat HETUS (`tus_20age` or `tus_00age`, time spent, mean over all persons) and, for the US, from US BLS ATUS. For each European country and sex it SHALL use one wave: 2020 when every non-overlapping age band from 15 has sleep and leisure values, else 2010 under the same rule. Each entry SHALL store its source, wave or year, and dataset code. The share detail SHALL name the source and wave; About SHALL credit Eurostat and BLS.

#### Scenario: Wave choice

- **WHEN** a country has complete 2020 bands for a sex
- **THEN** the entry for that sex uses the 2020 wave and names `tus_20age`

#### Scenario: Incomplete wave

- **WHEN** a country has an empty 2020 band and complete 2010 bands for a sex
- **THEN** the entry for that sex uses the 2010 wave and names `tus_00age`

### Requirement: Countries of the time-use table

The bundled time-use table SHALL contain no European country outside the EU, EFTA, and the EU candidate countries.

#### Scenario: United Kingdom

- **WHEN** `tus_00age` has complete 2010 bands for the United Kingdom
- **THEN** the table has no entry for GB and a GB profile uses the estimate entry

### Requirement: US time-use entry

The US entry SHALL use the ATUS sleep of the sex for every age band and the ATUS leisure of each age band.

#### Scenario: US sleep for every band

- **WHEN** ATUS gives 9:00 of sleep for women and the profile is a US woman of 30
- **THEN** every remaining year uses 9:00 of sleep

### Requirement: Time-use estimate entry

The estimate entry SHALL hold, for each sex and 2020 band, the median of the sleep and the leisure of the 2020 entries of that sex, and the count of those entries.

#### Scenario: Estimate entry

- **WHEN** the 2020 entries for women give leisure of 4:00, 5:00, and 6:00 for ages 25 to 34
- **THEN** the estimate entry for women gives 5:00 of leisure for ages 25 to 34 and a count of 3

### Requirement: Sleep from Apple Health

When Apple Health sleep access is allowed and at least 14 of the last 30 nights have asleep samples, the waking base SHALL use as sleep time the mean asleep minutes per night with samples, for every remaining year, and the detail SHALL name Apple Health and the 30 nights. Otherwise the sleep time SHALL come from the time-use table.

#### Scenario: Sleep from Apple Health

- **WHEN** the person allows sleep access and 20 of the last 30 nights have a mean of 7 hours asleep
- **THEN** the waking hours per day are 17 for each remaining year
- **AND** the detail says "Your sleep from Apple Health, average of the last 30 nights"

#### Scenario: Too few nights

- **WHEN** the person allows sleep access and 10 of the last 30 nights have asleep samples
- **THEN** the sleep time comes from the time-use table and the detail names the survey

### Requirement: Apple Health access

The app SHALL ask for read access to sleep analysis only when the person selects the waking base. It SHALL read no other Health type, SHALL write nothing to Health, and SHALL not store or send a Health value.

#### Scenario: Access not allowed

- **WHEN** the person declines sleep access
- **THEN** the waking base uses the sleep of the time-use table and the page shows no error

#### Scenario: Hide the personal sleep

- **WHEN** the person turns on Hide amounts and the sleep comes from Apple Health
- **THEN** neither the display nor VoiceOver reveals the sleep hours

### Requirement: Profile read failure

The app SHALL preserve stored profile data when a read fails.

#### Scenario: Profile read failure

- **WHEN** a profile cannot be read during the first setup
- **THEN** the setup shows no life-time question, the stored profile remains unchanged, and the app can retry the read

### Requirement: The Mac profile stays in the presentation layer

Only local views SHALL have access to the Mac profile and its estimates.

#### Scenario: The person adds a count to the dashboard

- **WHEN** the person accepts the offer in Settings
- **THEN** the book receives only the request to show the block
- **AND** the profile and its estimates stay outside sync, reports, analysis and system surfaces
