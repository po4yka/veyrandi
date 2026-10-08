## MODIFIED Requirements

### Requirement: Funding exchange selection
Funding and forecast conversions SHALL use the dated direct-or-inverse selection of the financial values rules, including its direct quote precedence. An inverse-only rate converts exactly. A direct quote SHALL win over an inverted quote of the same date, even when the two are not reciprocal. A funding or forecast rate set SHALL hold at most one rate for each ordered currency pair, and building a read with a second rate for the same ordered pair MUST fail as a duplicate identity. In a calculation context, which can hold several rates for one pair, quotes of one orientation dated the same day whose rates differ SHALL fail as a conflict at selection. Evaluation, proposal, acceptance, forecast and goal progress SHALL agree on one rate set.

#### Scenario: Inverse-only rate
- **WHEN** only EUR/USD 0.5 exists and a USD allocation is valued in EUR
- **THEN** evaluation converts it with exact inversion and records no conversion gap

#### Scenario: Direct quote and non-reciprocal inverted quote on one day
- **WHEN** USD/EUR 0.9 and EUR/USD 1.2 have the same date, which are not reciprocal, and a USD allocation is valued in EUR
- **THEN** evaluation uses the direct USD/EUR quote and reports no conflict

#### Scenario: Conflicting same-day pair
- **WHEN** a calculation context holds two USD/EUR quotes with different rates and the same date, and goal progress converts between the two currencies
- **THEN** selection fails with a conflict

#### Scenario: Second rate for one ordered pair in a funding read
- **WHEN** a funding read holds two USD/EUR rates
- **THEN** building the read fails as a duplicate identity
