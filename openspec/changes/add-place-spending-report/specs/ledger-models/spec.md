## ADDED Requirements

### Requirement: Event place reference

The annotations of a ledger event SHALL carry an optional place reference. Without a place, the reference SHALL be absent. A ledger event SHALL reject a place reference from another space with `DomainValidationError.scopeMismatch`. One event SHALL name at most one place, and the place applies to all components of the event.

#### Scenario: Event at a place

- **WHEN** an expense event in a space names a place of the same space
- **THEN** the event is created and its annotations return that place reference

#### Scenario: Event without a place

- **WHEN** an event is created with default annotations
- **THEN** its place reference is absent

#### Scenario: Place of another space

- **WHEN** an event names a place reference whose space differs from the space of the event
- **THEN** event creation fails with `scopeMismatch` and no event is created

## MODIFIED Requirements

### Requirement: Accepted event annotations
The annotations of an event accepted from a reviewed draft SHALL carry the draft review note and the place of the draft associations. Report exclusion SHALL be on when the draft review sets it or when the matched classification rule action sets it. An explicit exclusion from either source wins, and no source can turn exclusion off for the other.

#### Scenario: Draft review excludes
- **WHEN** a draft review sets report exclusion and the matched rule does not
- **THEN** the accepted annotations are excluded from reports

#### Scenario: Rule excludes
- **WHEN** a draft review does not set report exclusion and the matched rule action does
- **THEN** the accepted annotations are excluded from reports

#### Scenario: Neither excludes
- **WHEN** neither the draft review nor the matched rule sets report exclusion
- **THEN** the accepted annotations are not excluded and carry the note

#### Scenario: Reviewed place
- **WHEN** a draft review names a place in its associations
- **THEN** the accepted annotations carry that place, and a review without a place gives no place
