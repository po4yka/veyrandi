## ADDED Requirements

### Requirement: Bounded month caption work

The period row SHALL reuse one ledger index for a set of months and apply the same report rules as Overview to each month.

#### Scenario: Sparse history
- **WHEN** a book contains expenses in one of many months
- **THEN** only that month shows a result and the other months do not each scan the ledger
