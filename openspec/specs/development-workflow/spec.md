# development-workflow Specification

## Purpose
Define a shared development workflow that connects authorized requirements,
observable tests, implementation, and recorded validation for Veyrandi.

## Requirements

### Requirement: Specification before behavior changes

Contributors MUST define and validate an OpenSpec change before changing product
behavior or a workflow contract. The change SHALL identify scope, observable
scenarios, and checks. Simple text corrections and documentation maintenance
that leave these contracts unchanged SHALL need no separate OpenSpec change.

#### Scenario: Start a behavior change

- **WHEN** a contributor starts an authorized feature or bug fix
- **THEN** the contributor prepares proposal, delta specs, design, and tasks
- **AND** strict validation passes before production behavior is changed

#### Scenario: Correct documentation

- **WHEN** a contributor corrects wording or links without changing a contract
- **THEN** the contributor checks the edited text and links
- **AND** no separate proposal, tasks, or evidence file is required

### Requirement: Observed test-first implementation

Contributors MUST implement behavior in vertical TDD slices. Each slice SHALL
start with a test of an authorized scenario through its public boundary. The
test MUST fail for the expected missing behavior before minimal implementation
makes it pass. Refactoring SHALL preserve the green tests.

#### Scenario: Implement one scenario

- **WHEN** a contributor implements an authorized scenario
- **THEN** the contributor observes the test fail for the expected behavior
- **AND** records the red command, test, and failure reason
- **AND** writes minimal implementation and observes the same test pass
- **AND** records the green command and result

### Requirement: Truthful completion evidence

A completed behavior or workflow change MUST include a concise evidence report
of the relevant checks, observed results, and material gaps. Behavior changes
SHALL map scenarios to tests or manual checks. Documentation-only contract changes
SHALL state why production TDD is not applicable. Contributors MUST verify their
tasks before archiving. Unrun checks MUST NOT be reported as passed.

#### Scenario: Complete a setup change

- **WHEN** a change modifies only documentation and development tooling
- **THEN** evidence records the relevant checks and material gaps
- **AND** records that no production red-to-green cycle was required
- **AND** does not claim unrun application or remote checks succeeded

### Requirement: Reproducible local specification tooling

The repository SHALL provide a pinned OpenSpec development dependency and
runtime, a package lock, a project-local CLI wrapper, shared agent integrations,
and strict specification validation in the local and CI gates.

#### Scenario: Use a fresh checkout

- **WHEN** a contributor installs the pinned tools and runs npm ci
- **THEN** the local OpenSpec wrapper reports the pinned CLI version
- **AND** Claude Code and Codex reach the tracked shared skills
- **AND** the repository gate validates specs and archived task completion

### Requirement: Pre-release schema policy remains active

Contributors MUST keep the development warning and prohibition on database
migrations and backward compatibility until the first confirmed App Store
publication. General templates or skills SHALL NOT override this policy.

#### Scenario: A template recommends a migration

- **WHEN** a template suggests preserving an earlier unreleased schema or format
- **THEN** the contributor changes the current model directly without migration
- **AND** keeps the warning in README.md, AGENTS.md, and CLAUDE.md
- **AND** does not delete existing local data without authorization

### Requirement: Explicit Swift quality budgets

The repository MUST lint application, shared modules, all test layers, and the
package manifest. Production budgets SHALL be file length 400/600, type body
200/300, function body 50/80, closure body 40/60, parameter count 5/8, cyclomatic
complexity 10/15, nested types 1/2, nested functions 2/3, and tuple size 3/4.
Pairs mean warning/error thresholds; strict checks SHALL fail on either severity.
Type budgets MUST include extensions and protocols. Default parameters and
switch cases MUST count. Function/type lengths use the linter's code-line count.
Test-only overrides SHALL be file 800/1000, type 400/600, function 100/150, and
parameter count 8/10. Other budgets and safety rules SHALL remain active in tests.

#### Scenario: Type exceeds the production budget

- **WHEN** a production type has 210 code lines in a file below 400 lines
- **THEN** the strict lint command fails with a type body length violation

#### Scenario: Tests use a larger fixture budget

- **WHEN** a test type has 210 code lines and meets the other rules
- **THEN** it passes the test-specific type budget
- **AND** a production type of the same size still fails

### Requirement: Semantic analysis must have current compiler coverage

