## ADDED Requirements

### Requirement: Native financial previews and feedback
The forms SHALL distinguish entry methods, keep changes and correction actions readable, show previews from the current input and mark success only after a confirmed save. Private mode SHALL conceal sensitive previews. Reduced motion SHALL keep the same final meaning and actions.

#### Scenario: Choose a method
- **WHEN** a person opens Add
- **THEN** the labeled cards distinguish amount first from type and account and each method takes one tap

#### Scenario: Change a record
- **WHEN** an edit changes the amount or category or makes a category incompatible
- **THEN** the form exposes the change or correction at the field and keeps the draft until the person acts

#### Scenario: Review a schedule
- **WHEN** a person changes a valid renewal rule
- **THEN** the dates reflect the rule including the choice for missing days

#### Scenario: Compare the draft
- **WHEN** a person reviews a transfer, balance difference, plan or purchase
- **THEN** the preview reflects current valid inputs and cannot commit a record

#### Scenario: Inspect the result
- **WHEN** a person saves a transaction
- **THEN** the check appears only on confirmed success and does not delay the next action
- **AND** unresolved work remains visible

#### Scenario: Conceal the preview
- **WHEN** a person hides amounts or uses reduced motion
- **THEN** hiding removes sensitive details immediately and reduced motion gives a static result
