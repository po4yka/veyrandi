## ADDED Requirements

### Requirement: Claude Code project automation gives feedback without restriction

The repository SHALL provide Claude Code hooks that report project context and
validation results to the agent. A hook MUST NOT deny a tool call, and MUST NOT
stop a session more than one time for the same set of findings. A hook SHALL
skip a check when its pinned tool is absent and SHALL ignore paths outside the
checkout.

#### Scenario: A session starts

- **WHEN** a Claude Code session starts in the checkout
- **THEN** the hook reports each active OpenSpec change with its completed and
  total task counts, and excludes archived changes
- **AND** it reports whether `VEYRANDI_SIMULATOR_ID` is set

#### Scenario: The agent edits a Swift file

- **WHEN** the agent writes a Swift file in a linted source directory
- **THEN** the hook formats the file with the repository swift-format settings
- **AND** it reports remaining SwiftLint or swift-format violations to the agent

#### Scenario: The agent edits a clean Swift file

- **WHEN** the edited Swift file has no remaining violation
- **THEN** the hook returns no feedback

#### Scenario: New Swift code adds a migration API

- **WHEN** an edit adds a schema migration API such as `SchemaMigrationPlan`
- **THEN** the hook adds a reminder of the pre-release data policy
- **AND** it does not block the edit

#### Scenario: The agent edits the project specification

- **WHEN** the agent edits `project.yml`
- **THEN** the hook regenerates the Xcode project with `tools/verify-project.py --write`

#### Scenario: The agent edits an active OpenSpec change

- **WHEN** the agent edits a file in an active OpenSpec change
- **THEN** the hook reports a failed strict validation as context

#### Scenario: The agent writes an invalid property list

- **WHEN** the agent writes an invalid property list
- **THEN** the hook reports the `plutil` error

#### Scenario: The session stops with review findings

- **WHEN** the files that the session edited add snapshot recording, a skipped
  test, a `TODO` without an owner, or whitespace errors
- **THEN** the stop hook asks the agent one time to fix the findings or state
  why they are intended
- **AND** the same findings do not stop the session again

#### Scenario: Documentation and view code name the review tokens

- **WHEN** an edited Markdown or evidence file names `TODO`, `XCTSkip`, or
  `record: .all`, or a SwiftUI view uses the `.disabled(_:)` modifier
- **THEN** the stop hook reports no finding for those lines

#### Scenario: Parallel subagents edit files in one session

- **WHEN** several edit hooks for the same session run at the same time
- **THEN** the session state keeps every edited path

#### Scenario: A check tool is absent

- **WHEN** the tool for a check is not on `PATH`
- **THEN** the hook skips that check and writes no traceback

#### Scenario: The session stops without findings

- **WHEN** the session edited no file, or the edited files have no finding
- **THEN** the stop hook returns no feedback

#### Scenario: Unknown hook event

- **WHEN** the hook script receives an unknown event name
- **THEN** it exits with status 2 and prints usage without hook output
