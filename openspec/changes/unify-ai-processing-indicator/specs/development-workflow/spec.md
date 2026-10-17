## ADDED Requirements

### Requirement: Mockup AI runs share one processing indicator

The root HTML mockup SHALL show one processing indicator, the Thinking Orb with a named state, for every AI run: an Ask AI request, Text card analysis, receipt and file reading, and Voice listening. The indicator MUST NOT imply measured progress, MUST stay decorative for assistive technology next to a visible status text, and MUST draw its marks in the ink of the surface it sits on. The Voice listening state MUST accept a level input so that the orb follows the voice, and MUST keep one representative frame under Reduce Motion.

#### Scenario: Text card and capture runs show the orb

- **WHEN** a person starts Analyze on the Text card, or reading on a receipt or file
- **THEN** the run shows the orb in its reading state next to the status text and the Stop control
- **AND** no progress bar or other second indicator is shown
- **AND** the status text and Stop remain reachable and unchanged by animation frames

#### Scenario: Voice listening follows the voice

- **WHEN** listening starts and words arrive in the transcript
- **THEN** the disc shows the orb in its listening state
- **AND** the level rises when a word arrives and returns to rest when none arrives
- **AND** the timer, the live transcript, and Stop keep their roles

#### Scenario: One indicator per surface

- **WHEN** a sheet with a run is open over a page that also shows an indicator
- **THEN** only the indicator of the open sheet animates
- **WHEN** the run ends, is stopped, or the sheet closes
- **THEN** no indicator of that run remains

#### Scenario: Marks use the surface ink

- **WHEN** the orb draws on Paper, on a row fill, or inside the tinted Voice disc
- **THEN** its marks use the ink token of that surface (`--ink`, or `--on-tint` inside the disc)
- **AND** the ink passes the 3:1 graphics floor against that surface in light and dark appearance for every palette
- **AND** the pinned engine source and its hash are unchanged

#### Scenario: Reduce Motion and the review example are unchanged

- **WHEN** system or review Reduce Motion is on
- **THEN** every run shows one representative frame with usable status text and its control
- **WHEN** the reviewer uses the processing example
- **THEN** its nine states, two sizes, pause, and outcomes behave as before
