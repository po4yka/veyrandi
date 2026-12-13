## ADDED Requirements

### Requirement: Reconnect a kept book

The app SHALL let a person connect an authorized cloud copy after deleting its local book. The connection SHALL create a fresh local store. A retired store SHALL continue to refuse writes.

#### Scenario: Connect with a new local store

- **WHEN** the person deletes the local book and keeps its cloud copy, then connects that copy with valid recovery information
- **THEN** the app opens the cloud book in a new local store
- **AND** a reference to the retired local store still refuses writes

#### Scenario: Reconnect a shared book

- **WHEN** the person removes a shared book locally and then joins with a valid new invitation
- **THEN** the app opens the shared book in a new local store
