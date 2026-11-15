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

Contributors MUST implement authorized behavior in bounded slices and select
coverage under docs/testing.md. Adequate existing tests SHALL be reused.
Test-first work MAY be selected for an uncovered behavior or regression, or
requested by the user; it SHALL NOT be a prerequisite for every edit.
Refactoring SHALL preserve meaningful coverage and passing relevant checks.

#### Scenario: Implement one scenario

- **WHEN** a contributor implements an authorized scenario
- **THEN** the contributor checks existing coverage and makes the smallest complete change
- **AND** adds or extends a test only for a concrete behavior gap
- **AND** runs selected checks and reports observed results and material gaps

#### Scenario: Select test-first work

- **WHEN** test-first work is useful for the uncovered behavior or explicitly requested
- **THEN** the contributor observes the expected behavior failure before the fix
- **AND** records the actual red and green results without inventing a failure cycle

### Requirement: Truthful completion evidence

A completed behavior or workflow change MUST include a concise evidence report
of the relevant checks, observed results, and material gaps. Behavior changes
SHALL map scenarios to tests or manual checks. Evidence SHALL describe the checks actually selected; red/green records
SHALL be required only for selected test-first work. Contributors MUST verify their
tasks before archiving. Unrun checks MUST NOT be reported as passed.

#### Scenario: Complete a setup change

- **WHEN** a change modifies only documentation and development tooling
- **THEN** evidence records the relevant checks and material gaps
- **AND** records no artificial test-first or application validation requirement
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
validation SHALL use the full Simulator gate. Related edits SHALL be batched;
checks SHALL stop after the selected acceptance is satisfied, unless relevant
inputs change, a failure remains unresolved, or a required gate demands more. Normal CI SHALL retain its full
gate. Semantic analysis SHALL be selected when semantic rules, compiler diagnostics,
concurrency/lifetime behavior, or module/build graph changes need compiler evidence,
rather than for every visual or API edit.

#### Scenario: Change an isolated rule

- **WHEN** a change affects one shared rule without app or build graph changes
- **THEN** local acceptance runs the relevant regression tests and affected static checks
- **AND** it does not require an unrelated Simulator or semantic analysis run

#### Scenario: Change shared navigation or save behavior

- **WHEN** a change has broad impact across shared navigation, persistence, privacy, or the build graph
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

#### Scenario: Correct a wage-equivalent source

- **WHEN** net pay changes from EUR 3200.00 to EUR 6400.00 for 160 paid hours
- **THEN** a EUR 1600.00 purchase shows 40 work hours and a 0.25 pay multiple (25 percent) consistently in its card, detail, bar, and accessible text
- **AND** missing or nonpositive pay is unavailable, and hidden mode conceals derived values

#### Scenario: Cancel or reject a profile replacement

- **WHEN** a user opens replacement of an active API profile and cancels or submits an invalid replacement
- **THEN** the previous profile and route remain active without exposing its credential
- **AND** a valid confirmed replacement changes the profile once

#### Scenario: Search current and historical records

- **WHEN** a user searches a saved note, payee, tag, category, original currency amount, or either transfer amount with a date filter
- **THEN** matching accessible records from the selected date scope appear and open their details
- **AND** hidden mode disables amount matching, and unrelated spaces remain excluded

### Requirement: Native handoff separates design from acceptance

A screen artifact handoff MUST identify source scenarios, native components,
states, expected data, decisions, and evidence gaps. It SHALL select relevant
unit, UI, e2e, and screenshot checks by risk and identify a bounded implementation slice.
HTML evidence SHALL NOT prove native behavior. Decisions that require system
interaction MUST use an authorized native prototype or remain explicitly unverified.

#### Scenario: Hand off a bounded screen flow

- **WHEN** a contributor delivers an HTML flow for later native implementation
- **THEN** the handoff maps affected scenarios to proposed native checks and the relevant public behavior boundary
- **AND** it distinguishes browser observations, simulated outcomes, and unrun native checks
- **AND** an iOS design reference does not change the supported OS version

#### Scenario: A decision depends on native interaction

- **WHEN** the answer depends on VoiceOver, keyboard behavior, gestures, motion interruption, or real glass rendering
- **THEN** the contributor routes the question to the native prototype workflow within authorized scope
- **AND** browser screenshots alone do not mark that behavior accepted

#### Scenario: Review Capital targets and savings goal scope

- **WHEN** a reviewer uses Capital history and range controls at compact and iPad widths
- **THEN** displayed hit regions are at least 44 points in both dimensions, with a list alternative for dense charts
- **AND** the card catalog identifies savings goals as planned scope while undecided layouts remain proposals
- **AND** the handoff records browser evidence separately from unrun native checks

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

#### Scenario: Native command and field labels in Russian
- **WHEN** the interface resolves any listed literal key in Russian
- **THEN** the package catalog SHALL return its exact Russian value

| English source key | Russian value |
| --- | --- |
| English | Английский |
| Russian | Русский |
| Check again | Проверить ещё раз |
| Question | Вопрос |
| Check save status | Проверить статус сохранения |
| Close | Закрыть |
| Save file | Сохранить файл |
| Retry original export | Повторить исходный экспорт |
| From date | Начальная дата |
| Choose actual record | Выбрать фактическую операцию |

#### Scenario: Native command and field labels in English
- **WHEN** the interface resolves any key in the preceding table in English
- **THEN** its value SHALL equal its English source key
- **AND** existing catalog entries, including Data, Select and Done, SHALL keep their values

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

### Requirement: Shared local Ponytail instructions

The repository SHALL provide pinned Ponytail core, review, and audit skills in
its shared skill tree with upstream licenses and integrity hashes. Both clients
SHALL reach the same skill contents through repository-local discovery paths.
The shared guide SHALL route coding tasks to the core skill without duplicating
its text. Installation SHALL NOT require user-level settings or global files. Local
adaptations SHALL retain upstream attribution and route test selection,
validation and stopping to docs/testing.md instead of adding a second policy.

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

### Requirement: Proportional investigation and execution

Contributors SHALL start investigation at the affected boundary, reuse findings
while their relevant inputs remain unchanged, and bound retrieved output.
Investigation SHALL expand when a missing fact can change correctness, impact,
or completion. Authorized delegation SHALL use independent substantial tasks.
The requested outcome and selected acceptance SHALL determine when work stops.

#### Scenario: Reuse loaded guidance and findings

- **WHEN** relevant instructions and source findings are already available and their inputs are unchanged
- **THEN** the contributor reuses them instead of repeating inventories or file reads
- **AND** refreshes missing or stale context and checks workspace identity after a handoff or directory change

#### Scenario: Retrieve a large source or log

