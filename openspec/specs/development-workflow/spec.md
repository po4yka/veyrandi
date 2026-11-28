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

### Requirement: Financial presentation examples remain exact

Example data, SwiftUI previews, and snapshot fixtures MUST use synthetic examples selected from current financial
contracts. Expected money values SHALL use exact decimal strings or independently
checked values. Binary floating-point calculations SHALL NOT establish financial
correctness. Affected failure, incomplete-data, and hidden states MUST preserve
their contract meaning.

#### Scenario: Transfer with a fee

- **WHEN** an example or a preview shows a same-currency transfer and a fee
- **THEN** principal moves between accounts without becoming income or expense
- **AND** account totals reconcile and expense contains the fee once

#### Scenario: Missing rate or unaccepted proposal

- **WHEN** an example or a preview lacks a required conversion rate or shows a plan, renewal, or AI proposal
- **THEN** a missing rate produces an incomplete combined total
- **AND** an unaccepted intention or proposal leaves the accepted balance unchanged

#### Scenario: Save fails or values are hidden

- **WHEN** an example or a preview represents a failed save or hidden financial presentation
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

#### Scenario: Russian transaction selection
- **WHEN** Transactions opens in Russian and the person enters and leaves record selection
- **THEN** its action reads Выбрать, then Готово, then Выбрать
- **AND** the same native action, current scope and selection behavior remain available at the largest supported text size in both orientations

#### Scenario: English transaction selection
- **WHEN** Transactions opens in English and the person enters and leaves record selection
- **THEN** its action reads Select, then Done, then Select
- **AND** translated user data and financial values are unchanged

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

### Requirement: SwiftUI is the only design source

Veyrandi screens SHALL be designed, reviewed, and accepted in SwiftUI code. The repository SHALL NOT keep HTML, CSS, or JavaScript screen mockups, and no check SHALL read one. `DESIGN.md`, `docs/design/spec/`, and the OpenSpec specs SHALL state the design rules. SwiftUI previews, snapshot tests, and Simulator captures SHALL give the visual evidence.

#### Scenario: Explore design options for a screen

- **WHEN** a contributor compares design options for a screen
- **THEN** each option is a SwiftUI variant in a preview or an isolated prototype
- **AND** no HTML artifact is made for it

#### Scenario: Review a changed screen

- **WHEN** a reviewer checks a changed screen
- **THEN** the evidence is a SwiftUI preview, a snapshot, or a Simulator capture
- **AND** `DESIGN.md` and the specs are the reference, not an earlier mockup

#### Scenario: Repository check after the removal

- **WHEN** the repository check runs
- **THEN** no screen mockup exists under `docs/design/` and no check or test reads one
- **AND** the image review pages under `artwork/` and `docs/brand-research/` stay, because they are not screen mockups

### Requirement: Accepted shell launch fixtures open a prepared book

A shell UI fixture that requires an accepted account SHALL use a fresh per-case test-store namespace and SHALL open a prepared accepted book that the DEBUG app writes into that store through the application commands of the first-account setup. It SHALL retain that namespace across application relaunches in the same case. The raw launch fixture SHALL remain available for tests that inspect setup itself, and the e2e bundle SHALL keep the real native first-account setup.

#### Scenario: English shell starts in a prepared zero-balance account

- **WHEN** the English launch case starts in a fresh namespace
- **THEN** the fixture opens a prepared book with EUR and one synthetic account with a zero opening balance
- **AND** the existing five-tab order, selected Overview, and Overview title assertions execute unchanged

#### Scenario: Russian shell retains its complete localized assertions

- **WHEN** the Russian launch case starts in its own fresh namespace
- **THEN** the fixture opens the same prepared book
- **AND** the existing tab, Add, avatar, space menu, and Close copy assertions execute unchanged

#### Scenario: Raw setup and relaunch contracts remain available

- **WHEN** a test uses the raw launch helper or relaunches the accepted-shell application
- **THEN** the raw helper still passes only its supplied arguments
- **AND** the accepted-shell application retains its per-case namespace in its launch arguments

#### Scenario: Real setup stays covered

- **WHEN** the e2e lane or a UI test that checks the first-account setup runs
- **THEN** it saves its first account through the native first-account controls
