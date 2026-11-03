# motion-system Specification

## Purpose
Define the shared native motion tokens of Veyrandi, so that every custom animation reads its duration and curve from one place that follows DESIGN.md.

## Requirements

### Requirement: Native motion reads one token namespace

VeyrandiUI SHALL hold the DESIGN.md section 10 motion tokens in one namespace, and every custom animation in VeyrandiUI SHALL read its duration and curve from it. The tokens MUST equal the section 10 review values until a device check changes them in that one place.

#### Scenario: Token values

- **WHEN** a test reads the namespace
- **THEN** fast is 120 ms, short 200 ms, medium 350 ms, long 450 ms, reduced 100 ms, and stagger 18 ms
- **AND** the settle curve has the control points 0.22, 0.61, 0.36, 1 and the select bounce is 0.1

#### Scenario: A view animates

- **WHEN** the Overview daily chart reveals its columns, the Cash flow block changes mode, or the Difference card shows amounts after hidden mode
- **THEN** the animation reads a duration and a curve from the namespace and no view holds its own literal duration

### Requirement: Native shader effects
The native app SHALL use a frost reveal when amounts are shown or the app unlocks, an ink bleed when a budget goes over, a scrub lens under the finger on charts, and a scan sweep while a document is read. With Reduce Motion, frost, ink, and lens SHALL NOT play and the sweep SHALL be still. An effect SHALL NOT change layout.

#### Scenario: Reduce Motion
- **WHEN** Reduce Motion is on and the person shows hidden amounts
- **THEN** the amounts show at once without the frost
