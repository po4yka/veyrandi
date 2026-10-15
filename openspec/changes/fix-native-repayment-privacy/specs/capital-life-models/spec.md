## ADDED Requirements

### Requirement: Hidden repayment confirmation is neutral
When amounts are hidden, native repayment review SHALL show the same neutral explicit confirmation for both ordinary repayment and overpayment. Its control presence, label and Save eligibility SHALL not disclose whether overpayment credit exists. No hidden repayment SHALL dispatch without this affirmation. Visible mode SHALL preserve the existing explicit overpayment-credit confirmation, and Core SHALL reject unconfirmed overpayment regardless of UI state.

#### Scenario: Ordinary and excess principal are reviewed while hidden
- **WHEN** the person reviews either EUR 70 or EUR 120 principal against an original EUR 100 debt while amounts are hidden
- **THEN** both show the same neutral confirmation and disable Save until affirmed, without disclosing which produces credit
- **AND** after affirmation each uses its exact reviewed source and values, and overpayment credit remains explicitly confirmed in the accepted command

#### Scenario: Visible overpayment requires its existing confirmation
- **WHEN** amounts are shown and a reviewed repayment exceeds remaining principal
- **THEN** the overpayment-credit confirmation remains required before acceptance, and an unconfirmed command cannot bypass the Core guard
