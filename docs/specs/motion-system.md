---
paths:
  - Sources/VeyrandiUI/Motion
  - Sources/VeyrandiUI/Shaders
  - Sources/VeyrandiUI/DesignSystem/LumenEffects.metal
  - Sources/VeyrandiPresentation/LumenLight.metal
  - Sources/VeyrandiUI/DesignSystem/LumenLight.swift
  - App/NativeLightOpticsMotion.swift
---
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

### Requirement: Light in a page transition

Each page SHALL have its own light. In a push or a pop, the light of a page SHALL move with that page and SHALL NOT stay fixed to the screen. The change from the mood of a root to the neutral light of a pushed page SHALL occur with the page and not as a separate animation.

#### Scenario: Push from a root

- **WHEN** the person opens a detail page from a root that shows the mood of the month
- **THEN** the mood light leaves with the root, and the neutral light enters with the detail page

#### Scenario: Interactive pop

- **WHEN** the person drags a pushed page back and then releases it before the threshold
- **THEN** each light stays attached to its page during the drag and returns with it

#### Scenario: Reduce Motion

- **WHEN** Reduce Motion is on and the person opens or closes a pushed page
- **THEN** the light of the old page cross-fades to the light of the new page with no movement, in the reduced duration

### Requirement: Aurora loop on a pushed page and under a sheet

The aurora loop SHALL run on a pushed page under the same conditions as on a root: the page is on screen, the scene is active, Reduce Motion is off, and Low Power Mode is off. While a sheet is open above a page, the light of that page SHALL stay visible and its loop SHALL stop. The loop SHALL continue from the same frame when the sheet closes.

#### Scenario: Pushed page

- **WHEN** a detail page is on screen with Reduce Motion off and Low Power Mode off
- **THEN** its neutral aurora moves in the loop

#### Scenario: Sheet above a page

- **WHEN** the person opens a sheet above a page that shows the light
- **THEN** the aurora of the page stays visible and does not move while the sheet is open

#### Scenario: Sheet closes

- **WHEN** the sheet closes
- **THEN** the loop continues from the frame at which it stopped, with no jump

#### Scenario: Reduce Motion or Low Power Mode

- **WHEN** Reduce Motion or Low Power Mode is on and a pushed page is shown
- **THEN** the aurora is still, and no new frame is drawn for it
