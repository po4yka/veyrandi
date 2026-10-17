## ADDED Requirements

### Requirement: Mockup AI mark is the Thinking Orb

The root HTML mockup SHALL mark the AI feature with one static frame of the Thinking Orb at 20 pt, drawn in the ink of its surface, in the Ask AI toolbar button, the AI analysis row of Settings, and the On-device model row. The mark MUST be decorative next to a visible name. A data-path line MUST carry the glyph of its subject (a lock on the device route, an outward arrow on a cloud route), not an AI glyph. No sparkle glyph SHALL remain in the app layer.

#### Scenario: The toolbar and the Settings rows

- **WHEN** the Analytics screen or the Settings sheet renders
- **THEN** the Ask AI button and the AI analysis row show the orb mark next to their names
- **AND** the button keeps its accessible name "Ask AI"

#### Scenario: The data-path line follows the route

- **WHEN** an entry method sheet shows its data-path line on the device route
- **THEN** the line starts with the lock glyph
- **WHEN** the route is a cloud recipient
- **THEN** the line starts with the outward arrow glyph

#### Scenario: Without the engine

- **WHEN** the page runs where the engine is unavailable
- **THEN** the mark is an empty decorative canvas and the names stay readable
