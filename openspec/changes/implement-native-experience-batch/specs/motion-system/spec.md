## ADDED Requirements

### Requirement: Native shader effects
The native app SHALL use a frost reveal when amounts are shown or the app unlocks, an ink bleed when a budget goes over, a scrub lens under the finger on charts, and a scan sweep while a document is read. With Reduce Motion, frost, ink, and lens SHALL NOT play and the sweep SHALL be still. An effect SHALL NOT change layout.

#### Scenario: Reduce Motion
- **WHEN** Reduce Motion is on and the person shows hidden amounts
- **THEN** the amounts show at once without the frost
