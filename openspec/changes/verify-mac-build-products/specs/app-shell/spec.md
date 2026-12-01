## ADDED Requirements

### Requirement: Mac financial date display

The Mac journal and agent proposal review SHALL display the stored financial day in the selected display locale and calendar, including when the device time zone skipped that day.

#### Scenario: Skipped local day

- **WHEN** a person in Pacific/Apia views a financial record dated December 30, 2011
- **THEN** both surfaces display the calendar date of that record

#### Scenario: Review a proposal created between whole seconds

- **WHEN** a valid proposal contains a timestamp with fractional seconds
- **THEN** the Mac review shows its record and permits approval while its basis remains valid
