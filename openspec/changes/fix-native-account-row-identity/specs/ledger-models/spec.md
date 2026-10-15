## ADDED Requirements
### Requirement: Hidden account routes retain distinct scoped identity
Hidden native account rows and destination context SHALL use a neutral full-book ordinal and ISO currency resolved by exact scoped account-unit identity. They SHALL hide saved names and preserve exact route, accepted money, visible original names and current amount presentation.

#### Scenario: Two same-currency accepted accounts remain distinguishable
- **WHEN** EUR500 and EUR100 accounts are hidden and the person opens Account2
- **THEN** its row and detail context identify Account2 without saved name or amount disclosure
- **AND** showing details restores its original name and100EUR while Account1 remains500EUR

#### Scenario: Retained records and invalid references do not change identity
- **WHEN** another unit is inactive or a display reference is missing or foreign
- **THEN** ordinals still derive from all accepted units and invalid references cannot select another account
- **AND** currency is not duplicated by the hidden row caption
