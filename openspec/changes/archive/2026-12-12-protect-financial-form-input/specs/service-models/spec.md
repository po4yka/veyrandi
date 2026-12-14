## ADDED Requirements

### Requirement: Financial form input retains its meaning
The native forms SHALL prevent silent currency reassignment and blind reconciliation, mask stored amounts in private mode, and distinguish incomplete input from a failed save. A changed draft SHALL require a decision before dismissal. The forms SHALL support localized and large text.

#### Scenario: Change a financial unit
- **WHEN** a person switches the currency of a payment, goal, debt, subscription or book transfer, or reverses a manual quote
- **THEN** the old number cannot be applied silently to the new currency or pair

#### Scenario: Protect balances and retained fields
- **WHEN** amounts are hidden
- **THEN** the person cannot post an unseen adjustment or reveal stored private input by focusing a field

#### Scenario: Review a draft
- **WHEN** the person cancels a changed payment, subscription, shopping list or plan editor
- **THEN** they can continue or discard changes and a clean editor closes without a discard question

#### Scenario: Correct input
- **WHEN** required or numeric input is invalid
- **THEN** the form identifies the issue before submission and retains the draft

#### Scenario: Read the choices
- **WHEN** a person opens a debt, subscription, converter or AI route editor
- **THEN** they can read localized choices, use essential fields and reach additional options