- **WHEN** investigation needs a fact from a large file or command result
- **THEN** the contributor selects matching paths or lines and reads the relevant range
- **AND** retains full diagnostic logs separately while reporting the useful result
- **AND** narrows a truncated query rather than repeating the same wide dump

#### Scenario: Select parallel work

- **WHEN** delegation is authorized and independent substantial work can proceed concurrently
- **THEN** each worker receives a distinct boundary and file responsibility
- **AND** the parent uses its findings without repeating the investigation unless inputs changed, evidence is missing, or findings conflict
- **AND** the parent still reviews the combined change and selected validation

#### Scenario: Complete a small task

- **WHEN** the requested outcome is bounded and its uncertainty is resolved
- **THEN** the contributor implements directly without extra planning or review rounds
- **AND** stops when the outcome and selected checks are complete
- **AND** requested reviews, material risks and required gates still receive their relevant checks

### Requirement: Publication uses a complete authorized batch

Logical commits and checkpoints SHALL stay local unless publication is requested.
A task with publication authority SHALL publish one complete reviewable batch
after appropriate local checks through one branch owner. Subagents SHALL NOT
push independently. Review fixes SHALL be batched before another publication.
Earlier authorized publication MAY serve a concrete collaboration or remote-only
validation need. A commit, worker completion or session end SHALL NOT imply push
authority. Contributors SHALL NOT use blanket CI-skip markers or rewrite shared
history to reduce CI runs.

#### Scenario: Complete a local task

- **WHEN** the task does not request publication
- **THEN** commits and changes remain local after selected checks

#### Scenario: Publish a requested batch

- **WHEN** the agreed scope and selected local checks are complete and publication is authorized
- **THEN** one branch owner pushes the complete batch once
- **AND** later actionable review findings are addressed together before another push

#### Scenario: Validate remotely before completion

- **WHEN** authorized collaboration or genuinely remote-only validation needs an earlier revision
- **THEN** the owner states that reason and publishes the needed checkpoint
- **AND** avoids unchanged reruns unless a concrete failure, new input or required gate justifies them

### Requirement: CI selects current validation without duplicate iteration

Apple CI SHALL validate ready pull requests to main, main pushes and explicit
manual requests with the existing full source, Release, semantic and native
acceptance jobs. Heavy draft-PR jobs SHALL be skipped; ready_for_review SHALL
trigger normal validation. Full-scope nightly semantic coverage SHALL remain separate from
changed-scope PR/main validation. Security's daily changing-advisory scan SHALL remain.
Named required-check results SHALL NOT be left pending by top-level path filters.
Superseded validation SHALL cancel only within the same workflow/ref and
purpose. Manual and scheduled full-scope runs SHALL share a group; changed-scope
validation and explicit recording SHALL each have separate groups.

#### Scenario: Iterate on a draft PR

- **WHEN** a draft PR to main opens or changes
- **THEN** named Apple jobs skip without running on the private Mac
- **AND** making it ready triggers the full normal jobs with their existing trust restrictions

#### Scenario: Validate the final revision

- **WHEN** a ready same-repository non-bot PR changes or main receives a push
- **THEN** normal Apple and Security acceptance remains available without path filtering
- **AND** Release exclusions and the exact native result union remain required workflow checks

#### Scenario: Supersede a normal validation

- **WHEN** newer validation targets the same workflow, ref and purpose
- **THEN** it cancels the equivalent earlier run, including manual/scheduled full-scope duplicates
- **AND** it does not cancel another ref, workflow or validation/recording purpose

#### Scenario: Scan changing security inputs

- **WHEN** the daily Security schedule runs on an unchanged revision
- **THEN** dependency advisories and the existing history/workflow checks still run

### Requirement: Private repository CI

The private repository SHALL run the full Apple CI gate on a ARM64
Mac runner that the maintainer registers for this repository only. The job MUST
NOT run automatically for pull requests from forks or dependency bots; a
maintainer MAY run a reviewed bot branch by manual dispatch. The job MUST remove its own Simulator and
Simulators left by interrupted runs. Workflows MUST use only features that the
repository plan provides; they MUST NOT depend on code scanning, the dependency
review action, or GitHub secret scanning. A pinned scanner MUST check the full
Git history for committed secrets in CI and in the repository check.

#### Scenario: A maintainer pushes to main

- **WHEN** a commit reaches `main` or a same-repository pull request
- **THEN** Apple CI runs on the runner labeled `xcode-27`
- **AND** it verifies Xcode 27.0 (`27A266a`) and SDK 27.0 before validation

#### Scenario: A fork submits a pull request

- **WHEN** a pull request comes from a fork
- **THEN** Apple CI skips the job and no fork code runs on the Mac

#### Scenario: A dependency bot opens a pull request

- **WHEN** Dependabot or Renovate opens a pull request
- **THEN** Apple CI skips the job
- **AND** a maintainer can run the reviewed branch with `workflow_dispatch`

#### Scenario: A previous run was interrupted

- **WHEN** the runner has a Simulator named with the CI prefix before a run
- **THEN** the job deletes it before it creates its own Simulator
- **AND** it deletes its own Simulator after the run

#### Scenario: A secret is committed

- **WHEN** Git history contains a credential that the scanner rules detect
- **THEN** the Security secret scan and the repository check fail
- **AND** the report redacts the secret value

#### Scenario: A file digest resembles a key

- **WHEN** `skills-lock.json` contains a SHA-256 file digest
- **THEN** the secret scan accepts the digest
- **AND** the same value in another file is still reported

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

### Requirement: Mockup Ask AI answers state their provenance

The root HTML mockup SHALL end every Ask AI answer that holds a claim with one provenance line that names the number of records the claims were checked against, states when a claim was corrected, and names the route that answered. The line MUST be a status for assistive technology, MUST sit after the claims and before the Details control, and MUST keep its counts in hidden mode. Its checkmark MUST draw once when the answer first appears and stay static on later renders and under Reduce Motion. Rendering MUST NOT change the answer data or the retained history result.

#### Scenario: Presentation preserves the retained answer

- **WHEN** an answer is rendered, hidden, shown in another language, or restored from history
- **THEN** its retained result is unchanged
- **AND** rendering the same answer again keeps the provenance check static

#### Scenario: A checked answer on the device route

- **WHEN** a question completes on the device route with claims that pass the check
- **THEN** the footer reads "Checked against {count} · On this iPhone"
- **AND** the checkmark draws once, and a later render of the same answer shows it static

#### Scenario: A corrected answer on a cloud route

- **WHEN** a claim is corrected from the records and the route is a cloud recipient
- **THEN** the footer reads "Checked and corrected against {count} · {recipient}"

#### Scenario: No claim, hidden amounts, and Russian

