## ADDED Requirements

### Requirement: Obligation money entry precision
The due amount of an obligation and both amounts of a paid coverage SHALL have no more fractional digits than their currency allows. A higher-precision amount SHALL fail with precision loss when the terms or the coverage amounts are made. Calculated intermediate values keep exact rationals.

#### Scenario: Sub-minor due amount
- **WHEN** obligation terms with a due amount of 100.005 USD are made
- **THEN** construction fails with precision loss

#### Scenario: Minor-unit due amount
- **WHEN** obligation terms with a due amount of 100.00 USD are made
- **THEN** the terms are accepted unchanged

#### Scenario: Sub-minor coverage amount
- **WHEN** coverage amounts with an obligation money or actual money of 100.005 USD are made
- **THEN** construction fails with precision loss
