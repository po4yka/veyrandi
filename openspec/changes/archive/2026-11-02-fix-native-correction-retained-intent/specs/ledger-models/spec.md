## ADDED Requirements

### Requirement: Correction editors preserve their exact retained intent
Account correction and record payee/note editors SHALL resolve their original retained reviewed command through the authoritative executor before Discard, Keep editing or Review current source clears it. They SHALL retain raw fields and exact command/basis when cancellation or receipt lookup is blocked. A new review after confirmed abandonment SHALL use a fresh operation identity; an accepted original receipt SHALL reconcile as Saved instead of being discarded.

#### Scenario: Discard after a failed durable correction save
- **GIVEN** an account or payee/note correction has been retained and its ledger save fails
- **WHEN** the person confirms Discard or returns to editing
- **THEN** the exact operation/digest/basis is cancelled durably before local state clears, and relaunch does not offer the discarded command for execution
- **AND** the original accepted cash and record remain unchanged; edited replacement fields use a fresh operation identity

#### Scenario: Cancellation is blocked or the original was accepted
- **WHEN** an authoritative cancellation read/write fails, or the original correction has an accepted receipt
- **THEN** failure keeps the exact reviewed command and fields available without dismissing or preparing another command
- **AND** an accepted receipt produces Saved once, while a blocked outcome cannot be claimed as Discarded

#### Scenario: Retention failure keeps review without dispatch
- **WHEN** the reviewed command cannot be retained or its acknowledgement is uncertain before confirmation
- **THEN** the editor keeps its exact candidate, offers retry of retaining that review and does not dispatch it until durable retention is confirmed
- **AND** original receipt recovery and authoritative abandonment remain the only routes that resolve a retained intent