- **WHEN** the scope holds no records or every claim is withheld
- **THEN** no footer is shown
- **WHEN** amounts are hidden
- **THEN** the footer keeps the count and the route
- **WHEN** the interface language is Russian
- **THEN** the footer and its count are Russian

### Requirement: Mockup Ask AI composer takes a spoken question

The Ask AI composer of the root HTML mockup SHALL have a microphone button before the send arrow, with the accessible name "Ask by voice" and a 44 pt target. The button MUST open the Voice sheet in a question mode: the title reads "Ask by voice", the stage, Start and Stop, the heard marks of the device route, and the transcript field are the same as in Voice, and the docked action after Stop reads "Ask". The sheet MUST show no "Saves to" line and MUST NOT create an AI draft review or a record. The Ask action MUST close the sheet and start the question through the one entry of a typed question, so the cloud route opens the Review request and the device route runs. The microphone MUST follow the availability rules of the Voice method, and the Off route MUST hide it together with the composer. Hidden mode MUST keep the masked transcript, and the question bubble MUST NOT show a spoken amount.

#### Scenario: The microphone in the composer

- **WHEN** the Ask AI page shows its composer on a route that is not Off
- **THEN** a button named "Ask by voice" sits before the send arrow
- **WHEN** the route is Off
- **THEN** the page shows no composer and no microphone

#### Scenario: A spoken question on the device route

- **WHEN** the person taps the microphone, starts, and stops
- **THEN** the sheet is titled "Ask by voice", shows the transcript field, shows no "Saves to" line, and the docked action reads "Ask"
- **WHEN** the person taps Ask
- **THEN** the sheet closes, the question bubble holds the transcript, and the run reaches its answer

#### Scenario: A spoken question on a cloud route

- **WHEN** the person taps Ask on a cloud route that needs a review
- **THEN** the Review request opens with the spoken question and nothing is sent before Send

#### Scenario: Voice is not available

- **WHEN** microphone access is denied
- **THEN** the microphone opens the existing explanation with its fixes, and the fix "Type instead" returns to the composer

#### Scenario: Hidden amounts

- **WHEN** amounts are hidden and the question holds a digit
- **THEN** the transcript is masked and the question bubble reads "Amounts are hidden"

### Requirement: Mockup shader-effect examples follow the state-bound motion contract

Design mockups that show a shader-grade effect SHALL bind each effect to one state change, keep the surface readable without the motion, and present the native Metal function in the handoff. The examples MUST remain self-contained, make no provider request or financial write, use the DESIGN.md §10 tokens, and add no gradient or decorative loop. A transient monochrome mask that adds no color and leaves with its animation is not a gradient.

#### Scenario: Review a catalog board

- **WHEN** a reviewer opens a board of the motion-effects catalog and starts its trigger
- **THEN** the effect runs once (or only while its simulated workflow is active), ends on its own, and the final frame equals the static state
- **AND** three frozen beat frames show the start, the middle, and the end without motion
- **AND** the board names its trigger, its native mechanism, its Reduce Motion equivalent, and the owner decision that accepted it

#### Scenario: Reduce Motion

- **WHEN** the review key `motion=reduced` or the system setting is on
- **THEN** the frost reveal does not play and the figures appear at once, the scan sweep is a static band, the scrub lens does not appear, and the ink bleed shows the final bar at once

#### Scenario: Root review key

- **WHEN** the root mockup address has no `shaderfx` key
- **THEN** no shader-effect example runs on any surface, the address does not name the key, and the Planning lead still shows its spent-versus-limit bar
- **WHEN** `shaderfx=on` is set
- **THEN** the frost runs on the hero, the sentence values, and the tile figures on show after hidden mode, and on the page after the app-lock lift, while the chart marks keep their fade
- **AND** the ink bleed plays once on the over part of the Planning lead bar when the main budget flips over its limit in that render, and the envelope rows update at once
- **AND** the lens appears above the axis only while a pointer is down on the Over time chart with full motion

#### Scenario: Native handoff stays separate from acceptance

- **WHEN** the handoff names `colorEffect`, `distortionEffect`, or `layerEffect` with a Metal function
- **THEN** it states the arguments, the duration token, the interruption rule, and the Reduce Motion equivalent
- **AND** it makes no claim about native timing, energy, or VoiceOver behavior

### Requirement: Mockup processing uses the reference library within an offline workflow

The root HTML mockup SHALL use a pinned, licensed Libraries.dev Thinking Orbs
engine for an explicit offline Ask AI processing example. It MUST remain
self-contained, make no provider request or financial write, and identify the
existing VeyrandiUI orb as the later native implementation.

#### Scenario: Start and finish the example

- **WHEN** a reviewer starts processing and selects completion, failure, or Cancel
- **THEN** a localized status and decorative orb appear during processing
- **AND** the selected outcome immediately replaces the orb without a ledger change
- **AND** Cancel is a separate accessible control

#### Scenario: Review the patterns

- **WHEN** a reviewer selects any of nine states or either size outside the app surface
- **THEN** the active example uses the selected 20 or 64 px upstream preset
- **AND** unsupported state or size input does not reach the engine
- **AND** Difference card and widget placeholders remain static

#### Scenario: Motion is unavailable or hidden

- **WHEN** the example is paused, obscured, offscreen, removed, or the document is hidden
- **THEN** it has no scheduled animation frames and resumes without elapsed catch-up
- **WHEN** system or review Reduce Motion is enabled
- **THEN** one representative frame remains with usable text and Cancel

#### Scenario: Inspect appearance and text

- **WHEN** the reviewer selects light or dark appearance, English or Russian, and larger text
- **THEN** monochrome marks remain visible, text wraps, and Cancel remains reachable
- **AND** animation frames do not update the status text or accessibility focus

### Requirement: Artwork checkouts preserve verifiable source assets

The repository SHALL store graphics and artwork download bundles as Git LFS objects.
Review HTML SHALL reference repository image files instead of embedding their base64
payloads. Metadata and generators SHALL remain readable Git text. Setup and Apple CI
SHALL hydrate required files before validation, and validation SHALL reject unresolved
pointers, missing files, incorrect attributes, or content that differs from staged objects.
The initial storage conversion SHALL preserve image and archive bytes and existing
Git history. An explicitly authorized subsequent history transfer SHALL preserve
payload bytes, back up original refs, and update only inventoried remote refs with
atomic explicit leases. Existing uncommitted work SHALL remain intact.

#### Scenario: Add or update artwork

- **WHEN** a contributor stages a graphics file or an artwork ZIP bundle
- **THEN** Git stores a canonical LFS pointer and the checkout retains the original bytes
- **AND** ordinary metadata remains Git text

#### Scenario: Open a hydrated gallery

- **WHEN** a contributor opens a review gallery after LFS hydration
- **THEN** its images, previews, and downloads resolve to repository files
- **AND** the gallery does not duplicate image bytes as base64

