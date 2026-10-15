## ADDED Requirements

### Requirement: Browser checks own their profiles and process lifetime

Each headless mockup browser launch SHALL use a distinct temporary user-data directory and skip first-run and default-browser prompts. The test helper MUST own a separate process group, reap its process and stop its descendants on timeout or failure. It MUST NOT attach to or terminate a personal or unrelated browser. Existing layout assertions and time limits SHALL remain unchanged; failures SHALL propagate without retry.

#### Scenario: concurrent render launches have separate profiles

- **WHEN** two mockup browser checks run at the same time
- **THEN** each has a different owned user-data directory and independent process group
- **AND** each receives its own output

#### Scenario: a browser launch times out

- **WHEN** the existing time limit expires while browser descendants remain alive
- **THEN** the helper terminates only its owned group and reaps the process
- **AND** the original timeout remains a failed test without retry

#### Scenario: shared single-page rendering uses the same ownership contract

- **WHEN** a mockup uses the shared single-page, batch or device-chrome render helper
- **THEN** the helper applies the owned profile and lifetime contract

#### Scenario: operating system rejects group cleanup
- **WHEN** the operating system rejects the owned process-group signal
- **THEN** the helper still terminates and reaps its directly owned launcher when permitted, and closes its pipe handles
- **AND** cleanup denial remains an explicit failure; an original timeout or nonzero browser exit is preserved with the cleanup failure as its cause, without reporting successful descendant cleanup
