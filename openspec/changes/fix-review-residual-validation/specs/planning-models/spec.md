## ADDED Requirements

### Requirement: Obligation money entry precision
The due amount of an obligation SHALL have no more fractional digits than its currency allows. A higher-precision amount SHALL fail with precision loss when the terms are made. Calculated intermediate values keep exact rationals.

#### Scenario: Sub-minor due amount
- **WHEN** obligation terms with a due amount of 100.005 USD are made
- **THEN** construction fails with precision loss

#### Scenario: Minor-unit due amount
- **WHEN** obligation terms with a due amount of 100.00 USD are made
- **THEN** the terms are accepted unchanged
