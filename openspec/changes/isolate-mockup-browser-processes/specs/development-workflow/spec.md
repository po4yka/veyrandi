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

#### Scenario: independent runners share render capacity

- **WHEN** more than four adopting helper calls compete from independent processes
- **THEN** at most four calls hold a render lease and launch their owned browser processes at once
- **AND** every call retains its own profile, original output and failure

#### Scenario: waiting consumes the original browser deadline

- **WHEN** a call waits for a shared render slot
- **THEN** waiting and browser execution share the original monotonic deadline
- **AND** exhausted waiting reports an explicit capacity timeout without launching a browser

#### Scenario: render outcomes release capacity safely

- **WHEN** an owned launch succeeds, fails, times out or cannot start
- **THEN** its lease is released after owned cleanup
- **AND** unrelated profiles and processes remain untouched

#### Scenario: an unsafe lease path is present

- **WHEN** a lease directory or slot is a symlink, has a different owner or permits other users
- **THEN** the helper refuses the launch without following or modifying that path

#### Scenario: nonzero browser exit preserves printed diagnostics

- **WHEN** an owned browser exits with a nonzero status
- **THEN** the raised failure keeps its original exit status, arguments, stdout and stderr
- **AND** the standard exception traceback includes captured stderr, or explicitly states that stderr was empty; oversized printed diagnostics are bounded with an explicit omission count while the complete stderr remains on the exception
- **AND** any cleanup denial stays chained without suppressing the browser diagnostic or retrying the render