The analysis command MUST use a fresh isolated build directory and raw compiler
invocations for the app, shared modules, and all test layers. It SHALL run enabled
SwiftLint analyzer rules with strict severity, reject missing source coverage,
and retain logs. The build MUST use locked packages, strict Swift concurrency,
and warnings as errors. Analysis SHALL not install or boot a Simulator or change
source files. An unsupported command argument MUST fail before build actions.

#### Scenario: A file is absent from compiler evidence

- **WHEN** analysis evidence has no compiler invocation for a current Swift source file
- **THEN** the analysis gate fails and names the missing file

#### Scenario: An import is not required

- **WHEN** a compiled source imports an unused module
- **THEN** semantic analysis fails with an unused import finding

#### Scenario: Unknown analysis argument

- **WHEN** the analysis command receives an unsupported argument
- **THEN** it fails with usage information before invoking build tools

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

### Requirement: Project routing for HTML artifacts

Contributors MUST use the project HTML adapter for Veyrandi app screens, including
wireframes and prototypes. Approved design decisions SHALL stay fixed at every
fidelity. General reports, plans, and diagrams SHALL use the matching HTML
specialist with the source documents that own their content. The pinned upstream
skills SHALL remain unchanged.

#### Scenario: Compare a Veyrandi wireframe

- **WHEN** a contributor compares unresolved information structure for a Veyrandi screen
- **THEN** the wireframe keeps the approved visual system and simplifies content or behavior
- **AND** its native component mapping distinguishes fixed render geometry from adaptive layout

#### Scenario: Explain an implementation plan or architecture

- **WHEN** a contributor creates an HTML plan or diagram
- **THEN** the artifact preserves the source commitments or documented relationships
- **AND** proposed work remains distinct from implemented behavior and observed evidence

#### Scenario: Review widget scope at larger text

- **WHEN** a reviewer renders a small or medium widget in English or Russian at L or xxL
- **THEN** the widget keeps its period and a visible identifier of its configured space
- **AND** the small Cash flow block name is complete and readable

#### Scenario: Review Ask AI with its route off

- **WHEN** the default Ask AI page opens with AI analysis off
- **THEN** it states the unavailable route and offers Settings
- **AND** prototype notices and fixture examples stay in the review layer
- **AND** explicit review controls can still select a fixture answer or change preview

#### Scenario: Review current decisions and controls

- **WHEN** the review notes and controls render
- **THEN** accepted hero sizes and the leading space avatar cite their accepted dates
- **AND** unresolved details keep separate proposal labels
- **AND** the panel contains no undefined output

### Requirement: Financial presentation examples remain exact

HTML screen artifacts MUST use synthetic examples selected from current financial
contracts. Expected money values SHALL use exact decimal strings or independently
checked values. Binary floating-point calculations SHALL NOT establish financial
correctness. Affected failure, incomplete-data, and hidden states MUST preserve
their contract meaning.

#### Scenario: Transfer with a fee

- **WHEN** a mockup shows a same-currency transfer and a fee
- **THEN** principal moves between accounts without becoming income or expense
- **AND** account totals reconcile and expense contains the fee once

#### Scenario: Missing rate or unaccepted proposal

- **WHEN** a mockup lacks a required conversion rate or shows a plan, renewal, or AI proposal
- **THEN** a missing rate produces an incomplete combined total
- **AND** an unaccepted intention or proposal leaves the accepted balance unchanged

#### Scenario: Save fails or values are hidden

- **WHEN** a mockup represents a failed save or hidden financial presentation
- **THEN** a failed save retains the draft and does not claim a durable financial effect
- **AND** hidden presentation conceals affected amounts and derived financial cues

### Requirement: Native handoff separates design from acceptance

A screen artifact handoff MUST identify source scenarios, native components,
states, expected data, decisions, and evidence gaps. It SHALL select relevant
unit, UI, e2e, and screenshot checks by risk and identify the first TDD slice.
HTML evidence SHALL NOT prove native behavior. Decisions that require system
interaction MUST use an authorized native prototype or remain explicitly unverified.

#### Scenario: Hand off a bounded screen flow

- **WHEN** a contributor delivers an HTML flow for later native implementation
- **THEN** the handoff maps affected scenarios to proposed native checks and the first public test boundary
- **AND** it distinguishes browser observations, simulated outcomes, and unrun native checks
- **AND** an iOS design reference does not change the supported OS version

