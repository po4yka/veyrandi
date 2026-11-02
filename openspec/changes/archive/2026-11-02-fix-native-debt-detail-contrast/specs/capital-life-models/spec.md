## ADDED Requirements

### Requirement: Native debt detail read-only text meets contrast floors
Native debt quantities, opening and repayment dates, and read-only captions SHALL use a readable semantic primary text role and SHALL meet the DESIGN.md normal-text contrast floor. Control tint, financial calculations, hidden projection and owner masking SHALL remain unchanged.

#### Scenario: Light debt remaining principal
- **WHEN** the actual native English light detail displays100EUR remaining principal
- **THEN** the regular value glyphs have at least4.5:1 contrast against their rendered background

#### Scenario: Other read-only debt facts
- **WHEN** the native detail shows interest, fees, overpayment, opening date or repayments
- **THEN** its read-only values and captions use primary text without changing tint or money semantics

#### Scenario: Hidden debt facts
- **WHEN** amounts are hidden
- **THEN** neutral amount placeholders remain readable and raw owner names, values and directions stay hidden
