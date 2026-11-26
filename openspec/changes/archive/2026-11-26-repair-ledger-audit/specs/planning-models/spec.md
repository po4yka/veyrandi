## ADDED Requirements

### Requirement: Deposit settlement evidence
A plan SHALL accept a deposit return only against an eligible incoming component and cap total linked amounts at its actual value. Retention requires an eligible reclassification.

#### Scenario: Deposit settlement evidence
- **WHEN** a user selects the original expense as a refund
- **THEN** the link is refused

### Requirement: Plan figures at a cutoff
Stage payments and open deposits SHALL use effective component links at the calculation cutoff and disclose missing conversion rates.

#### Scenario: Plan figures at a cutoff
- **WHEN** a deposit payment occurs after the cutoff
- **THEN** paid and exposed amounts exclude it

### Requirement: Future opening in a forecast
A forecast SHALL apply a known future opening at the start of its day and include subsequent movements exactly once.

#### Scenario: Future opening in a forecast
- **WHEN** an account opens tomorrow at 100 with a payment of 10
- **THEN** the forecast ends at 90
