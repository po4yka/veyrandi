## ADDED Requirements

### Requirement: Mockup shader-effect examples follow the state-bound motion contract

Design mockups that show a shader-grade effect SHALL bind each effect to one state change, keep the surface readable without the motion, and present the native Metal function in the handoff. The examples MUST remain self-contained, make no provider request or financial write, use the DESIGN.md §10 tokens, and add no gradient or decorative loop. A transient monochrome mask that adds no color and leaves with its animation is not a gradient.

#### Scenario: Review a catalog board

- **WHEN** a reviewer opens a board of the motion-effects catalog and starts its trigger
- **THEN** the effect runs once (or only while its simulated workflow is active), ends on its own, and the final frame equals the static state
- **AND** three frozen beat frames show the start, the middle, and the end without motion
- **AND** the board names its trigger, its native mechanism, its Reduce Motion equivalent, and the owner decision that accepted it

#### Scenario: Reduce Motion

- **WHEN** the review key `motion=reduced` or the system setting is on
- **THEN** the frost reveal does not play and the figures appear at once, the scan sweep is a static band, the scrub lens does not appear, and the ink bleed shows the final bar at once

#### Scenario: Root review key

- **WHEN** the root mockup address has no `shaderfx` key
- **THEN** no shader-effect example runs on any surface, the address does not name the key, and the Planning lead still shows its spent-versus-limit bar
- **WHEN** `shaderfx=on` is set
- **THEN** the frost runs on the hero, the sentence values, and the tile figures on show after hidden mode, and on the page after the app-lock lift, while the chart marks keep their fade
- **AND** the ink bleed plays once on the over part of the Planning lead bar when the main budget flips over its limit in that render, and the envelope rows update at once
- **AND** the lens appears above the axis only while a pointer is down on the Over time chart with full motion

#### Scenario: Native handoff stays separate from acceptance

- **WHEN** the handoff names `colorEffect`, `distortionEffect`, or `layerEffect` with a Metal function
- **THEN** it states the arguments, the duration token, the interruption rule, and the Reduce Motion equivalent
- **AND** it makes no claim about native timing, energy, or VoiceOver behavior