#### Scenario: A decision depends on native interaction

- **WHEN** the answer depends on VoiceOver, keyboard behavior, gestures, motion interruption, or real glass rendering
- **THEN** the contributor routes the question to the native prototype workflow within authorized scope
- **AND** browser screenshots alone do not mark that behavior accepted

### Requirement: Project metadata matches product identity
The bundle identifier and display name in `project.yml` SHALL equal `AppIdentity`, and a tool test SHALL fail when they differ. The application category SHALL be `public.app-category.finance`.

#### Scenario: Drift between project and identity
- **WHEN** `project.yml` changes its bundle identifier and `AppIdentity` does not
- **THEN** the tool test fails and names both values

#### Scenario: Category
- **WHEN** the generated Info.plist keys are read from `project.yml`
- **THEN** the application category is finance

### Requirement: Shell strings use the package catalog
Text shown by `VeyrandiUI` SHALL resolve against the package resource bundle and a string catalog with English and Russian entries, not against the host app bundle.

#### Scenario: Russian locale
- **WHEN** the home screen renders with the Russian locale
- **THEN** its title and description use the Russian catalog entries

#### Scenario: English locale
- **WHEN** the home screen renders with the English locale
- **THEN** its title and description use the English catalog entries

### Requirement: Checkout-independent Xcode project

The repository SHALL generate and verify the tracked Xcode project under one fixed checkout name, the name that CI uses, so that the result does not depend on the directory name of a clone or worktree. The project tool SHALL provide a write mode that regenerates the tracked project, and its stale-project failure SHALL name that mode.

#### Scenario: Worktree with another directory name

- **WHEN** the tracked project was generated from `project.yml` and the check runs in a checkout whose directory is not named `veyrandi`
- **THEN** the check passes

#### Scenario: Stale project

- **WHEN** the tracked project differs from the project generated from `project.yml`
- **THEN** the check fails
- **AND** the message names `python3 tools/verify-project.py --write`

#### Scenario: Regeneration from a worktree

- **WHEN** a contributor runs the write mode in a checkout with any directory name
- **THEN** the tracked project equals the project generated under the CI checkout name
- **AND** the check passes

#### Scenario: Unknown argument

- **WHEN** the project tool receives an argument other than `--write`
- **THEN** it fails with a usage message and writes nothing

### Requirement: Mockup device chrome follows one measured profile

HTML mockups that draw the iPhone 18 Pro Max SHALL use one device profile and the
iOS 27 chrome values that the visual system reference records with their sources.
A value that no source fixes SHALL be marked as an estimate and SHALL be the same
in every artifact.

#### Scenario: Live Activity island matches the device frame

- **WHEN** a reviewer opens a Live Activity board in the widget or card catalog
- **THEN** the compact island sensor gap has the width and height of the device-frame island
- **AND** the notes name the size as an estimate

#### Scenario: Device frame shows the hardware controls

- **WHEN** a mockup renders the iPhone frame
- **THEN** the frame shows the Action button, both volume buttons, the side button, and the Camera Control

#### Scenario: Status bar matches iOS 27

- **WHEN** a mockup renders the iPhone status bar
- **THEN** the time and the signal, Wi-Fi, and battery glyphs use the measured iOS 27 positions and sizes

#### Scenario: Scroll edge matches iOS 27

- **WHEN** content scrolls under the toolbar
- **THEN** the edge band ends at the toolbar bottom with a hairline and no fade

#### Scenario: Glass and tab selection match iOS 27

- **WHEN** a mockup renders glass controls in light or dark appearance
- **THEN** the glass has a defined rim and a small shadow
- **AND** in dark appearance the selected tab lens is darker than the tab bar

#### Scenario: Menu and sheet match native geometry

- **WHEN** a reviewer opens the More menu or a medium sheet
- **THEN** a button menu starts at the top of its button with 42 pt rows and leading symbols
- **AND** a row context menu opens below or above its row and does not cover it
- **AND** the medium sheet uses an 8 pt inset with 38 pt top and 54 pt bottom corners over a 20 % backdrop

### Requirement: Mockups review Liquid Glass states and fidelity

HTML mockups that draw Liquid Glass SHALL let a reviewer select the iOS 27 glass
setting and the Reduce Transparency and Increase Contrast settings from the shared
review state. The root screens SHALL offer optional glass fidelity effects that
degrade to the regular glass. The repository SHALL provide a tool that produces
native glass screenshots for comparison.

