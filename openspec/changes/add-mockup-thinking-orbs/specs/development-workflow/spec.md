## ADDED Requirements

### Requirement: Mockup processing uses the reference library within an offline workflow

The root HTML mockup SHALL use a pinned, licensed Libraries.dev Thinking Orbs
engine for an explicit offline Ask AI processing example. It MUST remain
self-contained, make no provider request or financial write, and identify the
existing VeyrandiUI orb as the later native implementation.

#### Scenario: Start and finish the example

- **WHEN** a reviewer starts processing and selects completion, failure, or Cancel
- **THEN** a localized status and decorative orb appear during processing
- **AND** the selected outcome immediately replaces the orb without a ledger change
- **AND** Cancel is a separate accessible control

#### Scenario: Review the patterns

- **WHEN** a reviewer selects any of nine states or either size outside the app surface
- **THEN** the active example uses the selected 20 or 64 px upstream preset
- **AND** unsupported state or size input does not reach the engine
- **AND** Difference card and widget placeholders remain static

#### Scenario: Motion is unavailable or hidden

- **WHEN** the example is paused, obscured, offscreen, removed, or the document is hidden
- **THEN** it has no scheduled animation frames and resumes without elapsed catch-up
- **WHEN** system or review Reduce Motion is enabled
- **THEN** one representative frame remains with usable text and Cancel

#### Scenario: Inspect appearance and text

- **WHEN** the reviewer selects light or dark appearance, English or Russian, and larger text
- **THEN** monochrome marks remain visible, text wraps, and Cancel remains reachable
- **AND** animation frames do not update the status text or accessibility focus
