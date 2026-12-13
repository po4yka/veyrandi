## ADDED Requirements

### Requirement: Consistent financial form corrections
A form SHALL preserve fresh input, show outstanding payments and use the same financial rules for the preview and confirmation. A converted budget value SHALL carry the estimate mark. The editor SHALL let the person undo a fee independently when the currency permits it.

#### Scenario: Review scheduled commitments
- **WHEN** a trial overlaps charge dates or a future payment has partial coverage
- **THEN** the preview retains the scheduled charges and the unpaid remainder, and excludes closed payments

#### Scenario: Change the currency
- **WHEN** the person enters an amount with no currency selected and selects a previous currency
- **THEN** an older draft cannot silently replace that amount

#### Scenario: Check installments and budgets
- **WHEN** rounding produces a zero payment or a valid budget has a zero limit
- **THEN** the purchase form explains the invalid schedule before save and the budget still shows the valid result

#### Scenario: Correct a transfer
- **WHEN** the person changes the fee without changing currency
- **THEN** the person can restore the previous fee or its absence without changing other fields
- **AND** hidden mode conceals the comparison