#### Scenario: Payload is missing or damaged

- **WHEN** checkout hydration is incomplete or a staged asset has different local bytes
- **THEN** the local validation command fails with a path and recovery instructions

#### Scenario: Prepare a full history transfer

- **WHEN** the current tree moves to LFS
- **THEN** existing commit IDs remain unchanged
- **AND** the separate history plan identifies backups, ref scope, quota checks, validation,
  and worktree recovery before any authorized rewrite or force push

#### Scenario: Execute an authorized history transfer

- **WHEN** the owner authorizes publishing the conversion and rewriting history
- **THEN** the current-tree integration passes the repository gate before publication
- **AND** a separate clone transfers historical media and embedded artwork HTML to LFS
- **AND** decoded payloads match original Git blobs and current galleries remain Git text
- **AND** a fresh remote clone hydrates successfully after the atomic ref update
- **AND** an unexpected remote ref change prevents publication instead of overwriting it

### Requirement: Mockup document runs show the scan sweep

The root HTML mockup SHALL show the scan sweep for a document recognition run (a receipt, a photo, a bank file) and the Thinking Orb for a text or voice run. The sweep MUST be one hard-edged band that crosses the document only while the run phase is active, with a readable localized status and a Stop control, and it MUST stand still with Reduce Motion.

#### Scenario: A document run

- **WHEN** a receipt or a file run starts
- **THEN** the sheet shows the document with the band, the status names the run, and Stop is a separate control
- **AND** no orb canvas is in the sheet

#### Scenario: The run ends

- **WHEN** the result, a failure, or Stop replaces the run phase
- **THEN** the band is gone with the next render and no band animation keeps running

#### Scenario: Reduce Motion

- **WHEN** the review key `motion=reduced` or the system setting is on
- **THEN** the band stands at 40 percent of the document height and no animation starts

#### Scenario: Text and voice keep the orb

- **WHEN** a Text card run or a Voice capture runs
- **THEN** the orb canvas is shown as before and no band exists

#### Scenario: Shared processing motion tokens

- **WHEN** a document run starts with the default processing tokens
- **THEN** its band repeats with a 1200 ms cycle and a linear curve
- **AND** the duration and curve come from `--mo-scan-cycle` and `--mo-ease-scan` through the shared motion readers, with no duration or curve literal in the mount
- **WHEN** a browser check changes these CSS token values before the run
- **THEN** the real band animation uses the changed values, and Stop still cancels it

### Requirement: Mockup AI mark is the Thinking Orb

The root HTML mockup SHALL mark the AI feature with one static frame of the Thinking Orb at 20 pt, drawn in the ink of its surface, in the Ask AI toolbar button, the AI analysis row of Settings, and the On-device model row. The mark MUST be decorative next to a visible name. A data-path line MUST carry the glyph of its subject (a lock on the device route, an outward arrow on a cloud route), not an AI glyph. No sparkle glyph SHALL remain in the app layer.

#### Scenario: The toolbar and the Settings rows

- **WHEN** the Analytics screen or the Settings sheet renders
- **THEN** the Ask AI button and the AI analysis row show the orb mark next to their names
- **AND** the button keeps its accessible name "Ask AI"

#### Scenario: The data-path line follows the route

- **WHEN** an entry method sheet shows its data-path line on the device route
- **THEN** the line starts with the lock glyph
- **WHEN** the route is a cloud recipient
- **THEN** the line starts with the outward arrow glyph

#### Scenario: Without the engine

- **WHEN** the page runs where the engine is unavailable
- **THEN** the mark is an empty decorative canvas and the names stay readable

### Requirement: Project icon skill preserves intent and design

The repository SHALL expose one icon skill with all 24 Waterlemon styles,
illustration and app-icon modes, and current Veyrandi design rules. Linepop for
illustrations and Nimble for app icons SHALL be fallbacks after
identity discovery. Subject and palette choices SHALL survive style selection.
In-app illustrations SHALL remain flat; app-icon concepts MAY use purposeful
material, lighting, texture, and depth. Production source layers SHALL distinguish
inherent artwork treatment from effects supplied by the native renderer. The
default palette of the color token source and sparse sticker presentation SHALL
remain application design defaults.

#### Scenario: Select a material style
- **WHEN** a contributor selects a style based on gloss, texture, or glass
- **THEN** its reference explains a distinct material recipe for app icons and a flat illustration adaptation
- **AND** requested subject anatomy and palette roles remain intact

### Requirement: Icon exports identify and validate their source

The exporter MUST require an explicit PNG source and SHALL never discover a
global latest image. It MUST decode and validate a square image, preserve alpha,
and produce a 1024-pixel PNG, small previews, and a technical manifest in a unique
directory. Names SHALL preserve Unicode safely and input text SHALL remain data.

#### Scenario: Export an explicit image
- **WHEN** a valid square PNG is supplied while unrelated newer images exist
- **THEN** the output derives only from the supplied image and records its hash
- **AND** existing files remain unchanged, including under concurrent exports

#### Scenario: Export Unicode names with an ASCII process environment
- **WHEN** a valid source and Unicode subject are supplied with an ASCII locale or stdout encoding
- **THEN** export succeeds and returns the artifact path as UTF-8
- **AND** the manifest preserves the subject as UTF-8

#### Scenario: Reject invalid input or failed conversion
- **WHEN** a source is missing, corrupt, not PNG, nonsquare, or conversion fails
- **THEN** the command fails without publishing a completed artifact
- **AND** missing conversion tools fail explicitly

### Requirement: Archived skill sources remain verifiable

Skill validation SHALL accept archive sources with a filename, version, and
SHA-256, a nonempty recorded license status, and the existing per-file and tree
hashes. An archive with unstated terms SHALL record `NOASSERTION`. Existing
source-type checks SHALL remain active.

#### Scenario: Validate an archive source
- **WHEN** a locked archive skill has valid source metadata and matching content
- **THEN** validation passes without requiring a license file for that source type
- **AND** malformed metadata or modified content fails validation

#### Scenario: Reject absent license provenance
- **WHEN** an archive source has absent, blank, or non-string license metadata
- **THEN** validation fails without requiring a separate license file

### Requirement: Icon quality needs observed visual evidence

The skill MUST require rendered review after technical export and limit repairs
to two targeted attempts. Its app-icon workflow SHALL use a real editable Icon
Composer document when editable preparation is in scope, support iOS 27 controls,
and inspect iOS 26 previews without
raising the app deployment floor. Import folders and previews SHALL not be
reported as editable documents or as production integration.

#### Scenario: Complete icon exploration
- **WHEN** a contributor prepares an editable temporary app-icon document
- **THEN** the document is saved, reopened, and inspected in default, dark, clear,
  and tinted appearances at small sizes
