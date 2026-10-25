## MODIFIED Requirements

### Requirement: Claude Code project automation gives feedback without restriction

The repository SHALL provide shared agent hooks for project context, edit-path
tracking, migration reminders, and stop feedback. A hook MUST NOT deny a tool
call or stop a session more than once for the same finding set. Edit hooks SHALL
NOT format files, generate projects, or run validation commands. Contributors
SHALL run selected checks after a related edit batch under local acceptance.
Paths outside the checkout SHALL be ignored.

#### Scenario: A session starts

- **WHEN** a Claude Code session starts in the checkout
- **THEN** the hook reports the number of active OpenSpec changes, excludes archived changes,
  and gives `./tools/openspec.sh list --json` for detailed progress
- **AND** it reports whether `VEYRANDI_SIMULATOR_ID` is set

#### Scenario: The agent edits a Swift file

- **WHEN** the agent writes a Swift file in a linted source directory
- **THEN** the hook records its path without formatting or linting it
- **AND** selected Swift checks run after the related edit batch

#### Scenario: The agent edits a clean Swift file

- **WHEN** an edited Swift file needs no migration reminder
- **THEN** the hook records its path and returns no validation feedback

#### Scenario: New Swift code adds a migration API

- **WHEN** an edit adds a schema migration API such as `SchemaMigrationPlan`
- **THEN** the hook adds a reminder of the pre-release data policy
- **AND** it does not block the edit

#### Scenario: The agent edits the project specification

- **WHEN** the agent edits `project.yml`
- **THEN** the hook records the path without regenerating the project
- **AND** the agent runs `tools/verify-project.py --write` after the graph edit batch

#### Scenario: The agent edits an active OpenSpec change

- **WHEN** the agent edits a file in an active change
- **THEN** the hook records its path without validating incomplete artifacts
- **AND** strict validation runs on the completed artifact batch before production behavior changes

#### Scenario: The agent writes an invalid property list

- **WHEN** a property list is edited
- **THEN** the hook records its path without running `plutil`
- **AND** the selected batch checks validate the affected property list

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

- **WHEN** a validator is absent from PATH
- **THEN** edit tracking still works without starting that validator or writing a traceback
- **AND** required explicit validation reports its missing-tool limit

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

#### Scenario: A related edit batch is written

- **WHEN** the agent edits Swift, project, OpenSpec, skill, workflow, or plist files
- **THEN** paths are recorded without rewriting source or starting validators
- **AND** the agent selects checks after the batch rather than after each file edit

### Requirement: Codex project automation shares the agent hooks

The repository SHALL give Codex the same session, edit, and stop feedback as
Claude Code through one hook script. The script SHALL accept a Claude Code file
edit and a Codex `apply_patch` edit, and SHALL find the checkout root without
`CLAUDE_PROJECT_DIR`. Codex command rules MUST NOT forbid a command.

#### Scenario: Codex applies a patch to several files

- **WHEN** an `apply_patch` edit adds one Swift file and updates another
- **THEN** the hook records each file in the patch without starting validators
- **AND** Stop review can inspect every recorded file

#### Scenario: Codex patches from a subdirectory

- **WHEN** the session directory is a subdirectory and the patch names a path relative to it
- **THEN** the hook records the file at that path

#### Scenario: A checkout has no shared hook script

- **WHEN** a registered hook command runs where `tools/agent-hooks.py` is absent
- **THEN** it exits 0 without output

#### Scenario: Codex moves or deletes a file

- **WHEN** a patch moves a file to a new path or deletes a file
- **THEN** the hook records the new path and ignores the deleted file

#### Scenario: A patch adds a migration API

- **WHEN** a patch adds a schema migration API to a Swift file
- **THEN** the hook adds the pre-release data policy reminder for that file

#### Scenario: The project directory variable is absent

- **WHEN** a hook runs without `CLAUDE_PROJECT_DIR` from a directory inside the checkout
- **THEN** it uses the Git top-level directory as the checkout root

#### Scenario: Codex runs a repository command

- **WHEN** Codex checks a Git, GitHub CLI, or repository tool command against the project rules
- **THEN** the rules allow it


### Requirement: Observed test-first implementation

Contributors MUST implement behavior in vertical TDD slices. Each slice SHALL
start with a test of an authorized scenario through its public boundary. The
test MUST fail for the expected missing behavior before minimal implementation
makes it pass. Refactoring SHALL preserve meaningful behavior coverage and passing checks;
redundant tests MAY be removed when their useful behavior has retained coverage.

#### Scenario: Implement one scenario

- **WHEN** a contributor implements an authorized scenario
- **THEN** the contributor observes the test fail for the expected behavior
- **AND** records the red command, test, and failure reason
- **AND** writes minimal implementation and observes the same test pass
- **AND** records the green command and result

### Requirement: Proportional local acceptance

Contributors MUST select local checks for the changed boundary and risk. Focused
tests SHALL be sufficient for bounded changes. Broad app changes and release
validation SHALL use the full Simulator gate. Normal CI SHALL retain its full
gate. Semantic analysis SHALL be selected when semantic rules, compiler diagnostics,
concurrency/lifetime behavior, or module/build graph changes need compiler evidence,
rather than for every visual or API edit.

#### Scenario: Change an isolated rule

- **WHEN** a change affects one shared rule without app or build graph changes
- **THEN** local acceptance runs the relevant regression tests and affected static checks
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

#### Scenario: Reuse a successful result

- **WHEN** a check passed and its relevant source, test, configuration, toolchain,
  dependency and environment inputs have not changed
- **THEN** the result is reused across unrelated edits
- **AND** broader checks run only for changed impact, new failures, or a required gate

#### Scenario: Build evidence and local iteration

- **WHEN** a selected test or analysis action already compiles the affected products
- **THEN** a separate unsigned build is not required for the same compilation claim
- **AND** ordinary local builds reuse products without routine cleaning
- **AND** fresh semantic compiler-log builds and full CI requirements remain intact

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

### Requirement: Tests cover a demonstrated behavior gap

Before adding or extending a test, contributors MUST identify a concrete behavior
or regression that existing coverage does not adequately protect. Contributors
SHALL prefer extending a relevant test. The same rule SHALL apply to temporary
assertions and smoke scripts. Scaffolding SHALL be proportional; production
abstractions SHALL NOT be added solely to test trivial wiring.

#### Scenario: Existing coverage protects the behavior

- **WHEN** an existing test adequately protects the requested behavior
- **THEN** the contributor reuses that coverage without adding a duplicate test,
  temporary assertion, or smoke script

#### Scenario: A regression needs coverage

- **WHEN** a concrete regression is not adequately covered
- **THEN** the contributor extends a relevant test where practical
- **AND** checks the application or public tool result against an independent expectation
- **AND** uses test doubles only at necessary boundaries, not as the behavior under test

#### Scenario: Remove a redundant or structural test

- **WHEN** a test duplicates coverage or checks incidental implementation structure
- **THEN** the contributor identifies the retained behavior coverage before removing it
- **AND** preserves meaningful failure, boundary, privacy, and security checks
- **AND** retains source checks for explicit architecture or security contracts

### Requirement: Failed validation retains its first diagnostic result

The repository gate SHALL report a failed token-matrix result without evaluating
the failed page a second time solely to print diagnostics. Failure SHALL still
stop later gate stages and preserve the first failure output.

#### Scenario: Token matrix fails

- **WHEN** a page fails its token-matrix gate
- **THEN** the gate reports that first run's failure diagnostics and exits nonzero
- **AND** the page is evaluated once and later Swift tests do not start
