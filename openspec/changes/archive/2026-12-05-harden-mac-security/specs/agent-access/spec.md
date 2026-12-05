## ADDED Requirements

### Requirement: Hourly total of an edit grant

A write under an edit grant SHALL become a proposal when its entities, added to the entities that the grant committed without review in the last hour, are more than 100. A change that the person approved SHALL NOT count in that total.

#### Scenario: Edit grant passes 100 entities in one hour

- **WHEN** an agent with an edit grant committed 100 entities in the last hour and adds one more record
- **THEN** the change becomes a proposal and the book holds 100 records of that agent

#### Scenario: The hour ends

- **WHEN** one hour passed after those 100 entities and the agent adds a record
- **THEN** the book commits the change

### Requirement: The Mac app signs the grant and proposal files

The Mac app SHALL write the grant file and each proposal file with an authentication tag from a key that only the device Keychain holds. The tag SHALL cover the purpose of the file, and for a proposal its identifier. The Mac app SHALL refuse a file whose tag is wrong or absent: such a grant file SHALL give no access, and such a proposal file SHALL NOT be shown or approved. When the key is not available, agent access SHALL fail.

#### Scenario: Changed grant file

- **WHEN** another process changes the level in the grant file
- **THEN** the token of that grant is refused

#### Scenario: Unsigned grant file

- **WHEN** another process replaces the grant file with a file that has no tag
- **THEN** no token is accepted

#### Scenario: New token after a refused grant file

- **WHEN** the person makes a token while the grant file has a wrong tag
- **THEN** the new signed grant file holds only the new grant

#### Scenario: Earlier grant file

- **WHEN** another process puts back the signed grant file from before a revocation
- **THEN** the revoked token is refused

#### Scenario: Changed proposal

- **WHEN** another process changes a waiting proposal file
- **THEN** the review queue does not show or approve that proposal

#### Scenario: Copied proposal

- **WHEN** another process copies a signed proposal file under another identifier
- **THEN** the copy is refused
