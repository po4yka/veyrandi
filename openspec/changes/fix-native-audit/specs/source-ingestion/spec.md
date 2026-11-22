## ADDED Requirements

### Requirement: Shared input integrity

Shared capture SHALL preserve complete amount tokens and SHALL import each message to drafts once.

#### Scenario: Shared input integrity remains correct

- **WHEN** A share ends at an amount boundary or a message is replayed after an interrupted import
- **THEN** No partial amount token is read and each retained draft appears once

### Requirement: Document capture feedback

Receipt and PDF capture SHALL report failures and partial reads, support accessible cropping and explain optional image retention.

#### Scenario: Document capture feedback remains correct

- **WHEN** A camera fails, a document exceeds the read limit, or the person uses assistive input
- **THEN** The app identifies the failure or omitted material and supplies controls for the supported crop
