## MODIFIED Requirements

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

## ADDED Requirements

### Requirement: Life-time share base

The life-time profile SHALL offer three bases for the life-time share: all hours, waking hours, and free hours. All hours SHALL be the default. The choice SHALL stay in the device-only profile. When the time-use table has no entry for the profile country and sex, or the person is younger than 15, the waking and free bases SHALL be unavailable, the share SHALL use all hours, and the app SHALL say why.

#### Scenario: Default base

- **WHEN** a person turns on the life-time profile and does not change the base
- **THEN** the share uses all hours

#### Scenario: Country without time-use data

- **WHEN** the profile country has no entry in the time-use table and the person selects waking hours
- **THEN** the waking and free bases are shown as unavailable with the reason
- **AND** the share uses all hours

#### Scenario: Hide the base source

- **WHEN** the person turns on Hide amounts
- **THEN** the base name stays visible and no hours per day of the base are shown

### Requirement: Hours of a life-time base

The app SHALL compute the hours of the waking or free base over a span of remaining years as the sum, for each year of the span, of the hours per day of the age band of that year multiplied by 365.25, with the last part year in proportion. Waking hours per day SHALL be 24 hours minus the sleep time of the band. Free hours per day SHALL be the leisure time of the band. The top band SHALL apply to each later age.

#### Scenario: Free hours across two bands

- **WHEN** a person is 60, the span is 10 years, and the time-use table gives 5 hours of leisure for ages 55 to 64 and 7 hours for ages 65 to 74
- **THEN** the free hours of the span are 21,915

#### Scenario: Top band

- **WHEN** a person is 80 and the top band of the table starts at 75
- **THEN** each remaining year uses the hours of the top band

### Requirement: Approved time-use table

The bundled time-use table SHALL come from Eurostat HETUS (`tus_20age` or `tus_00age`, unit time spent, mean over all persons). For each country and sex it SHALL use one wave: 2020 when every non-overlapping age band from 15 has sleep and leisure values, else 2010 under the same rule. Each entry SHALL store its wave and dataset code. The app SHALL show the source and the wave in the share detail and the Eurostat attribution in About.

#### Scenario: Wave choice

- **WHEN** a country has complete 2020 bands for a sex
- **THEN** the entry for that sex uses the 2020 wave and names `tus_20age`

#### Scenario: Incomplete wave

- **WHEN** a country has an empty 2020 band and complete 2010 bands for a sex
- **THEN** the entry for that sex uses the 2010 wave and names `tus_00age`
