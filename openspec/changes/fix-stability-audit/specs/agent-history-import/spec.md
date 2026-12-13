## ADDED Requirements

### Requirement: Review an import only while its grant is valid

The app SHALL refuse approval of a waiting history import if its grant expired or was revoked. A grant that ends SHALL preserve the history the person already approved.

#### Scenario: Revoke a grant with a waiting import

- **WHEN** the person revokes the grant for a submitted import
- **THEN** the import cannot be approved
- **AND** the import adds no entries to the book

#### Scenario: Grant expires before approval

- **WHEN** the grant expires before the person approves a submitted import
- **THEN** the app refuses approval
- **AND** the import adds no entries to the book