- **AND** absent tools or unobserved checks remain explicit gaps

### Requirement: Icon concepts follow application identity discovery

Before new artwork generation the skill SHALL derive a brief from the application
purpose, audience, value, differentiation, voice, visual identity, and relevant
source assets. It SHALL distinguish confirmed facts, assumptions, and consequential
unknowns, preserving explicit user choices and avoiding disclosure of private data.

#### Scenario: Begin an unspecified app icon
- **WHEN** a request names an application without prescribing an icon concept
- **THEN** the skill inspects its current identity sources and relevant visual assets
- **AND** explains how the brief informs symbol, material, and composition before generation

#### Scenario: Refine a specified concept
- **WHEN** the user specifies a single concept, edit, or review
- **THEN** discovery and exploration stay proportional to that scope
- **AND** a review-only request generates no new artwork

### Requirement: Candidate selection uses observed comparisons

For an open icon exploration the skill SHALL generate genuinely different
concepts, compare actual outputs under matched conditions, shortlist candidates,
and recommend a direction with reasons. Three initial concepts and two finalists
SHALL be adjustable defaults, not mandatory quotas. Selection SHALL preserve
human choice when reserved and SHALL distinguish recommendation from approval.

#### Scenario: Compare and refine candidates
- **WHEN** initial candidate renders are available
- **THEN** the skill compares identity fit, silhouette, small-size recognition,
  distinctiveness, material coherence, and appearance resilience
- **AND** retains traceable candidate sources and targeted refinements
- **AND** missing renders or unobserved appearances remain explicit gaps

#### Scenario: Prepare the selected material concept
- **WHEN** a rendered app-icon concept is selected for editable preparation
- **THEN** its source layers separate authored material from native presentation effects
- **AND** a concept image or import folder is not reported as an editable native document

### Requirement: Reviewed dependency updates

The repository SHALL propose scheduled dependency updates with a single bot
owner per dependency source. Updates MUST require review, preserve exact pins,
and pass existing quality gates. Security updates SHALL use separate groups.

#### Scenario: A version update is available

- **WHEN** the configured bot detects a new stable dependency version
- **THEN** it proposes a bounded update for review without automatic merge
- **AND** maintainers update related locks, generated files, and provenance
  before accepting the change

#### Scenario: A vulnerable npm dependency is detected

- **WHEN** GitHub detects a supported vulnerability and a fix is available
- **THEN** enabled Dependabot security updates can propose a fix separately from
  scheduled version updates
- **AND** existing validation still applies

### Requirement: Automated security checks

The repository SHALL check npm vulnerabilities and workflow security on PRs,
pushes, and a schedule. Scheduled scans MUST detect new advisories without a
source change. Actions MUST use full commit pins, bounded runtimes,
and job permissions limited to their function. The npm audit MUST check the whole
lock without installation scripts and MUST accept no advisory.

#### Scenario: A dependency adds a high severity advisory

- **WHEN** a PR changes the npm lock and npm audit detects a high or critical
  severity vulnerability
- **THEN** the PR security check fails

#### Scenario: An advisory appears after merge

- **WHEN** the daily npm audit detects a high or critical severity vulnerability
- **THEN** the scheduled security check fails and reports the audit result

#### Scenario: The audit cannot complete

- **WHEN** npm audit cannot retrieve or read the advisory report
- **THEN** the security check fails

#### Scenario: An unsafe workflow is introduced

- **WHEN** a workflow contains a syntax error or a security finding
- **THEN** the workflow validation check fails

#### Scenario: A fork submits a pull request

- **WHEN** security checks execute for a fork PR
- **THEN** they use the pull request event without repository write credentials
- **AND** no job has security result upload permissions

### Requirement: Security activation evidence

Contributors MUST distinguish validated local configuration from bot activation
and hosted scan results. A bot that needs an installation MUST have that step
documented. Scan failures MUST NOT be suppressed to claim acceptance.

#### Scenario: Configuration is prepared locally

- **WHEN** configuration passes local checks before publication
- **THEN** the handoff states that hosted scans and bot PRs are unverified
- **AND** identifies publication and any required App installation

### Requirement: Current-space mockup record journeys

The record mockup SHALL expose current-space session records through the same detail, Edit, row actions, Select, attachment, location and supported expense Split flows as its demo ledger. Lookups and writes MUST preserve space isolation, current authority, financial effects, hidden values and recoverable drafts. HTML evidence SHALL remain distinct from native or durable acceptance.

#### Scenario: First personal or shared record and correction

- **WHEN** a fresh personal space or an authorized shared member creates a EUR 60.00 expense in an account opened at EUR 1000.00
- **THEN** its row opens its own detail and Edit preview, with a balance of EUR 940.00
- **AND** correcting the expense to EUR 65.00 replaces its effect once and shows EUR 935.00
- **AND** duplicate opens an unsaved draft and the original list context remains reachable

#### Scenario: Select and atomic batches

- **WHEN** the member selects current-space rows and confirms a supported batch
- **THEN** the preview names the selected records and the batch changes only those records
- **AND** failure preserves the selection and changes no record, and retry applies once

#### Scenario: Evidence and location

- **WHEN** the member views, adds, replaces or removes an attachment, or selects a purchase location
- **THEN** the existing attachment/location review states remain reachable and do not change payment or amount
- **AND** missing files, denied permission and failed writes preserve the readable record and unsaved input

#### Scenario: Supported expense split and undo

- **WHEN** the member splits a EUR 60.00 expense into EUR 35.00 and EUR 25.00 and confirms
- **THEN** the account remains at EUR 940.00, category contributions total EUR 60.00, and the source evidence stays linked
- **AND** a nonzero remainder or failed save changes nothing, and confirmed undo restores the source once

#### Scenario: Isolation and changed authority

- **WHEN** a viewer or removed member attempts a mutation, or an edit loses write access before confirmation
- **THEN** no financial or evidence state changes, the draft remains recoverable, and the UI explains the access state
- **AND** a record or transfer from another space is not readable or editable through a stale route

#### Scenario: Hidden and adaptive review

- **WHEN** the reviewer hides values or uses larger EN/RU text on iPhone or iPad
- **THEN** record navigation and permitted review actions remain usable while protected values and derived signs stay hidden
- **AND** source/event regressions and representative browser renders record their observed results and native gaps

### Requirement: Mockup Ask AI suggestions come from the scope

The idle Ask AI page of the root HTML mockup SHALL offer three questions computed from the facts of the current scope, each in the summary sentence style with its figure and, where a category is named, one category chip, grouped directly above the composer. The questions MUST show only on an empty conversation, MUST drop their figures in hidden mode, and MUST start a request with their plain sentence as the question. The change request row remains below them.

#### Scenario: The questions follow the scope

