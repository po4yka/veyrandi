## ADDED Requirements

### Requirement: Trip settlement cutoff
Trip balances SHALL include only expenses and settlements through the selected financial day.

#### Scenario: Trip settlement cutoff
- **WHEN** a settlement falls one day after the balance date
- **THEN** the amount stays due until the settlement date
