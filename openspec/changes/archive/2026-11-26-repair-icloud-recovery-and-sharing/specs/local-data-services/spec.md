## ADDED Requirements

### Requirement: Missing cloud recovery key
When an enrolled owner loses access to the cloud recovery key, sync SHALL retain local records and pending writes. It SHALL distinguish a surviving copy from a removed copy.

#### Scenario: Cloud key returns
- **WHEN** the cloud key disappears while the data zone remains and the owner has a pending edit
- **THEN** the app reports the missing recovery key, sends no writes, and can send the edit when the key returns

### Requirement: Silent updates for shared books
The app SHALL register silent database subscriptions in both the private and shared CloudKit databases.

#### Scenario: One subscription fails
- **WHEN** registration fails for one database
- **THEN** the app still attempts registration in the other database

### Requirement: Visible shared record authors
The app SHALL identify the current share participant and resolve accepted authors visible to that participant.

#### Scenario: Owner and editor exchange records
- **WHEN** the owner and an accepted editor sync a shared book
- **THEN** each device can identify the other person's records and distinguish its own records