- **WHEN** the page opens with the month scope and a week over week comparison exists
- **THEN** the second question names the category with the largest change and its amount
- **AND** the third question names the monthly subscription cost
- **WHEN** the scope is a week and no comparison exists
- **THEN** the second question names the largest category of the scope instead

#### Scenario: A question starts a run

- **WHEN** a person selects a computed question
- **THEN** the question bubble holds that sentence and the run proceeds as any question
- **AND** the group of questions is no longer shown

#### Scenario: Hidden mode and Russian

- **WHEN** amounts are hidden
- **THEN** every question keeps its words and shows no figure
- **WHEN** the interface language is Russian
- **THEN** the questions are Russian sentences

### Requirement: Host-wide job coordination

runners on one Mac SHALL execute at most one job at a time across
all repositories. A job SHALL acquire the host lock before its steps and SHALL
release it after its steps. The lock MUST be released when the job's runner
worker process exits, without a release call. A waiting job MUST report the
current holder and MUST fail after the configured maximum wait. A job that does
not hold the lock MUST NOT release the lock of another job.

#### Scenario: Two repositories start jobs together

- **WHEN** a job holds the host lock and a second runner starts a job
- **THEN** the second job waits and reports the holder
- **AND** it starts its steps after the first job releases the lock

#### Scenario: A runner stops during a job

- **WHEN** the worker process of the holding job exits without a release
- **THEN** the lock becomes free and a waiting job acquires it

#### Scenario: The wait exceeds its limit

- **WHEN** a job waits longer than the maximum wait
- **THEN** its pre-job hook fails with the holder and wait time
- **AND** the waiting job leaves no lock process behind

#### Scenario: A job without the lock completes

- **WHEN** the completion hook runs for a job that does not hold the lock
- **THEN** the current holder keeps the lock

#### Scenario: The hook runs outside a runner job

- **WHEN** the lock command cannot find a runner worker process
- **THEN** it fails with a configuration error and acquires nothing

### Requirement: Mockup Ask AI runs entry is a lead link

The Ask AI page of the root HTML mockup SHALL offer the Analysis runs page as a tertiary text link in the lead, under the route line, that reads "Analysis runs" and the number of stored runs. The link MUST be at least 44 pt tall, MUST show only when at least one run exists, and MUST open the runs page with the same action as the Settings AI row. The page MUST NOT show a runs row between the conversation and the composer. The Settings AI page SHALL keep its own Analysis runs row.

#### Scenario: The link follows the first run

- **WHEN** the Ask AI page opens and no run exists
- **THEN** the page shows no Analysis runs link
- **WHEN** a question has completed as a run
- **THEN** the lead shows the link "Analysis runs · 1" under the route line
- **AND** no Analysis runs row is shown between the answer and the composer

#### Scenario: The link opens the runs page

- **WHEN** a person selects the link
- **THEN** the Analysis runs page opens with the stored runs
- **WHEN** a second run completes
- **THEN** the link reads "Analysis runs · 2"

#### Scenario: Russian and the Off route

- **WHEN** the interface language is Russian
- **THEN** the link reads "Запуски анализа · N"
- **WHEN** the analysis route is Off and a run is stored
- **THEN** the link stays in the lead, because the runs are stored on the iPhone

#### Scenario: Settings keeps its row

- **WHEN** the Settings AI page opens
- **THEN** its History group still shows the Analysis runs row

### Requirement: Mockup review request opens with a data envelope

The Review request sheet of the root HTML mockup SHALL open with a data envelope before its detail groups: one sentence that names the number of records that go to the recipient and states that everything else stays on the iPhone, a two-column ledger of the Sent and Not sent names with their counts, and one neutral track with an ink fill for the share of data kinds that are sent. The envelope MUST keep names and counts in hidden mode and MUST use no gradient.

#### Scenario: A cloud route review

- **WHEN** a question on a cloud route opens the review
- **THEN** the envelope sentence names the record count and the recipient
- **AND** the Sent column lists the sent names and the Not sent column lists every excluded name with its count
- **AND** the track's fill is the sent share of all listed kinds
- **AND** the detail groups follow the envelope in their existing order

#### Scenario: Hidden amounts and Russian

- **WHEN** amounts are hidden
- **THEN** the envelope keeps its names and counts
- **WHEN** the interface language is Russian
- **THEN** the sentence and the column headers are Russian

### Requirement: Mockup AI route facts and Apply motion

The AI analysis page of the root HTML mockup SHALL show, under each cloud route name, the recipient and who pays, and SHALL show the inline breathing orb on the On this device row when the model is ready and its reason sentence when it is not. The AI change preview SHALL name both categories of a move as chips in its sentence, and on Apply a saved row MUST draw its checkmark once and the changed digits of its recomputed totals MUST roll, with static results under Reduce Motion.

#### Scenario: Route facts

- **WHEN** the AI analysis page renders
- **THEN** the OpenAI key row reads "Recipient: OpenAI · Paid by: your API account" under its name and the ChatGPT plan row reads "Recipient: OpenAI · Paid by: your ChatGPT plan"
- **WHEN** the device model is ready
- **THEN** the On this device row shows the breathing orb
- **WHEN** the device model is downloading or unsupported
- **THEN** the row shows its reason sentence and no orb

#### Scenario: Apply motion

- **WHEN** the change preview opens for a category move
- **THEN** the sentence shows the source and the target category as chips
- **WHEN** the person applies the change
- **THEN** the saved row shows a checkmark that draws once and its totals mark their changed digits for the roll
- **AND** under Reduce Motion the results are static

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

### Requirement: Validation lanes run in bounded time

The repository check MUST run the Python tool tests in parallel worker processes and MUST fail when a test fails, a test module does not import, or a worker stops without a result. It SHALL report the number of tests that ran. A push to `main` SHALL analyze the Swift files changed since the previous `main` tip; when that tip is unknown, it MUST analyze all files. Scheduled and manual runs MUST analyze all files. CI SHALL run the Simulator gate on the products of its fresh analysis build. The Simulator test action SHALL NOT collect code coverage; the package coverage floor remains the coverage gate.

#### Scenario: All tool tests pass

- **WHEN** the repository check runs the Python tool tests and every test passes
- **THEN** the test step succeeds and reports the number of tests that ran

#### Scenario: One tool test fails

- **WHEN** one test of many fails
- **THEN** the test step fails and names the failed test

#### Scenario: A test module does not import

- **WHEN** a test module raises an error on import
- **THEN** the test step fails and names the module

#### Scenario: Push with a known previous tip

- **WHEN** a push to `main` has a previous tip that is in the repository
- **THEN** analysis checks the Swift files changed since that tip

#### Scenario: Push without a known previous tip

- **WHEN** a push to `main` has no previous tip in the repository
- **THEN** analysis checks all Swift files

