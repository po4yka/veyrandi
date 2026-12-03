## MODIFIED Requirements

### Requirement: Baseline from an approved life table

The app SHALL calculate the baseline from an approved life table for the country of residence, the selected life-table choice, the selected source, and the selected basis. The approved sources SHALL be the United Nations World Population Prospects for each country, and, where a country has them, Eurostat, the Office for National Statistics (ONS), and the CDC National Center for Health Statistics (NCHS). Each table SHALL record its source, its reference year, and the reuse terms that permit distribution in a commercial app. The app SHALL NOT use a table of another country, a regional average, or another source as a substitute. A table SHALL come from the app bundle or from a retrieved release of the same source that passed validation. When no approved table covers the profile, the estimate SHALL be unavailable and the app SHALL state the reason.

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

## ADDED Requirements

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
