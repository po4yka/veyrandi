# Spec Delta

## ADDED Requirements

### Requirement: Current-space mockup record journeys

The record mockup SHALL expose current-space session records through the same detail, Edit, row actions, Select, attachment, location and supported expense Split flows as its demo ledger. Lookups and writes MUST preserve space isolation, current authority, financial effects, hidden values and recoverable drafts. HTML evidence SHALL remain distinct from native or durable acceptance.

#### Scenario: First personal or shared record and correction

- **WHEN** a fresh personal space or an authorized shared member creates a EUR 60.00 expense in an account opened at EUR 1000.00
- **THEN** its row opens its own detail and Edit preview, with a balance of EUR 940.00
- **AND** correcting the expense to EUR 65.00 replaces its effect once and shows EUR 935.00
- **AND** duplicate opens an unsaved draft and the original list context remains reachable

#### Scenario: Select and atomic batches

- **WHEN** the member selects current-space rows and confirms a supported batch
- **THEN** the preview names the selected records and the batch changes only those records
- **AND** failure preserves the selection and changes no record, and retry applies once

#### Scenario: Evidence and location

- **WHEN** the member views, adds, replaces or removes an attachment, or selects a purchase location
- **THEN** the existing attachment/location review states remain reachable and do not change payment or amount
- **AND** missing files, denied permission and failed writes preserve the readable record and unsaved input

#### Scenario: Supported expense split and undo

- **WHEN** the member splits a EUR 60.00 expense into EUR 35.00 and EUR 25.00 and confirms
- **THEN** the account remains at EUR 940.00, category contributions total EUR 60.00, and the source evidence stays linked
- **AND** a nonzero remainder or failed save changes nothing, and confirmed undo restores the source once

#### Scenario: Isolation and changed authority

- **WHEN** a viewer or removed member attempts a mutation, or an edit loses write access before confirmation
- **THEN** no financial or evidence state changes, the draft remains recoverable, and the UI explains the access state
- **AND** a record or transfer from another space is not readable or editable through a stale route

#### Scenario: Hidden and adaptive review

- **WHEN** the reviewer hides values or uses larger EN/RU text on iPhone or iPad
- **THEN** record navigation and permitted review actions remain usable while protected values and derived signs stay hidden
- **AND** source/event regressions and representative browser renders record their observed results and native gaps