#### Scenario: Simulator gate after analysis

- **WHEN** CI runs the Simulator gate after the analysis build
- **THEN** the gate uses the analysis build directory and builds only out-of-date tasks
- **AND** a local test lane without that directory uses its own build directory

### Requirement: Mockup states the route promise once per surface

The root HTML mockup SHALL state that Veyrandi does not switch routes or providers by itself at most once on each surface. The AI analysis page of Settings MUST keep the long sentence as the foot of the route group. The Review request sheet MUST NOT carry a standalone route sentence. A cloud failure banner on the Ask AI page SHALL carry the short sentence only when it offers a retry or a route action, and the page MUST show the sentence at most once.

#### Scenario: Settings and the review sheet

- **WHEN** the AI analysis page of Settings opens
- **THEN** the long route sentence appears once, as the foot of the route group
- **WHEN** a question on any cloud route opens the Review request sheet
- **THEN** neither route sentence appears on the sheet
- **AND** the Choose another route cell stays on the sheet

#### Scenario: Cloud failure banners

- **WHEN** a cloud run fails with a rate limit, used-up credit, a timeout, or an offline error
- **THEN** the banner carries "Veyrandi did not switch routes." once, and the page shows it once
- **WHEN** a cloud route is not ready
- **THEN** the banner carries the short sentence once
- **WHEN** a cloud run fails because the key is rejected
- **THEN** the banner offers Replace the key and carries no route sentence

#### Scenario: Second attempt, canceled run, and Russian

- **WHEN** a second attempt fails after a first failure
- **THEN** the prior-attempt line carries no route sentence and the page shows the short sentence once
- **WHEN** a run is canceled
- **THEN** the page carries no route sentence
- **WHEN** the interface language is Russian
- **THEN** the same surfaces keep the same counts with the Russian sentences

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

### Requirement: Semantic analysis uses the active platform context

The semantic analysis gate SHALL use fresh host compiler evidence for source
files with explicit macOS conditional declarations and fresh iOS Simulator
evidence for other selected files. It MUST verify the target and source
membership of each selected context.

#### Scenario: macOS test declarations use their real host context

- **WHEN** a selected test source contains an explicit macOS conditional declaration
- **THEN** the analyzer uses a fresh macOS compiler invocation that includes that source and its module sources
- **AND** every other selected source remains covered

#### Scenario: Swift driver forwards linker operands

- **WHEN** an actual compiler log forwards an operand through `-Xlinker`, including `@loader_path` or a linker file list
- **THEN** compiler evidence preserves that opaque linker operand without opening it as a Swift response file or counting it as a Swift source
- **AND** actual Swift response files are still expanded and a missing response file fails the gate

#### Scenario: current host target spelling is verified

- **WHEN** a host compiler invocation uses the `apple-macos` or `apple-macosx` target spelling and an actual MacOSX SDK
- **THEN** the platform plan accepts its actual source inputs as host evidence
- **AND** a different platform or SDK cannot replace the required host context

### Requirement: Semantic analysis keeps full coverage and fails closed

It MUST retain full first-party compiler coverage, selected-file analyzer
counts, warnings-as-errors, strict diagnostics, locked packages and isolated
build output. It SHALL fail instead of using a different platform when required
evidence is missing.

#### Scenario: required host invocation is missing or wrong

- **WHEN** required host compiler evidence omits the source or uses an iOS target
- **THEN** planning fails and names the missing or invalid platform context

#### Scenario: platform routing does not hide a real finding

- **WHEN** the selected analyzer reports an unused import or compiler diagnostic
- **THEN** the gate fails without suppressing, filtering or skipping the diagnostic

### Requirement: Accepted shell launch fixtures establish native setup

A shell UI fixture that requires an accepted account SHALL use a fresh per-case test-store namespace and SHALL establish the account through the real native first-account controls. It SHALL retain that namespace across application relaunches in the same case. The raw launch fixture SHALL remain available for tests that inspect setup itself.

#### Scenario: English shell starts after a real zero-balance account save

- **WHEN** the English launch case starts in a fresh namespace
- **THEN** the fixture selects EUR and saves a synthetic account with a zero opening balance through native setup
- **AND** the existing five-tab order, selected Overview, and Overview title assertions execute unchanged

#### Scenario: Russian shell retains its complete localized assertions

- **WHEN** the Russian launch case starts in its own fresh namespace
- **THEN** the fixture completes the same native first-account save
- **AND** the existing tab, Add, avatar, space menu, and Close copy assertions execute unchanged

#### Scenario: Raw setup and relaunch contracts remain available

- **WHEN** a test uses the raw launch helper or relaunches the accepted-shell application
- **THEN** the raw helper still passes only its supplied arguments
- **AND** the accepted-shell application retains its per-case namespace in its launch arguments

### Requirement: Installed-shell navigation assertions follow current native routes

The shell navigation tests SHALL establish an accepted account and SHALL inspect the real Ask AI account-context page and current root content. They SHALL retain their checks for native Back navigation, independent tab stacks, rotation, Add sheet selection, localized page copy, absence of in-app alerts, and absence of root-only toolbars on the pushed page.

#### Scenario: Back returns from the real account-context page

- **WHEN** Analytics opens Ask AI and the native Back control is activated
- **THEN** the account-context page and actual model readiness are checked before Back
- **AND** the Analytics cash-flow root returns with no Ask AI context page visible

#### Scenario: Independent navigation survives tabs and Add

- **WHEN** the account-context page is open and the user changes tabs or opens and closes Add from Planning
- **THEN** the actual selected root remains visible
- **AND** returning to Analytics restores the same account-context page

#### Scenario: Rotation and Russian copy preserve the actual page

- **WHEN** the account-context page rotates or opens in Russian
- **THEN** its native title and account-context controls remain available
- **AND** the Russian context label matches the current String Catalog

### Requirement: Accepted-account privacy fixtures retain their existing assertions

The six shell privacy menu and toggle cases SHALL establish an accepted account through the shared native setup fixture. They SHALL retain their existing menu counts, labels, symbols, toggle states, cross-root state propagation, and rendered-symbol pixel assertions. Their only fixture changes SHALL be asynchronous setup and use of the accepted-shell helper.

#### Scenario: More menu preserves its one privacy command on every root

- **WHEN** the More menu opens on each accepted root
- **THEN** the existing one-item and one-command assertions remain
- **AND** hide/show labels, symbols, menu dismissal, and shared state are checked as before

#### Scenario: Settings and context controls share the accepted privacy state

- **WHEN** privacy is changed through the context control or Settings switch
- **THEN** the existing selected state propagates across Overview, Planning, and Capital
- **AND** the existing symbol pixel and toggle-state assertions remain intact

