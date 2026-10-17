## ADDED Requirements

### Requirement: Mockup Voice sheet is a stage with heard highlights

The Voice sheet of the root HTML mockup SHALL have one Start control, in the dock; its disc SHALL be a decorative stage that shows the microphone when idle and the listening orb while listening. The idle caption MUST say what to say, and the timer MUST be a small caption. While listening on the device route, the live transcript MUST mark candidate amounts and date words as heard without a card or a claim, and after Stop the docked Analyze MUST state the number of heard amounts. A cloud route MUST show the plain transcript and the plain Analyze. Hidden mode MUST keep the masked transcript without marks.

#### Scenario: One Start control and the captions

- **WHEN** the Voice sheet opens
- **THEN** the disc is not a control, the dock holds Start, and the caption under the disc says what to say
- **WHEN** listening starts
- **THEN** the disc shows the listening orb and the timer is a small caption

#### Scenario: Heard highlights on the device route

- **WHEN** words arrive on the device route
- **THEN** each amount and each date word in the live transcript is a heard mark
- **WHEN** the person stops
- **THEN** the docked Analyze reads "Analyze · {n} heard" with the number of amounts
- **WHEN** the route is a cloud recipient
- **THEN** the transcript has no marks and the dock reads Analyze

#### Scenario: Hidden amounts

- **WHEN** amounts are hidden
- **THEN** the live transcript is masked and has no marks
- **AND** the Analyze count stays
