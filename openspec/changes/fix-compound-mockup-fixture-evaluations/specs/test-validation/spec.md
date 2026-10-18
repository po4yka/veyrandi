## ADDED Requirements

### Requirement: Bounded mockup fixture actions

Mockup fixtures SHALL evaluate existing user actions and form-field checks as separate bounded steps on the same shared page when a compound sequence exceeds the VM deadline. They MUST preserve original data, action order, all fields and assertions. They MUST NOT raise deadlines, retry failures, skip cases or change production behavior to obtain a pass.

#### Scenario: Inspect every optional form field

- **WHEN** the optional-field sweep evaluates its forms
- **THEN** setup actions, draft preparation, individual field checks and form presentation execute as separate bounded steps
- **AND** each temporarily blank field is restored before checking the next field
- **AND** the sweep retains every form and the exact main/More options ordering assertions

#### Scenario: Preserve accepted refund coverage

- **WHEN** the cross-currency refund fixture creates a purchase and two refunds
- **THEN** each original action or field edit executes in order on the same page
- **AND** the accepted GEL coverage remains 5714 minor units after the later exchange-rate change
- **AND** the cumulative-refund warning and all original assertions remain unchanged

#### Scenario: A bounded step times out

- **WHEN** a single step exceeds the existing VM or subprocess deadline
- **THEN** the fixture fails without retry, deadline extension or a passing substitute result
