## MODIFIED Requirements

### Requirement: Review a native transaction before save

Native entry SHALL distinguish hidden amounts from zero, show the exact amount before save, and keep direction private in hidden mode. It SHALL identify an incompatible category at the field, group the reason with the available actions, keep the other input and require a valid selection or no category before saving a record or a template.

#### Scenario: Private repeat
- **WHEN** amounts are hidden
- **THEN** Add does not expose indistinguishable repeats and a filled amount and its confirmation reveal neither the amount nor its direction outside active input

#### Scenario: Large amount
- **WHEN** the person finishes a large amount with accessibility text
- **THEN** all digits and the currency are available before save without truncation

#### Scenario: Switch to income
- **WHEN** an expense category does not apply to income
- **THEN** the person can clear or replace it at the field without losing the amount or account

#### Scenario: Return to the original type
- **WHEN** the person switches back before changing the category
- **THEN** the original category stays selected and the conflict disappears

#### Scenario: Replace a category
- **WHEN** the selected category does not apply and amounts are visible
- **THEN** the form names the category if known and offers the compatible shortcuts, full picker and clear action together

### Requirement: Distinct native entry and edit actions

Add SHALL prioritize entry methods and identify the payer for income. Quick entry SHALL group the amount with its currency when known, put the visible payee or payer directly below the amount and show the account and common fields. Edit SHALL keep the existing record as its target. Both SHALL protect unsaved input and keep the form usable on iPhone and iPad.

#### Scenario: Choose and enter
- **WHEN** the person opens Add with history and starts quick entry
- **THEN** the methods precede history and the person can choose a category and date without opening extra details

#### Scenario: Start with the amount
- **WHEN** a person opens a blank quick entry
- **THEN** the amount has focus and the person can enter it before choosing the account

#### Scenario: Catalog access
- **WHEN** a category or counterparty is missing
- **THEN** a writer can add a suitable item without losing the draft and can find the selected category on return

#### Scenario: Edit a record
- **WHEN** a person opens Edit
- **THEN** a clean form can close immediately, a changed form protects unsaved input, and a successful edit offers no creation action

#### Scenario: Wide keyboard layout
- **WHEN** a person enters an amount on iPad
- **THEN** the keyboard leaves the type and account visible and the save bar follows the form width

#### Scenario: Change the type of a repeated record
- **WHEN** a person repeats an expense or income, changes its type and selects a valid category
- **THEN** Save applies the category to the new record of the chosen type and leaves the source record intact
