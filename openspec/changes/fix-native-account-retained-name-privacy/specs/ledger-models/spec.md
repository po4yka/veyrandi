## ADDED Requirements

### Requirement: Retained Account correction names follow hidden display privacy
Account correction SHALL conceal the original saved name while amounts are hidden, including during focus alone. Display privacy SHALL preserve the raw name and exact account identity. Existing deliberate name editing, opening input and explicit Save, Cancel and failure authority SHALL remain unchanged.

Hidden opening presentation SHALL preserve the localized accessible name Opening balance without adding any financial value to that name. The mask and exact fresh typed value SHALL remain separate from the accessible purpose.

#### Scenario: Opening and focusing the hidden retained name
- **WHEN** Account correction opens with Hide amounts active and the saved name is Salary500more
- **THEN** the name field's visible and accessible value does not disclose that original saved name
- **AND** focusing the field alone does not disclose or change the saved name
- **AND** original native pixels and the full accessibility tree are captured before the privacy assertion

#### Scenario: Existing hidden correction can fail and be discarded
- **WHEN** the same account has an original opening500 and the person enters fresh400 while hidden
- **THEN** the existing single Done masks the opening without saving
- **AND** the existing explicit Save reports its known failure without a saved acknowledgement
- **AND** Cancel and Discard followed by relaunch preserve the same account, original Salary500more name and original500 opening without an unfinished intent
- **AND** no unknown-outcome or protected-device result is inferred from this known-failure scenario

### Requirement: Hidden retained-name updates preserve raw input until replacement
The shared retained-name projection SHALL reject an initial empty hidden-field update while no active replacement exists. Focus and blur SHALL preserve the retained raw name. The projection SHALL keep the original name concealed and SHALL NOT prepare or dispatch a financial command.

#### Scenario: Initial empty hidden display update
- **WHEN** a hidden retained-name field has no active replacement and sends an empty update during focus or blur
- **THEN** the projection rejects the update and the caller keeps its exact original raw name
- **AND** the same rule applies after display permission resets without erasing the current raw draft

#### Scenario: Deliberate replacement and deletion
- **WHEN** the person enters a replacement in the focused hidden field and then deletes that replacement
- **THEN** the projection accepts the exact replacement and its deliberate deletion to empty
- **AND** focus loss conceals the value without changing the raw draft
- **AND** visible edits continue to accept exact replacement and empty input without granting later hidden disclosure
