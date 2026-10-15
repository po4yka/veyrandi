## ADDED Requirements

### Requirement: Entry defaults hide saved account names
The native Settings boundary SHALL preserve accepted identities and local input while providing this recovery and privacy behavior.

#### Scenario: Hidden saved name does not disclose financial text
- **WHEN** amounts are hidden and the saved default account name contains an amount or direction
- **THEN** the picker shows and speaks a neutral localized account label and the original currency
- **AND** the stored reference and unsaved entry-default fields do not change

#### Scenario: Account selection requires deliberate reveal
- **WHEN** the person selects Show account details
- **THEN** the existing shell state reveals amounts across the app
- **AND** named account choices become enabled without changing the stored default
