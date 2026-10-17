## ADDED Requirements

### Requirement: Mockup Ask AI progress line gathers what was established

The root HTML mockup SHALL show, in the second line of the Ask AI progress row, what the run has established so far, joined with " · ". The line MUST start with the number of records read, MUST add the recipient once the request was sent on a cloud route, and MUST add the number of amounts being checked while the run validates. The first line MUST stay the text of the current phase, and the Cancel control MUST stay in every phase. The device route MUST NOT show a sent part, and a scope without a claim MUST NOT show a checking part. The line MUST keep its counts in hidden mode and MUST be Russian in the Russian interface. The run MUST NOT type, reveal, or stagger its text.

#### Scenario: A cloud run gathers three parts

- **WHEN** a question runs on a cloud route and the run is in the preparing phase
- **THEN** the second line reads "Read {count}"
- **WHEN** the run is in the generating phase
- **THEN** the second line reads "Read {count} · Sent to {recipient}"
- **WHEN** the run is in the validating phase
- **THEN** the second line reads "Read {count} · Sent to {recipient} · Checking {amounts}"
- **AND** the first line is still the phase text and Cancel is present

#### Scenario: The device route and an empty scope

- **WHEN** a question runs on the device route and the run is validating
- **THEN** the second line reads "Read {count} · Checking {amounts}" without a sent part
- **WHEN** the scope holds no record, so the answer holds no claim
- **THEN** the second line has no checking part

#### Scenario: Hidden amounts and Russian

- **WHEN** amounts are hidden
- **THEN** the line keeps the counts
- **WHEN** the interface language is Russian
- **THEN** every part, including the plural of the amounts, is Russian

### Requirement: Mockup Draft tag gives way to the provenance footer

The root HTML mockup SHALL keep the Draft, not checked tag on the provisional sentences while an Ask AI run generates and validates, and MUST replace it with the provenance footer when the answer is delivered. The delivered answer MUST show its validated amounts and MUST NOT contain a Draft tag.

#### Scenario: The footer replaces the tag

- **WHEN** a run is generating or validating
- **THEN** the provisional card shows the Draft, not checked tag and no provenance footer
- **WHEN** the answer is delivered
- **THEN** no Draft tag remains and the footer reads "Checked against {count} · {route}"
- **AND** the answer shows its amounts