#### Scenario: Russian privacy labels remain exact

- **WHEN** the accepted shell opens with Russian language settings
- **THEN** the existing Russian hide/show context and menu labels remain exact
- **AND** each case uses its own isolated store without changing the raw setup fixture

### Requirement: Package and Xcode targets use the same Swift 6.4 language settings

The package manifest MUST declare Swift tools 6.4 and Swift 6 language mode. Every package target and
every Xcode target MUST enable the upcoming features `ExistentialAny`, `MemberImportVisibility`,
`InternalImportsByDefault`, `InferIsolatedConformances`, `NonisolatedNonsendingByDefault`, and
`ImmutableWeakCaptures`. Default actor isolation SHALL stay `nonisolated`. The repository check MUST
fail when the two manifests differ in these settings.

#### Scenario: A package target misses a feature

- **WHEN** a target in `Package.swift` does not enable one of the six features
- **THEN** the repository check fails and names the target

#### Scenario: The Xcode project misses a feature

- **WHEN** the `project.yml` base settings do not enable one of the six features
- **THEN** the repository check fails and names the setting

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

### Requirement: Mockup geometry uses a verified pinned test runtime

Mockup layout checks SHALL use the exact repository-pinned official Chrome headless-shell artifact on the supported macOS ARM64 host. Explicit setup SHALL verify archive size and SHA-256 before extraction and verify the complete installed file manifest. Validation SHALL verify offline and fail when setup is absent or altered. It MUST NOT fall back to a user's browser, download during checking, skip missing-runtime layout checks, change existing render assertions or extend their deadlines.

#### Scenario: Install the exact official runtime

- **WHEN** a contributor or CI runs explicit browser setup on the supported host
- **THEN** it verifies the pinned official archive and complete staged files before atomically publishing the runtime
- **AND** it retains upstream notices without changing browser profiles or platform security settings

#### Scenario: Check without a complete verified runtime

- **WHEN** the runtime is absent, altered, non-executable or contains unexpected files
- **THEN** verification fails with explicit setup or integrity diagnostics without downloading or replacing data
- **AND** layout checks are not accepted through conditional skips or an installed-browser fallback

#### Scenario: Use the pinned renderer

- **WHEN** an unchanged layout check renders a mockup after successful setup
- **THEN** it uses the repository-owned exact runtime with the existing assertions, flags, profiles, leases and original total deadline

### Requirement: Mockup Ask AI answers cite claims with chips and keep the share strip in Evidence

The root HTML mockup SHALL end each shown claim of an Ask AI answer with a
citation chip in the restrained sticker style, and the answer card MUST NOT open
with the category share strip. The chip text MUST be the citation number and its
accessible name MUST be "Evidence: " followed by the claim text. The category
claim MUST take the identity color of its category and every other claim MUST
take the neutral tone.

#### Scenario: The card leads with its sentences

- **WHEN** an answer with a total claim and a category claim is shown
- **THEN** the answer card holds no share strip and no strip caption
- **AND** the Evidence sheet of the category claim starts with the strip and its caption, above its source rows
- **AND** the Evidence sheet of the total claim holds no strip

#### Scenario: Citations are chips with a number and a tone

- **WHEN** the answer is shown
- **THEN** each citation is a button with a sticker chip whose text is its number
- **AND** the category claim chip uses the color of its category, and the total claim chip uses the neutral tone
- **AND** the accessible name of each citation is "Evidence: " followed by its claim text

### Requirement: Mockup Ask AI citation rows and Evidence sheet

A tap on the chip SHALL open the top three source rows of its claim under the
claim, with a "Show all {count}" button that opens the Evidence sheet, and a
second tap SHALL close them. The share strip and its caption MUST lead the
Evidence sheet of the category claim and MUST NOT appear in the Evidence sheet
of another claim. The open state MUST NOT be stored in the answer result and
MUST reset when a new answer arrives. Hidden mode MUST show no strip, no chip,
and no rows.

#### Scenario: A tap opens the source rows inline

- **WHEN** a person taps the citation of a claim
- **THEN** the top three source rows of that claim appear under it, with "Show all {count}", and the other claims stay closed
- **WHEN** the person taps "Show all {count}"
- **THEN** the Evidence sheet of the claim opens, and closing it returns focus to "Show all {count}"
- **WHEN** the person taps the citation again
- **THEN** the rows close and the chip keeps focus

#### Scenario: A new answer, hidden amounts, and Russian

- **WHEN** a new answer arrives
- **THEN** every citation is closed, and the retained answer holds no open state
- **WHEN** amounts are hidden
- **THEN** the card shows no strip, no chip, and no rows
- **WHEN** the interface language is Russian
- **THEN** the accessible name, the Show all button, and the rows are Russian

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

### Requirement: Mockup review summary is a summary sentence

The Review drafts sheet of the root HTML mockup SHALL open with one summary
sentence in the summary sentence style: data spans in the label color,
connective words in the secondary color, at most three amounts or counts, and
one category chip when every live item shares the category. The sentence MUST
name up to three items with their amounts and MUST say "income" instead of
"expense" when every item is income.

#### Scenario: Two expenses in one category

- **WHEN** the Text card reads "coffee 4.50, lunch 12" and the review opens
- **THEN** the summary reads "Two expenses: coffee €4.50 and lunch €12.00, both Eating out." with one Eating out chip
- **AND** the legend line and "Selected 2 of 2" stay

#### Scenario: Mixed categories, income, and many items

- **WHEN** the items have different categories
- **THEN** the sentence names no chip
- **WHEN** the only item is income
- **THEN** the sentence reads "One income: salary €2,400.00."
- **WHEN** more than three items are live
- **THEN** the sentence reads "5 items: coffee, taxi, and 3 more." with no amounts

#### Scenario: Russian

- **WHEN** the app language is Russian
- **THEN** the sentence uses Russian nouns, the number words, the category name, and "оба в" or "все в" before the chip

### Requirement: Mockup review summary counts and card styles

For more than three items it MUST give the count, two names, and the number that
remain, with no amounts. A card that needs a decision MUST be counted without an
amount, and hidden mode MUST show no amounts. The legend line and the Selected
row MUST stay, and the cards MUST have no stagger and no reveal. The From quote
highlight on each card MUST use a light fill of the tint with the label color
for the text.

#### Scenario: A card that needs a decision, and hidden mode

- **WHEN** a card is unchecked or has no amount
- **THEN** the sentence counts and names it without its amount
- **WHEN** amounts are hidden
- **THEN** the sentence shows no figure and keeps the names and the chip

#### Scenario: The From quote

- **WHEN** a text card shows its quote
- **THEN** the quote keeps its place under the card and its highlight uses `color-mix(in srgb, var(--tint) 14%, transparent)` with the label color for the text
