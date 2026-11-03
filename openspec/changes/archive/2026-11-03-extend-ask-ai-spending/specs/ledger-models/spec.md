## MODIFIED Requirements

### Requirement: Spending explanation in Ask AI

Ask AI SHALL offer a spending question for selected accounts, for this month, the last 7 or 30 days, or from a chosen day through the cutoff. The finance core SHALL calculate net spending per category for that period and for the comparison period. Accounts in several currencies SHALL convert at the rates kept with the reviewed request. The app SHALL write the explanation from these exact values, with the records of each category and a full category list that does not use the model.

#### Scenario: Explanation from exact values

- **WHEN** Groceries were 40.00 EUR on 1 to 24 August and 70.00 EUR on 1 to 24 September, and Taxi were 30.00 EUR and 10.00 EUR
- **THEN** the total is 80.00 EUR, up 10.00 EUR, Groceries is a driver up 30.00 EUR, and Taxi is an offset down 20.00 EUR

#### Scenario: Day-based period

- **WHEN** the period is the last 7 days through 24 September
- **THEN** the current period is 18 to 24 September and the comparison period is 11 to 17 September

#### Scenario: Converted accounts

- **WHEN** the selected accounts have EUR and USD units, the reporting currency is EUR, and a USD to EUR rate is saved
- **THEN** USD spending is converted at that rate and the request keeps the rate

#### Scenario: Records of a category

- **WHEN** the person opens a category of the result
- **THEN** its records are listed and each one opens its record page

### Requirement: Model boundary of the spending explanation

The model SHALL receive only fact identifiers, change kinds, and change ranks, and SHALL only select drivers and offsets. The app SHALL validate the selection before it shows an explanation.

#### Scenario: Wrong selection

- **WHEN** the model puts a category whose spending went down into drivers
- **THEN** the run fails as invalid output and no explanation is shown

#### Scenario: Accounts in several currencies

- **WHEN** the selected accounts have EUR and USD units and Settings has no reporting currency
- **THEN** the question gives "Choose accounts in one currency" and nothing is sent

#### Scenario: Nothing leaves the device but identifiers

- **WHEN** the question runs on a cloud route
- **THEN** the request has fact identifiers, kinds, and ranks, and no category name or amount
