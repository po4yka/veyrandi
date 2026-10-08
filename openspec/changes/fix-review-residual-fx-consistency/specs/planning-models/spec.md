## MODIFIED Requirements

### Requirement: Funding exchange selection
Funding and forecast conversions SHALL use the dated direct-or-inverse selection of the financial values rules, including its direct quote precedence. An inverse-only rate converts exactly. A direct quote SHALL win over an inverted quote of the same date, even when the two are not reciprocal. Quotes of one orientation dated the same day for one pair whose rates differ SHALL fail as a conflict at evaluation. Evaluation, proposal, acceptance, forecast and goal progress SHALL agree on one rate set.

#### Scenario: Inverse-only rate
- **WHEN** only EUR/USD 0.5 exists and a USD allocation is valued in EUR
- **THEN** evaluation converts it with exact inversion and records no conversion gap

#### Scenario: Direct quote and non-reciprocal inverted quote on one day
- **WHEN** USD/EUR 0.9 and EUR/USD 1.2 have the same date, which are not reciprocal, and a USD allocation is valued in EUR
- **THEN** evaluation uses the direct USD/EUR quote and reports no conflict

#### Scenario: Conflicting same-day pair
- **WHEN** two USD/EUR quotes with different rates have the same date
- **THEN** evaluation fails with a conflict
