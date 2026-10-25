## MODIFIED Requirements

### Requirement: Claude Code project automation gives feedback without restriction

The repository SHALL provide Claude Code hooks that report project context and
validation results to the agent. A hook MUST NOT deny a tool call, and MUST NOT
stop a session more than one time for the same set of findings. A hook SHALL
skip a check when its pinned tool is absent and SHALL ignore paths outside the
checkout.

#### Scenario: A session starts

- **WHEN** a Claude Code session starts in the checkout
- **THEN** the hook reports the number of active OpenSpec changes, excludes archived changes,
  and gives `./tools/openspec.sh list --json` for detailed progress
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

#### Scenario: Large active change inventory

- **WHEN** hundreds of active changes exist
- **THEN** startup reports a count without loading or listing each change's tasks
- **AND** environment warnings remain visible

### Requirement: Proportional local acceptance

Contributors MUST select local checks for the changed boundary and risk. Focused
tests SHALL be sufficient for bounded changes. Broad app changes and release
validation SHALL use the full Simulator gate. Normal CI SHALL retain its full
gate. Semantic analysis SHALL be selected for compiler, concurrency, API, module,
or build graph changes, rather than every visual edit.

#### Scenario: Change an isolated rule

- **WHEN** a change affects one shared rule without app or build graph changes
- **THEN** local acceptance runs the repository check and the relevant regression tests
- **AND** it does not require an unrelated Simulator or semantic analysis run

#### Scenario: Change shared navigation or save behavior

- **WHEN** a change affects shared app navigation, persistence, privacy, or the build graph
- **THEN** local acceptance includes the full Simulator gate and the relevant build checks
- **AND** any blocked check remains explicit in the handoff

#### Scenario: Change only agent instructions or hooks

- **WHEN** a change affects only agent guidance, skill text/discovery, or agent hooks and leaves
  application code, executable skill tools, build configuration, and shared validation scripts unchanged
- **THEN** local acceptance checks edited text and links, affected hook regression
  tests, skill integrity and discovery when affected, and strict specs for contract changes
- **AND** it does not require unrelated Swift compilation, artwork renders, or Simulator runs
- **AND** normal CI retains its full gate

## ADDED Requirements

### Requirement: Shared local Ponytail instructions

The repository SHALL provide pinned Ponytail core, review, and audit skills in
its shared skill tree with upstream licenses and integrity hashes. Both clients
SHALL reach the same skill contents through repository-local discovery paths.
The shared guide SHALL route coding tasks to the core skill without duplicating
its text. Installation SHALL NOT require user-level settings or global files.

#### Scenario: Fresh checkout skill discovery

- **WHEN** either client loads project skills from a fresh checkout
- **THEN** it can read the core, review, and audit skill frontmatter and body
- **AND** both paths resolve to the same tracked files
- **AND** skill integrity validation checks their pinned provenance and licenses
