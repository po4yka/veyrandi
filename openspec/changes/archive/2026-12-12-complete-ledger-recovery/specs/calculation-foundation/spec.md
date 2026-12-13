## ADDED Requirements

### Requirement: Reports over a long history
A report SHALL use one read basis and preserve exact totals and required references when history exceeds a single calculation input batch.

#### Scenario: Large book with a narrow or broad selection
- **WHEN** the person selects an empty interval or the full month of a book with 100000 simple expenses
- **THEN** the report returns the selected rows and totals without dropping a record or failing on the size of the history
