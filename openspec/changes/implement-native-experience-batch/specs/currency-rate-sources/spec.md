## ADDED Requirements

### Requirement: Native currency converter
The native converter SHALL use the newest saved rate of the pair, then its inverse, then a cross rate through one currency, and SHALL round the result half-even to the minor units of the target. It SHALL show the rate date and the age of a rate older than four days, SHALL show "No rate" when no route exists, and SHALL accept a rate for one calculation without saving it. It SHALL add no record.

#### Scenario: Inverse rate
- **WHEN** the only saved rate is 1 USD = 3 EUR and the person converts 1.00 EUR to USD
- **THEN** the result is 0.33 USD

#### Scenario: No rate
- **WHEN** no saved rate connects EUR and USD
- **THEN** the converter shows "No rate" and no amount

### Requirement: Native travel currency
A trip SHALL have an optional travel currency. A new record started from the trip SHALL default to an active account in that currency when one exists. The travel currency SHALL NOT change the reporting currency or another record.

#### Scenario: Trip record
- **WHEN** a trip has the travel currency GEL and the book has an active GEL account
- **THEN** a new expense started from the trip uses that account until the person picks another