#### Scenario: Select a glass state

- **WHEN** a reviewer sets `glass` to `clear`, `tinted`, `reduced`, or `contrast` in the index or an address
- **THEN** every mockup that draws glass changes only its glass tokens to that state
- **AND** `reduced` draws opaque glass with no blur
- **AND** an invalid value keeps `regular`

#### Scenario: Press a glass control

- **WHEN** a reviewer presses a glass control with full motion
- **THEN** the control scales down slightly and brightens, then returns
- **AND** with Reduce Motion it only brightens

#### Scenario: Turn on glass fidelity effects

- **WHEN** a reviewer opens the root screens with `glassfx=on` in a Chromium browser
- **THEN** the tab bar and toolbar glass refract their edges through a displacement filter
- **AND** the rim highlight follows the pointer unless Reduce Motion is on
- **AND** a button menu morphs from its button and back when motion is full, and a row context menu keeps its scale motion

#### Scenario: Effects in another browser

- **WHEN** the browser cannot apply an SVG filter in `backdrop-filter`
- **THEN** the glass keeps the regular blur and no element loses its glass

#### Scenario: Make native glass references

- **WHEN** a contributor runs `tools/native-chrome-probe.sh`
- **THEN** a throwaway Simulator produces light, dark, and Increase Contrast screenshots of native glass chrome in `.local-output/`
- **AND** the Simulator and the build folder are deleted when the script ends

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

### Requirement: Codex project automation shares the agent hooks

The repository SHALL give Codex the same session, edit, and stop feedback as
Claude Code through one hook script. The script SHALL accept a Claude Code file
edit and a Codex `apply_patch` edit, and SHALL find the checkout root without
`CLAUDE_PROJECT_DIR`. Codex command rules MUST NOT forbid a command.

#### Scenario: Codex applies a patch to several files

- **WHEN** an `apply_patch` edit adds one Swift file and updates another
- **THEN** the hook checks each file in the patch
- **AND** it reports lint feedback for the file that has a violation

#### Scenario: Codex patches from a subdirectory

- **WHEN** the session directory is a subdirectory and the patch names a path relative to it
- **THEN** the hook checks the file at that path

#### Scenario: A checkout has no shared hook script

- **WHEN** a registered hook command runs where `tools/agent-hooks.py` is absent
- **THEN** it exits 0 without output

#### Scenario: Codex moves or deletes a file

- **WHEN** a patch moves a file to a new path or deletes a file
- **THEN** the hook checks the new path and ignores the deleted file

#### Scenario: A patch adds a migration API

- **WHEN** a patch adds a schema migration API to a Swift file
- **THEN** the hook adds the pre-release data policy reminder for that file

#### Scenario: The project directory variable is absent

- **WHEN** a hook runs without `CLAUDE_PROJECT_DIR` from a directory inside the checkout
- **THEN** it uses the Git top-level directory as the checkout root

#### Scenario: Codex runs a repository command

- **WHEN** Codex checks a Git, GitHub CLI, or repository tool command against the project rules
- **THEN** the rules allow it
||||||| parent of 7b867d8f (docs(openspec): archive fix-mockup-tab-bar-ios27)

### Requirement: Mockup tab bar follows the native iOS 27 tab bar

The root mockup tab bar SHALL match the native iOS 27 tab bar that the native
probe records: bar size and position, a capsule selection lens wider than its tab,
label weights, symbol size, vertical positions, and glass edge and fill.

#### Scenario: Selected tab

- **WHEN** a reviewer opens a root screen on the iPhone frame
- **THEN** the bar is 62 pt high and 21 pt above the bottom edge
- **AND** the tabs follow their content with equal gaps, and their frames tile the bar
- **AND** the selected tab shows a full-height capsule that fills its frame and reaches about 4.7 pt from the bar edge at the two ends
- **AND** every tab symbol uses its filled variant
- **AND** unselected labels are SF 10 Medium and the selected label is SF 10 Semibold

#### Scenario: Change and press a tab

- **WHEN** a reviewer presses a tab and then selects it with full motion
- **THEN** the capsule shows under the pressed tab and scales up slightly, then travels to the new tab
- **AND** with Reduce Motion the capsule does not scale
