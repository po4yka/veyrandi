## ADDED Requirements

### Requirement: Mockup Voice transcript phase has a header row and one path caption

The transcript phase of the Voice sheet of the root HTML mockup, in the entry
mode and in the question mode, SHALL show a header row above the field with the
label "Transcript" and a trailing Record again text button in the tint color
that is 44 pt tall and keeps its action. Under the field, the data-path line
MUST be the one caption, with the glyph of its subject, and the phase MUST NOT
show a Change route button.

#### Scenario: Header row and one caption in the entry mode

- **WHEN** the person stops a recording on the device route
- **THEN** a header row above the field holds the label "Transcript" and the Record again button at the right
- **AND** one data-path caption with the lock glyph follows the field, then the Saves to line, then the dock
- **AND** no Change route button is on the sheet

#### Scenario: Cloud route, hidden amounts, and Russian

- **WHEN** the route is a cloud recipient
- **THEN** the caption shows the arrow glyph and no Change route button
- **WHEN** amounts are hidden
- **THEN** the header, the caption, and the Analyze count stay
- **WHEN** the language is Russian
- **THEN** the label reads «Расшифровка» and the button reads «Записать снова»

### Requirement: Mockup Voice transcript keeps its other captions and layouts

The Saves to line MUST stay the last caption in the entry mode, and the question
mode MUST NOT show it. The Text card, hidden mode, and the Analyze count MUST
NOT change.

#### Scenario: The question mode

- **WHEN** the person stops a spoken question from the Ask AI composer
- **THEN** the same header row and the one caption show, with no Saves to line
- **AND** the dock reads Ask

#### Scenario: The Text card keeps its layout

- **WHEN** the Text card opens
- **THEN** it keeps Try an example and Change route, and it has no header row
