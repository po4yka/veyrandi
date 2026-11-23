# Spec Delta

## ADDED Requirements

### Requirement: Undo of an approved occurrence

After a successful Approve of a planned occurrence, Planning SHALL show a notice with Undo. Undo SHALL delete the record that the approval created and SHALL return the occurrence to pending, in one command or not at all. Undo SHALL apply only while the record and the plan have the revisions that the approval saved.

#### Scenario: Undo an approval

- **WHEN** the person approves a due payment of EUR 40 and selects Undo in the notice
- **THEN** the record of EUR 40 is no longer in the ledger and the account balance equals its value before the approval
- **AND** the occurrence shows as pending with the same due date and amount

#### Scenario: Undo after a newer change

- **WHEN** the person edits the created record, or the plan changes, and then selects Undo
- **THEN** Undo changes nothing and reports that the payment changed

#### Scenario: Failed undo

- **WHEN** the undo command fails to save
- **THEN** the record and the approved occurrence stay as they were, and the notice reports the failure

#### Scenario: Notice surface and content

- **WHEN** the notice shows after an approval
- **THEN** it uses the same floating Liquid Glass surface as the record undo banner, with a message, Undo, and Close
- **AND** VoiceOver announces the message once

#### Scenario: Hidden mode

- **WHEN** hidden mode is on and the notice shows
- **THEN** the message contains no amount
