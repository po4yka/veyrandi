---
paths:
  - tools/test-ios.sh
  - tools/test-mac.py
  - tools/record-snapshots.sh
  - tools/snapshot_environment.py
  - tools/verify-test-results.py
  - tools/verify-coverage.py
  - tools/export-test-diagnostics.py
  - tools/verify_recording.py
  - tools/stage-ui-fixtures.py
  - tools/ui-test-fixtures
  - tools/run-python-tests.py
  - tools/ci-ios.py
  - tools/ci-source.py
  - tools/ci-analysis-plan.py
  - tools/ci_processes.py
  - tools/finalize-hosted.py
  - config/coverage-floor.json
  - config/snapshot-environments.json
  - config/ci-ui-test-milliseconds.json
  - .github/workflows/ci.yml
---
# test-validation Specification

## Purpose
Define reliable validation of shared rules, app interaction, complete app flows,
and screen appearance without claims about product features that do not exist.

## Requirements

### Requirement: Four explicit test layers

The repository MUST provide unit, UI, e2e, and screenshot validation lanes.
The default Simulator gate MUST execute all four layers. An unknown lane MUST
fail before build or device actions.

#### Scenario: Run the full gate

- **WHEN** a contributor runs the default Simulator test command on its supported dedicated device
- **THEN** shared rule, UI, e2e, and screenshot tests execute with saved results

#### Scenario: Invalid lane

- **WHEN** a contributor requests an unknown test lane
- **THEN** the command fails with a lane error before device or build actions

### Requirement: Real shell lifecycle coverage

E2e validation MUST launch the installed app, move it to the background, restore it, terminate it, and launch it again. It MUST verify the app shell after each foreground transition: the five destinations, and either the root toolbar or the open page. It MUST verify that a resume keeps the open page and the Hide amounts state, and that a relaunch starts on Overview with the same Hide amounts state. It MUST wait for the privacy cover to leave after a resume. It MUST use bounded state waits and synthetic app data.

#### Scenario: Resume and relaunch the shell

- **WHEN** the user backgrounds, restores, and relaunches the current app
- **THEN** the five destinations remain visible after each foreground transition
- **AND** the root toolbar or the open page is visible after each foreground transition
- **AND** a resume keeps the open page and the hidden state, and a relaunch shows Overview with amounts still hidden
- **AND** the test does not claim to cover financial persistence or external services

### Requirement: Reviewed image comparisons

Screenshot validation MUST compare the app shell with tracked, reviewed image baselines. The baselines cover phone light, phone dark, maximum accessibility text, phone Russian, tablet portrait, tablet landscape, and the privacy cover. Missing baselines and image differences MUST fail normal tests. The evidence MUST state which system chrome each image shows, because a hosted render can omit the tab bar or glass.

#### Scenario: Appearance changes

- **WHEN** the rendered screen differs from its approved baseline
- **THEN** the screenshot test fails and saves visual evidence

#### Scenario: Baseline is absent

- **WHEN** the expected baseline does not exist in a normal test run
- **THEN** the test fails without writing a new baseline

#### Scenario: Hosted render without system chrome

- **WHEN** a hosted render does not show the tab bar or glass
- **THEN** the evidence names what the image proves
- **AND** the chrome evidence comes from a screenshot of the running app

### Requirement: Controlled snapshot environment

Visual validation MUST select an explicit profile for Xcode build, SDK, runtime
build, device type, and host architecture. It MUST fix language, theme, text size,
and view dimensions. Unsupported environments MUST fail before comparison.
The current approved compiler tuple SHALL be Xcode 27.2 / 27B52 and iOS Simulator
SDK 27.2. Historical profiles SHALL retain their complete original toolchain,
runtime, device identities and reference images. The `xcode27.2-ios27.2` profile
SHALL bind the current compiler tuple with the iOS 27.2 / 24B8117 runtime of the hosted
runner. The `xcode27.1-ios27.0` profile SHALL stay as a historical profile.
Registering a compiler tuple SHALL NOT itself record or accept references;
explicit recording requires visual review and comparison-mode validation. Normal
comparison differences MUST remain failures.

#### Scenario: Different rendering environment

- **WHEN** a screenshot run uses an unsupported runtime, toolchain, or device
- **THEN** the command fails with the environment mismatch instead of choosing a fallback

#### Scenario: Approved compiler upgrade with an exact reference environment

- **WHEN** the current profile uses Xcode 27.2 / 27B52 and SDK 27.2
- **THEN** the snapshot reference runtime is iOS 27.2 / 24B8117 on iPhone 17
- **AND** normal validation compares the reviewed profile without recording
- **AND** missing references or changed render pixels fail for review
- **AND** historical profiles remain bound to their original compiler tuples

### Requirement: Readable empty state at maximum text size

The home empty-state title MUST remain fully readable at the largest accessibility
text size in the fixed phone layout. Its text SHALL wrap instead of truncating.

#### Scenario: Largest text size

- **WHEN** the home screen renders with the maximum accessibility text category
- **THEN** the full title "Ready to build" is readable without an ellipsis

### Requirement: Explicit baseline candidates

Recording MUST be an explicit action that creates review candidates. Normal CI
MUST use comparison mode. Recording output MUST NOT count as a passed regression
check. Candidates MUST be inspected before they become tracked references.

#### Scenario: Record initial references

- **WHEN** a contributor explicitly runs the candidate recording command
- **THEN** the output identifies the profile and requires image review
- **AND** comparison mode subsequently verifies the accepted references

### Requirement: Evidence and coverage limits

Test reports MUST identify executed layers and environments. CI MUST retain result
bundles and diagnostics. Documentation MUST distinguish shell coverage from future
finance, iPad interaction, macOS, and watchOS feature coverage.

#### Scenario: Report setup validation

- **WHEN** the setup change is handed off
- **THEN** the evidence records actual checks and unimplemented coverage boundaries

### Requirement: Focused local validation

The repository MUST keep the four test layers and the default aggregate lane. Contributors SHALL select relevant lanes for bounded local changes. A focused pass SHALL count as acceptance of the tested boundary. Full app acceptance MUST execute the aggregate lane. Normal CI MUST execute all four layers through complete lanes and exhaustive compiled UI batches. Reports MUST identify the scope proved.

#### Scenario: Small visual change

- **WHEN** a change adjusts one screen without changing shared app behavior
- **THEN** local acceptance includes the app build and inspection of the changed screen
- **AND** existing image comparisons run when their references are affected
- **AND** unrelated e2e flows and new image baselines are not required

#### Scenario: Normal CI across bounded jobs

- **WHEN** normal CI partitions the native UI suite
- **THEN** the union of distinct executed UI leaves exactly matches one compiled discovery
- **AND** complete eight-bundle unit, e2e, snapshot and exact ten-case iPad lanes also execute
- **AND** the unchanged local default command still runs every layer

### Requirement: Scoped accessibility review

UI acceptance MUST preserve readable values, usable primary actions, meaningful
labels, and private spoken values. Contributors SHALL select checks for the
changed layout, semantics, colors, input, or motion. Exhaustive manual combinations
of devices, sizes, themes, palettes, and assistive settings SHALL NOT be required
for each change. The token contrast gate SHALL cover every palette, appearance,
and contrast mode automatically.

#### Scenario: Adjust spacing

- **WHEN** a change adjusts spacing without changing labels, controls, or motion
- **THEN** inspection checks the affected layout at normal and one larger text size
- **AND** it does not require a complete VoiceOver or palette audit

#### Scenario: Change hidden amounts or a custom control

- **WHEN** a change affects spoken private values or custom control semantics
- **THEN** acceptance checks the affected accessibility labels, actions, and focus behavior
- **AND** hidden financial values remain hidden from assistive technology

#### Scenario: Change a color token

- **WHEN** a change edits a color token
- **THEN** the token contrast gate runs for every palette, appearance, and contrast mode
- **AND** the affected screens are rendered in light, dark, and increased contrast

### Requirement: Identifier-based bounded shell assertions
UI and end-to-end tests SHALL find every app-owned shell element except a tab by its accessibility identifier. The native system Search cancellation button SHALL be found by its Button role and localized label, with exactly one matching control. The app-owned cancellation action in observed regular-width iPad chrome SHALL retain its shell.search.close identifier. On a phone, they SHALL find a tab by its position in the tab bar and read its label and selection, because the system exposes the `shell.tab.<destination>` identifier to XCUITest late or not at all. On an iPad, they SHALL prefer the visible sidebar cell or top-tab button with that identifier. If the identifier is absent, they SHALL use the complete localized tab label and exclude the system back control. They SHALL re-query selection after a native container change. Unavailable-message identifiers SHALL belong to the semantic title Text, not the adaptive ContentUnavailableView container, which can become a ScrollView at accessibility sizes. They SHALL wait for each element with a bounded timeout. A test SHALL NOT assert existence immediately after launch. The tab identifier that the app sets is proved by a model test of its value, and no running-app test proves it until a runtime exposes it reliably.

#### Scenario: Launch assertion
- **WHEN** the launch test checks the tab bar
- **THEN** it waits up to the bounded timeout for each tab button, found by position
- **AND** it asserts the label and the selection of each button
- **AND** it waits for every other app-owned shell element by its identifier of the form `shell.<area>.<element>`

#### Scenario: Changed copy
- **WHEN** the visible shell copy or the device language changes and the identifiers do not
- **THEN** the lifecycle and launch tests still find the elements, because only their expected labels follow the language

#### Scenario: Tab identifier without a running-app proof
- **WHEN** the tab identifiers are read
- **THEN** a model test asserts the value `shell.tab.<destination>` of each destination
- **AND** no UI or end-to-end test asserts the identifier, and the evidence names this gap

### Requirement: Order-independent text recognition
The maximum-text readability check SHALL sort recognized text observations by position, normalize whitespace and compare the title as a whole, so the result does not depend on the order or the line breaks that text recognition returns.

#### Scenario: Reordered observations
- **WHEN** text recognition returns the title lines in a different order
- **THEN** the check sorts them by position and still finds the title

### Requirement: Code coverage floor in the package test gate

The local check command MUST run the package tests with code coverage collection. It MUST compute the line coverage of the production sources under `Sources/` from every test binary of the package and compare it with a tracked floor. The command MUST fail when the measured coverage is below the floor, and it MUST name both values. Test sources and files outside `Sources/` MUST NOT count toward the measured coverage. A missing, unreadable, or empty coverage report MUST fail the command and MUST NOT pass silently. A report that has no file from a module directory under `Sources/` MUST fail the command and MUST name each missing module. The floor MUST NOT exceed the coverage measured on the tree that records it.

#### Scenario: Coverage at or above the floor

- **WHEN** the measured production line coverage is equal to or above the floor
- **THEN** the coverage step succeeds and prints the measured value and the floor

#### Scenario: Coverage drops below the floor

- **WHEN** the measured production line coverage is below the floor
- **THEN** the coverage step fails and prints the measured value and the floor

#### Scenario: Test files are excluded

- **WHEN** the coverage report contains files under `Tests/` or outside `Sources/` with high coverage
- **THEN** the measured value uses only files under `Sources/`

#### Scenario: Unusable report

- **WHEN** the coverage report is missing, is not valid JSON, or has no file under `Sources/`
- **THEN** the coverage step fails with a message that names the problem

#### Scenario: Module missing from the report

- **WHEN** a module directory under `Sources/` has no file in the coverage report
- **THEN** the coverage step fails and names each missing module

#### Scenario: Package tests run as several test binaries

- **WHEN** the package tests build one test binary for each test target
- **THEN** the measured value includes the production files that each test binary exercises

### Requirement: Keychain tests isolated from the host user
Tests that write to a Keychain SHALL use a temporary file Keychain that the test creates with a random password and deletes after use. They MUST NOT write to a Keychain of the host user or change the Keychain search list or default Keychain of the host user, and they MUST pass in a session that has no usable login Keychain. A test MAY search the default Keychain list for its own random service name to prove isolation. A Keychain round trip SHALL run only on a test host that can open such a Keychain without an entitlement; on the unsigned iOS Simulator test host, only the tests that do not need a Keychain SHALL run.

#### Scenario: CI runner without a login Keychain
- **WHEN** the macOS package tests run in a session that has no usable login Keychain
- **THEN** every Keychain round-trip test passes

#### Scenario: Items stay out of the user Keychain
- **WHEN** a round-trip test saves a credential through the store
- **THEN** the store reads it back from the temporary Keychain
- **AND** a search of the default Keychain list for that service does not succeed

#### Scenario: Unsigned iOS Simulator host
- **WHEN** the Simulator unit lane runs the Keychain test suite
- **THEN** the validation, status-mapping and query tests pass and no test calls the Keychain

### Requirement: Accepted-root semantic audits

The two every-root semantic accessibility fixtures SHALL reach the actual accepted application through the prepared accepted book and inspect current native content before auditing each of five roots. They SHALL preserve all original enforced semantic audit types.

#### Scenario: Normal and largest accepted roots

- **WHEN** either every-root method runs in normal or largest English text
- **THEN** it opens the synthetic first account from a prepared book in a fresh store and selects all five roots
- **AND** each actual accepted content identity must exist before elementDetection, hitRegion, sufficientElementDescription and trait audit

#### Scenario: Menu boundary remains separate

- **WHEN** this two-method correction is integrated
- **THEN** the original five-method inventory remains present and the three Menu methods and helper remain unchanged
- **AND** Menu geometry, appearance, contrast and complete native acceptance remain uncredited

### Requirement: Native contrast sample positioning

Native text contrast checks SHALL measure a complete text frame inside the unobscured viewport. Positioning SHALL use bounded native scrolling without relaxing containment or contrast floors. A failed positioning check SHALL retain the target frame, window and scroll-container frames, hierarchy and screenshot from the actual run.

#### Scenario: Complete native sample

- **WHEN** an account-analysis contrast check reaches a text sample at normal or largest accessibility text size
- **THEN** the complete text frame is inside the test's unobscured viewport before its pixels are measured
- **AND** the existing contrast floor remains enforced

#### Scenario: Positioning cannot complete

- **WHEN** bounded scrolling cannot place the complete target in the unobscured viewport
- **THEN** the check fails without measuring a clipped sample as acceptance
- **AND** actual geometry, hierarchy and a screenshot remain available for diagnosis

### Requirement: Reachable native restore privacy checks

The backup restore privacy check SHALL reach the actual restore command through bounded native navigation before executing restore review. It SHALL preserve its backup delivery and hidden financial source and destination assertions. A command-readiness failure SHALL retain the command frame, actual hierarchy and screenshot.

#### Scenario: Restore command outside the visible viewport

- **WHEN** verified backup delivery leaves the real restore command outside the visible viewport
- **THEN** bounded native scrolling reaches that same command before its existing readiness wait
- **AND** restore review still enforces every hidden financial label assertion

#### Scenario: Restore command cannot be reached

- **WHEN** bounded navigation cannot make the actual restore command ready
- **THEN** the check fails and retains command geometry, hierarchy and screenshot evidence

### Requirement: Account replacement uses the actual bounded native edit menu
The Account correction fixture SHALL retain its original press, Select All wait and native replacement command. It SHALL navigate at most one observed native edit-menu page before that unchanged wait, without modifying product behavior or granting unsupported financial or input-layout acceptance.

#### Scenario: Select All is already present
- **WHEN** the original native opening-field press exposes Select All
- **THEN** the fixture performs no paging action
- **AND** the same Select All10-second wait, tap, raw450.25, Done, Save and relaunch assertions remain required

#### Scenario: One owned native menu page
- **WHEN** Select All is absent and one app-owned edit menu contains at least one native MenuItem and exactly one direct-child exact-label Next Page Button
- **THEN** the unique window, Other owner and pager are bound through that native page without assuming a current MenuItem title
- **AND** exactly one app-wide exact-label Next Page Button has the same identifier and frame as the bound owner child
- **AND** original PNG/full AX and measured readiness/geometry are retained before requiring complete finite44-point owner/pager bounds within the owning window and enabled/hittable owner and pager
- **AND** the fixture taps that exact native Next Page once and retains original PNG/full AX afterward
- **AND** the original Select All10-second wait and native replacement still decide success without assuming the destination page contains Select All

#### Scenario: Missing or unsafe native page
- **WHEN** the native edit-menu window, owner or pager is missing, ambiguous, incomplete, non-finite, disabled or unhittable
- **THEN** the fixture records the original captures and a failure before any paging tap
- **AND** no app-wide blind pager action, coordinate fallback, loop, retry, second press, replacement shortcut or timeout increase is permitted
- **AND** all existing ordinary/largest financial, raw-input, focus, privacy and persistence assertions remain unchanged

### Requirement: Account opening is arranged inside its actual native Form
Before the original opening-field wait and single tap/press, the fixture SHALL arrange the same account's real opening row inside its current foreground native Form without changing product behavior, raw input or command assertions.

#### Scenario: Largest sheet opening row is not materialized
- **WHEN** the unique Edit account sheet starts before the opening row in its native Form
- **THEN** the fixture binds the unique owning window, Edit account bar and unlabeled CollectionView, with the original Capital source name in that Form before movement
- **AND** at most four native drags remain inside the measured clear body from the current Form/window intersection below the navigation bar, with overlapping vertical scroll-indicator bounds retained as diagnostics only
- **AND** one global and Form-owned opening field in one cell has identical finite positive field frames, original500.00, enabled/hittable state, at least44x44 native cell and complete cell/input containment before the unchanged wait, tap and single press
- **AND** original window PNG/full AX and measured viewport/movement facts are retained before assertions and that tap

#### Scenario: Opening ownership or framing cannot be proved
- **WHEN** the window, bar, Form, cell or field is missing, ambiguous, non-finite, incomplete, disabled, unhittable or has changed original input after the bounded movements
- **THEN** the fixture retains original captures and fails before tapping the opening field
- **AND** no forced tap, extra press, retry, focus change, timeout increase or weakened financial, Done, rotation, privacy, same-account or relaunch assertion is allowed

### Requirement: Inline Account Save is arranged before its original action
After the original450.25 replacement, Done and rotation checks, the fixture SHALL arrange the exact inline Save inside the same unique native Edit account Form before its unchanged readiness wait and single tap.

#### Scenario: Save is below the largest sheet viewport
- **WHEN** the real inline Save is not materialized or complete after keyboard dismissal and portrait restoration
- **THEN** the fixture uses the same unique window, Edit account bar and Form and at most four native drags inside its measured clear viewport
- **AND** one exact global/Form-owned opening input retains450.25 with no keyboard or saved acknowledgement before and during movement
- **AND** the initial Account name materialization oracle remains required before opening focus and is not reapplied to the later Save phase after that row has scrolled away
- **AND** one global/Form-owned Save Button in one cell has matching finite complete frames, exact Save label, enabled/hittable state and a44-point native cell before the original readiness wait and single tap
- **AND** original PNG/full AX and movement facts are retained before assertions

#### Scenario: Save arrangement cannot be proved
- **WHEN** ownership, original raw input, unsaved state, keyboard absence or complete native Save framing is not proved within the same movement bound
- **THEN** the fixture fails before Save without a forced tap, extra action, retry or longer timeout
- **AND** all original Done, rotation, financial, persistence and relaunch assertions remain required

### Requirement: Exact accepted native More commands

The all-root More inventory fixture MUST require Hide amounts first and exactly one matching privacy command. Overview MUST also contain exactly one Customize Overview command as its second cell. Every other root MUST contain only the privacy command. Extra, missing, duplicated or reordered commands MUST fail. Existing privacy and dismissal assertions MUST remain enforced.

#### Scenario: Overview offers its existing customization

- **WHEN** the accepted English shell opens More on Overview
- **THEN** the ordered cells contain shell.more.amounts and native.overview.customize with their complete current labels
- **AND** no additional cell or duplicate command is accepted

#### Scenario: Other roots retain their privacy command

- **WHEN** the fixture opens More on each other accepted root
- **THEN** exactly one Hide amounts command exists and Customize Overview is absent
- **AND** dismissal still closes the menu without choosing an item

### Requirement: Accepted toolbar and native Search fixtures

Toolbar and Search fixtures SHALL establish the accepted application through the prepared accepted book in a fresh per-case store. They SHALL inspect actual native destination facts and preserve existing chrome, localized labels and control reachability checks.

#### Scenario: Accepted roots in both languages

- **WHEN** the five toolbar cases inspect accepted content and normal or largest-text controls
- **THEN** all five destinations retain their actual native identity and navigation title
- **AND** Capital contains exactly one known synthetic EUR account with the full exact localized zero amount, while Transactions contains zero actual transaction rows
- **AND** the current Overview dashboard exposes its period and the previous/next-period controls instead of requiring Capital account rows
- **AND** toolbar labels and controls remain present and reachable without an obsolete empty-root substitute

#### Scenario: Explicit native Search lifecycle

- **WHEN** the three Search cases enter Transactions and activate Search
- **THEN** the native field and keyboard appear only after its command
- **AND** localized Close returns to the same root and a subsequent Search starts empty
- **AND** Search submission preserves the exact query with the keyboard dismissed, while explicit Clear removes that query
- **AND** no actual transaction result row is invented

#### Scenario: Separate unresolved boundaries

- **WHEN** another method fails Menu interaction or requested System appearance
- **THEN** the failed method remains unaccepted and does not become part of this eight-method fixture closure
- **AND** no audit filter, image baseline update, palette or production UI change is used to accept these fixtures

### Requirement: Shared machine-gate admission

Every heavy CI entry SHALL acquire the installed machine gate before execution. Its coordinator SHALL require the documented `BUILD_GATE_HELD=1` marker and SHALL NOT require host-specific slot metadata. It SHALL preserve child exit status and reject a missing or invalid held marker before launching the child.

#### Scenario: Gate provides the held marker without a slot

- **WHEN** the machine gate admits a phase with the held marker and no slot metadata
- **THEN** the phase runs and preserves its child's exit status

#### Scenario: Missing or invalid admission

- **WHEN** a phase has no valid held marker, with or without slot metadata
- **THEN** it fails before launching the child
- **AND** it does not invent admission metadata or bypass the machine gate

### Requirement: Captured financial date contrast fixtures
A financial date contrast fixture SHALL capture the accepted displayed source label before exact glyph measurement. It MUST require its semantic identity and nonempty value, and MUST NOT replace an earlier accepted date with a fresh wall-clock day. Existing contrast floors SHALL remain unchanged.

#### Scenario: Measurement crosses midnight
- **WHEN** a saved position date was captured before midnight and its contrast is measured afterward
- **THEN** the fixture measures that accepted displayed date rather than searching for the new current date

#### Scenario: Missing or changed semantic date label
- **WHEN** the date row is unavailable or lacks its expected semantic prefix
- **THEN** the fixture fails before OCR instead of treating another row or the current clock as the source

### Requirement: Native title recognition uses only the measured native pixels

The native rendered-title check SHALL recognize only the already measured visible title region in the actual capture raster. It SHALL retain original PNG and AX evidence, explicitly label any derived crop, preserve native image orientation and compare the recognized full phrase exactly under the existing reading policy.

#### Scenario: Actual raster differs from the projected AX grid

- **WHEN** the title AX grid projects571x127 pixels but its actual native CGImage contains570x126 pixels
- **THEN** the existing normalized visible region maps through actual raster dimensions to a contained integral raw crop
- **AND** only complete pixels inside that region are passed to Vision, with no implicit rectangle expansion, resampling or text repair

#### Scenario: Cardinal captures preserve their native orientation

- **WHEN** an original capture reports up, down, left or right orientation
- **THEN** normalized display geometry maps to the corresponding raw-pixel rectangle
- **AND** Vision receives that cropped CGImage with the same native orientation without rotating the raster
- **AND** a whole-capture region retains every original pixel in each supported pose

#### Scenario: Invalid or overflowing recognition geometry fails closed

- **WHEN** a region is empty, nonfinite, outside the unit bounds, smaller than a complete pixel, or uses unsupported orientation or invalid raster dimensions
- **THEN** it cannot receive a cropped recognition input or passing title credit
- **AND** a real one-pixel exclusion or overflow remains observable without extra tolerance or clamping

#### Scenario: Original whole-phrase and canvas gates remain strict

- **WHEN** the derived title crop is recognized
- **THEN** the existing exact full-phrase comparison still rejects an extra bullet, missing letters, truncation or a changed word
- **AND** no expected phrase, custom words, filtering or font/pose changes alter recognition input or acceptance
- **AND** original opacity, appearance floors, captures and native geometry assertions remain required

### Requirement: Reviewed color snapshot references

Existing color snapshot references SHALL match intended, reviewed source behavior on each exact supported profile. Recording SHALL create review candidates only. Normal comparisons SHALL remain exact and recording-disabled.

#### Scenario: Intended source color changes

- **WHEN** the committed caption role or selected Slate tint differs from an earlier reference
- **THEN** every candidate is inspected for exact text, layout, appearance and explained color regions
- **AND** primary meaning-changing status words remain primary
- **AND** each affected profile is generated on its own exact runtime

#### Scenario: Unexplained drift or incomplete validation

- **WHEN** any difference is unexplained or a profile has not passed normal comparison
- **THEN** that reference remains unaccepted
- **AND** no changed threshold, skipped test or recording result reports success

### Requirement: Exact compiled UI partition and results

CI SHALL partition one signed build's actual UI discovery into eight deterministic class-atomic batches. Each discovered leaf SHALL occur exactly once. Acceptance SHALL require every expected batch and exact passed leaf inventory, with no failure, skip, expected failure or cancellation.

#### Scenario: Exhaustive partition

- **WHEN** valid compiled discovery contains multiple classes
- **THEN** stable batches preserve whole classes and their exact distinct leaf union

#### Scenario: Missing or repeated execution

- **WHEN** a child result is absent, duplicated, foreign, incomplete or not passed
- **THEN** aggregate verification fails and retains the actual result

#### Scenario: Invalid discovery

- **WHEN** discovery is empty, malformed, duplicated or from another bundle
- **THEN** preparation fails without a source-regex or cached-discovery substitute

#### Scenario: Parameter execution status

- **WHEN** a passed test leaf has SDK Arguments execution children
- **THEN** every Arguments result must be exactly Passed, including when the summary and parent report success
- **AND** failed, skipped, expected-failure, null and missing argument results fail verification without restricting authentic unit identifiers to the UI selector syntax

### Requirement: Private owned native build reuse

CI SHALL run source checks and semantic analysis once. The native group SHALL make one fresh signed build in its own job, without data of a semantic analysis job, and reuse it only through a private current-run cache bound to source, absolute build checkout, owner, host and SDK. Wrong or unsafe cache inputs SHALL fail. Cleanup SHALL affect only validated current-run resources.

#### Scenario: Changed source or host

- **WHEN** a consumer sees different source, product hashes, host or SDK
- **THEN** it fails before tests rather than rebuilding or using a substitute

#### Scenario: Fresh signed products

- **WHEN** the native group prepares its products
- **THEN** it builds them in a new DerivedData directory of its private cache
- **AND** it fails when that directory already exists

#### Scenario: Cancellation and cleanup

- **WHEN** a native job fails or is cancelled
- **THEN** its ordinary diagnostic collectors and owned cleanup remain available
- **AND** missing work remains unaccepted and unrelated devices and caches remain intact
- **AND** each launched command owns a distinct process group, terminates and reaps its direct child, and stops descendants before returning the original cancellation status
- **AND** explicit snapshot recording uses the same cancellation boundary without signalling the parent or unrelated process groups

#### Scenario: Unsealed or source-mutated cache

- **WHEN** a consumer checks a cache before its signed products are sealed or after tracked source changes
- **THEN** reuse fails closed
- **AND** finalization can still remove only its own cache after a recording changes tracked baselines, using exact repository, checkout, run, attempt, commit, host, SDK, uid and directory identity
- **AND** cleanup does not change tracked source or remove a foreign cache

#### Scenario: Snapshot comparison

- **WHEN** a normal snapshot consumer runs
- **THEN** the exact supported profile is required and baseline recording remains disabled

### Requirement: Explicit complete workflow recovery

CI SHALL remove only its validated current-run cache at finalization, including after failed normal children. Missing or wrong-attempt products SHALL fail with an actionable whole-workflow rerun instruction, without cross-attempt reuse. Explicit snapshot recording SHALL use a separate candidate-only route and SHALL NOT require or earn normal twelve-job acceptance.

#### Scenario: Rerun only failed jobs after cleanup

- **WHEN** a new attempt lacks its own successful native preparation
- **THEN** the child fails and identifies rerun-all as the recovery
- **AND** it does not rebuild silently or reuse another attempt

#### Scenario: Explicit candidate generation

- **WHEN** workflow dispatch requests snapshot recording
- **THEN** the existing recording checks and candidate retention run separately
- **AND** normal comparison remains unchanged and no normal aggregate pass is reported

### Requirement: Owned test execution configuration

Normal CI SHALL preserve immutable signed Products and master xctestrun. It SHALL use an owned format1 child copy that expands documented test-root values and replaces only the three declared snapshot environment fields. Recording SHALL remain0. Only snapshot/all lanes SHALL require registered phone snapshot profiles; native-only and iPad lanes SHALL not require them.

#### Scenario: Normal child configuration

- **WHEN** a native child prepares its execution metadata
- **THEN** source/master bytes remain unchanged and all unrelated configuration values survive
- **AND** child artifacts are confined outside shared Products

#### Scenario: Unknown metadata or unsafe output

- **WHEN** the metadata format differs or an output could touch shared Products or an unrelated path
- **THEN** configuration fails without a fallback or partial accepted copy

#### Scenario: Native-only iPad execution

- **WHEN** the child executes the iPad lane without a snapshot profile
- **THEN** configuration does not reject it merely because the master contains snapshot targets

#### Scenario: Metadata inspection before cleanup

- **WHEN** setup or owned-resource recovery needs the selected Xcode version
- **THEN** it uses Apple xcrun for that metadata-only command without entering the PATH heavy-build wrapper
- **AND** compiler and test commands still require the machine gate and four jobs

#### Scenario: Cancellation at the create receipt

- **WHEN** cancellation arrives after native device creation returns but before its UUID is stored
- **THEN** the bounded creation receipt and owner save finish before cancellation is raised inside the owned cleanup guard
- **AND** lease, boot and test execution do not start, the exact newly created device is cleaned up, and the original cancellation remains143 or130

### Requirement: Exact approved Apple toolchain

The CI metadata and Apple setup boundaries MUST require Xcode 27.2 / 27B52,
Simulator SDK 27.2 and ARM64. The previous Xcode 27.1 / 27A9275 and SDK 27.1 tuple
MUST be rejected. This selection MUST NOT modify global Xcode selection or use a
fallback runtime, compiler or SDK.

#### Scenario: Current metadata

- **WHEN** CI metadata reports the approved Xcode build, SDK, source commit and architecture
- **THEN** its identity names 27B52 / 27.2 and names runtime build 24B8117

#### Scenario: Retired compiler or SDK

- **WHEN** either Xcode 27A9275 or SDK 27.1 is reported
- **THEN** the existing CI metadata boundary fails instead of accepting a compatible tuple

### Requirement: Explicit real-model qualification registration

Normal checks SHALL compile the real-model qualification method without registering it or emitting a disabled-test skip. Explicit qualification SHALL register and execute that unchanged method. Normal mandatory model readiness and failure tests SHALL remain registered. Normal results SHALL gain no model-generation credit or skip exception.

#### Scenario: Default validation

- **WHEN** normal host or Simulator tests are built without explicit capability registration
- **THEN** the optional real-generation method is absent from discovered tests
- **AND** its source still compiles and mandatory readiness and recovery tests execute

#### Scenario: Explicit available-model qualification

- **WHEN** the explicit capability build runs on a host with an available English model
- **THEN** the real adapter generates a grounded result with durable reopened history
- **AND** the ledger remains unchanged and original-result replay is verified

#### Scenario: Unavailable model during explicit qualification

- **WHEN** the explicit capability test finds its required model unavailable
- **THEN** it fails without a skipped or simulated positive result

### Requirement: Current-attempt CI diagnostic ownership

CI diagnostic collection SHALL select only native results registered for its current repository, run, attempt, commit, checkout and job before SDK access. Compact artifacts SHALL use a run/attempt/job-specific directory. Unknown ownership and unsafe paths SHALL fail collection. Failed-test export SHALL reject unreadable current results. Jobs that do not run native tests SHALL export no native results.

#### Scenario: Source job has an older corrupt result nearby

- **WHEN** the source job collects diagnostics and the checkout contains an older unreadable native result
- **THEN** the collector exports no native results and does not query that older bundle
- **AND** the old bundle cannot turn a successful source command into a failed source job

#### Scenario: Current native result has failures or was interrupted

- **WHEN** a current registered native result contains exact failed test identities, including after a nonzero native command
- **THEN** the collector retains original PNG and TXT attachments for those identities
- **AND** another attempt or job's results and compact attachments are excluded

#### Scenario: Current result is unreadable

- **WHEN** failed-test export reads the current registered result and it is incomplete or the SDK rejects it
- **THEN** collection exits nonzero and retains explicit collection errors and available compact facts
- **AND** a cached Passed summary cannot hide that error

#### Scenario: Ownership or path is unsafe

- **WHEN** a native receipt has a foreign identity, missing ownership, a symlink or an escaping result path
- **THEN** collection fails before querying that result through the SDK

### Requirement: Owned command groups retain a cleanup anchor

The native CI command helper SHALL retain its unreaped group leader until all
live group members have finished. It SHALL observe completion without releasing
this ownership anchor, preserve the actual command exit, and signal only a
verified owned group with live members. A zombie-only owned group SHALL be
reaped without group signals.

#### Scenario: A completed command has no live descendants
- **WHEN** an owned command exits with any status and its group contains no live members
- **THEN** cleanup reaps the original leader without signaling a zombie-only or recycled group and preserves the command status

#### Scenario: A command leaves live descendants
- **WHEN** an owned command exits or is interrupted while live owned group members remain
- **THEN** bounded cleanup retains its leader, terminates those members and reaps the leader, preserving timeout or cancellation and any cleanup denial

#### Scenario: The last live member exits before a signal
- **WHEN** group signaling returns EPERM after a live member was observed
- **THEN** cleanup finishes only if a fresh successful observation of the same unreaped owned group proves no live members; a live or unknown result preserves the original failure

#### Scenario: Metadata stays scoped to the owned group
- **WHEN** a command completes or needs cleanup
- **THEN** ordinary group cleanup queries only its exact owned PGID in modern Darwin mode with PID, PGID, effective UID and state
- **AND** only the separately specified late-exit proof may query its exact direct-child PID with parent identity
- **AND** a broad query, a different returned group, an unavailable observation or timeout cannot qualify successful cleanup

#### Scenario: The direct child exits before kqueue registration
- **WHEN** the exact owned PID and PROC/NOTE_EXIT registration returns EV_ERROR with ESRCH while Popen has not reaped the child
- **THEN** observation completes only after a single bounded modern ps query proves exactly one direct zombie child with matching PID, parent PID, PGID equal to PID and effective UID
- **AND** no wait, poll, group signal, retry or assumed success substitutes for that proof
- **AND** the unchanged group cleanup still handles all live descendants before reaping the leader and returning its actual zero or nonzero status

### Requirement: Owned command group cleanup fails closed

Unknown membership, a reaped leader, foreign ownership, live cleanup denial or
surviving live descendants SHALL fail closed. Original phase deadlines and
cancellation SHALL remain effective, and cleanup SHALL reap the direct child
even on failure.

#### Scenario: Ownership cannot be proved
- **WHEN** group metadata is malformed, unavailable, foreign or lacks the original unreaped leader
- **THEN** the helper does not signal that group and reports failure instead of assuming cleanup succeeded

#### Scenario: Late-exit ownership proof is not established
- **WHEN** the event identity, filter, NOTE_EXIT flag or error differs, or the direct-child proof is live, missing, malformed, duplicate, foreign, unknown, unavailable or already reaped
- **THEN** the original observation error remains a failure and the helper grants no command or native acceptance
- **AND** metadata timeouts and cancellation propagate unchanged, while existing bounded group cleanup still handles owned descendants, reaps only the owned direct child and preserves cleanup errors

### Requirement: Adaptive fixtures exercise accepted native content

Installed-app adaptive validation SHALL establish a fresh accepted account and exercise current native destinations, actions and independent navigation stacks. It SHALL preserve complete toolbar, Search, keyboard, selection, largest-text and canonical orientation assertions.

#### Scenario: Five destinations rotate with native chrome

- **WHEN** the accepted app rotates between portrait and landscape on its dedicated device
- **THEN** all five current native destinations, toolbar actions and selected destination remain available
- **AND** Transactions Search retains its active field, keyboard and single native close control

#### Scenario: Analytics stack survives destination and sheet changes

- **WHEN** the actual account-analysis page is open across rotation, a destination change and Add/Settings sheets
- **THEN** the page context remains in the independent Analytics stack
- **AND** returning with the native Back control shows current Analytics content

#### Scenario: Largest Russian controls remain complete

- **WHEN** all roots and sheets are reviewed at the largest Russian text size in both orientations
- **THEN** current native content, full Manual button, settings privacy control and retained selection remain reachable and readable

#### Scenario: Every supported pose returns to canonical Portrait

- **WHEN** the dedicated device passes through each supported portrait or landscape pose
- **THEN** the fixture preserves exact setter and observed bitmap-orientation checks with full-device captures
- **AND** cleanup returns the actual app window and Overview dashboard to canonical Portrait
- **AND** its accepted account remains reachable on Capital before the fixture returns to the selected Overview

### Requirement: Prepared UI test books

In DEBUG builds only, a UI test SHALL start in an accepted book that the app writes from `-native-test-book` into the empty isolated store of `-native-test-store`, through the application commands that the screens use. A relaunch with the same store SHALL write nothing. A test that checks a setup flow itself SHALL keep that flow in the interface.

#### Scenario: First open of a prepared book

- **WHEN** a UI test launches a fresh isolated store with a prepared book of two EUR accounts, a category, and one expense
- **THEN** Overview shows exactly the two accounts with their opening balances less the expense
- **AND** Transactions shows the one expense with its category

#### Scenario: Relaunch of a prepared book

- **WHEN** the same test relaunches the same store with the same prepared book
- **THEN** the accounts, balances, and the one expense are unchanged and nothing is written twice

#### Scenario: Release build

- **WHEN** the Release app is built
- **THEN** it contains no prepared-book type and does not read the launch argument

### Requirement: Complete local UI lane on Simulator clones

The complete local `ui` lane SHALL run as one command with one build on four clones of the dedicated Simulator unless `VEYRANDI_TEST_WORKERS` sets another count from 1 to 8. A filtered run and every other lane SHALL use one device unless that variable sets the count for the `ui` lane. CI SHALL keep one worker.

#### Scenario: Complete and filtered runs

- **WHEN** `tools/test-ios.sh --full ui` runs with no worker count
- **THEN** xcodebuild receives parallel testing with four workers
- **AND** a filtered `ui` run without a worker count receives parallel testing disabled

### Requirement: Largest text size tests in their own lane

The `large-text` lane SHALL run each UI test whose own body launches the largest text size, on four clones like the complete `ui` lane. The `ui` lane SHALL leave out those tests. A large-text lane that finds no such test SHALL fail before xcodebuild starts. The owner runs the `large-text` lane on request or for release validation (owner decision of 2026-11-28).

#### Scenario: The two lanes split the UI bundle

- **WHEN** `tools/test-ios.sh --full ui` runs
- **THEN** xcodebuild selects `VeyrandiUITests` and skips each largest text size test by name
- **AND** `tools/test-ios.sh --full large-text` selects only those tests

### Requirement: Targeted local Simulator runs by default

`tools/test-ios.sh` SHALL run targeted tests by default: a lane and one or more `Target/Class[/method]` filters of that lane. A complete lane SHALL need `--full <lane>`. Each other form SHALL fail with exit status 2 before the Simulator check or a build (owner decision of 2026-11-28).

#### Scenario: Targeted run

- **WHEN** `tools/test-ios.sh ui VeyrandiUITests/SampleTests` runs
- **THEN** xcodebuild selects only `VeyrandiUITests/SampleTests`

#### Scenario: Lane without filters

- **WHEN** `tools/test-ios.sh ui`, `tools/test-ios.sh ipad`, or `tools/test-ios.sh all` runs with no `--full`
- **THEN** the script exits with status 2 and names `--full`
- **AND** it does not ask for `VEYRANDI_SIMULATOR_ID`

#### Scenario: Bare target

- **WHEN** `tools/test-ios.sh ui VeyrandiUITests` runs
- **THEN** the script exits with status 2 before a build

#### Scenario: Complete lane on request

- **WHEN** `tools/test-ios.sh --full ipad` or `tools/test-ios.sh ipad --full` runs
- **THEN** the script runs the complete `ipad` lane

#### Scenario: Full flag with a filter

- **WHEN** `tools/test-ios.sh --full ui VeyrandiUITests/SampleTests` runs
- **THEN** the script exits with status 2 before a build

### Requirement: Bounded parallel Python source-check runner

The complete source-check Python runner SHALL execute every discovered test ID with at most the smaller of eight and the host CPU count concurrent worker processes. It SHALL reject zero discovered tests and continue to reject test failures, import errors, count mismatches and missing worker results. It SHALL retain parallel batching and SHALL NOT narrow test selection or change application behavior. This requirement replaces "Bounded nonempty Python source-check runner" of the `add-app-navigation-shell` change.

#### Scenario: High-core host

- **WHEN** the public runner starts on a host reporting more than eight CPUs
- **THEN** a bounded concurrency regression observes no more than eight simultaneous test workers
- **AND** all discovered test IDs still execute

#### Scenario: Low-core host

- **WHEN** the public runner starts on a host reporting two CPUs
- **THEN** a bounded concurrency regression observes no more than two simultaneous test workers

#### Scenario: Empty discovery

- **WHEN** the selected source-test directory discovers zero tests
- **THEN** the runner exits nonzero with an explicit diagnostic
- **AND** it does not report a successful complete Source check

### Requirement: Swift package locks and host cache

Host package tests SHALL use only the committed package versions. Each host pin SHALL match the identity, source, version and revision in the Xcode workspace lock. The cache prefix SHALL include all resolved host pins.

#### Scenario: The locks differ

- **WHEN** a host dependency is missing from the workspace lock or has a different source, version or revision
- **THEN** the host check fails before package tests and CI cannot reuse cached products

#### Scenario: A dependency changes

- **WHEN** a transitive revision changes in both locks
- **THEN** neither a full nor a partial cache restore can reuse the previous build
- **AND** an ordinary source edit with the same package graph and pins keeps the incremental restore prefix

### Requirement: Concurrent independent source checks

The local check command SHALL first check the pinned tool versions. It SHALL then start every independent source check at the same time and wait for all of them to finish. It SHALL keep the output of each check apart from the output of the other checks. When one or more checks fail, it SHALL print the name and the complete output of each failed check to standard error, exit nonzero, and not start the package tests. When all checks pass, it SHALL run the package tests and the coverage floor in the same order and with the same arguments as before. It SHALL run every source check that it ran before, and it SHALL NOT retry a failed check or report a pass for a check that stopped without an exit status.

#### Scenario: All source checks pass

- **WHEN** every source check exits zero
- **THEN** the package tests start only after the last source check has finished
- **AND** the package test, coverage export, and coverage floor commands are unchanged

#### Scenario: One source check fails

- **WHEN** one source check exits nonzero while other checks still run
- **THEN** the command waits for the other checks, prints the failed check's name and its complete standard output and standard error to standard error, and exits nonzero
- **AND** it does not start the package tests

#### Scenario: Several source checks fail

- **WHEN** two or more source checks exit nonzero
- **THEN** the command names each failed check with its own output, not mixed with the output of another check

#### Scenario: A tool version differs

- **WHEN** a pinned tool reports a different version
- **THEN** the command exits nonzero before it starts any source check

### Requirement: Source checks reuse unchanged artifact results

A source check MAY skip work only when its inputs are provably unchanged since a passing run. The graphics LFS check SHALL use Git's comparison of working files with the index instead of a full rehash, and it SHALL reject graphics entries that Git does not compare because they are marked assume-unchanged or skip-worktree. A reused result SHALL be reported as reused.

#### Scenario: An edited graphics file

- **WHEN** the bytes of a hydrated graphics file differ from its staged LFS object
- **THEN** the graphics LFS check fails and names the file

#### Scenario: A hidden graphics entry

- **WHEN** a graphics entry is marked assume-unchanged or skip-worktree
- **THEN** the graphics LFS check fails and names the entry

### Requirement: Measured outside-menu dismissal

Native menu-dismissal fixtures MUST use one measured native-window-relative tap
outside the complete owning menu collection and every command frame. They MUST
retain the original screenshot, AX, geometry and chosen point before the tap.

#### Scenario: Complete native menu bounds exceed the painted popup

- **WHEN** the menu collection extends beyond the visibly painted popup
- **THEN** the dismissal point lies outside its complete measured frame and every menu command
- **AND** one native tap must make the original menu item disappear within the original bound

#### Scenario: The free top strip belongs to the system status area

- **WHEN** a native menu viewport leaves space above the actual root navigation bar
- **THEN** the fixture binds one matching native root bar in the same window and excludes the system area above its measured top from candidate targets
- **AND** without a complete 44-point outside band, the largest outside band inset by one point from each edge supplies the target
- **AND** the target still lies outside the complete viewport, with the same single tap and original disappearance deadline
- **AND** missing, ambiguous or invalid native bar geometry fails before any tap

### Requirement: Outside-menu dismissal fails closed and keeps original assertions

Missing, ambiguous, non-finite, empty or unsafe geometry MUST fail without a
tap. The original ten-second menu disappearance assertion and existing privacy,
root and navigation assertions MUST remain unchanged. Fixtures MUST NOT retry or
select a command as a dismissal substitute.

#### Scenario: No verified free point exists

- **WHEN** the owning collection is ambiguous or invalid, or no safe point exists inside the measured window
- **THEN** original pixels, AX and available geometry are retained
- **AND** the fixture fails without tapping or treating missing geometry as successful closure

### Requirement: Accepted native Menu fixture journeys

The five remaining sheet/Menu fixtures SHALL use real first-account setup in fresh stores before accepted-shell commands. They SHALL retain their original Menu, Settings, privacy and semantic-audit checks and require the localized entry cards and the save destination.

#### Scenario: Three semantic-audit journeys

- **WHEN** the English normal, English largest or Russian largest sheet/Menu audit runs
- **THEN** it reaches the accepted Overview and opens Add, Settings, More and the space Menu
- **AND** elementDetection, hitRegion, sufficientElementDescription and trait remain enforced at every original audit point

#### Scenario: Active-space commands on every root

- **WHEN** the English Menu journey visits all five accepted roots
- **THEN** each Menu retains the selected current space and exactly two rows
- **AND** the Overview Menu Settings command opens the actual Settings sheet

#### Scenario: Russian sheets and Menu

- **WHEN** the Russian journey opens Add from accepted Overview
- **THEN** the two manual actions show Быстрый ввод and Полная форма at the default text size and the sheet identifies the save destination
- **AND** Settings privacy checks and the selected-space Menu assertions remain intact

### Requirement: Lifecycle fixtures exercise accepted native content

Lifecycle fixtures SHALL create the first account through real native setup in an isolated namespace. They SHALL retain original scene-state and app-switcher privacy assertions and SHALL inspect current account and analysis content.

#### Scenario: Account and analysis context survive lifecycle transitions

- **WHEN** the accepted app backgrounds, resumes and then relaunches with the same test namespace
- **THEN** analysis context and hidden state survive resume
- **AND** process relaunch returns to Overview with amounts still hidden and the saved account present

#### Scenario: Accepted content receives the app-switcher privacy cover

- **WHEN** an accepted root or Settings sheet enters the app switcher with amounts hidden
- **THEN** the original positive control, real system-card capture and image assertions execute unchanged

### Requirement: Measured hosted CI phase bounds

CI SHALL bound source and Release at 60 minutes each, semantic analysis at 240, the signed build and discovery of the native group at 75, each native lane at 50, final verification at 10 and recording at 20. Outer steps SHALL allow five more minutes for cleanup. Each job SHALL cover its step limits within 350 minutes. Native coordinators SHALL own their deadline and reap their children before exit. A timeout MUST fail without omitting tests.

#### Scenario: Full semantic work exceeds the old bound

- **WHEN** the retained complete semantic run spans91minutes49.852seconds of admitted elapsed metadata
- **THEN** CI provides the separately bounded 240-minute admitted semantic phase
- **AND** the outer step also permits bounded cleanup
- **AND** the allowance does not claim a faster future run or change native assertions

#### Scenario: Deadline at the native create receipt

- **WHEN** an admitted deadline arrives after device creation returns but before the exact UUID is saved
- **THEN** the creation receipt and owned metadata finish before the deadline is raised
- **AND** only the new device and its owned child processes are cleaned up
- **AND** the phase fails, no native body or lease begins, and unrelated resources remain intact

#### Scenario: Cancellation at a child-process receipt

- **WHEN** cancellation arrives after process creation returns but before the caller stores its handle
- **THEN** the exact child handle is stored before the original interruption or termination status propagates
- **AND** bounded cleanup reaps that direct child, including when group signalling is denied
- **AND** group cleanup errors remain visible failures or notes on the original cancellation, without granting cleanup acceptance

#### Scenario: Step limits stay inside the job limit

- **WHEN** a job declares its step limits
- **THEN** the job limit covers the sum of all outer step limits and is at most 350 minutes
- **AND** timeout, cancellation and nonzero child status remain failures with owned cleanup

### Requirement: Installed privacy cover regression

E2e tests SHALL inspect the system app-switcher card of the installed
application with amounts hidden, first on a root and then with Settings open.
They SHALL assert that the whole application card interior is opaque and uniform
outside the app name, without sheet contours or dimmed presenting content.

#### Scenario: Hosted privacy visual boundary

- **WHEN** the snapshot bundle compares the privacy surface
- **THEN** it renders the production PrivacyCover view directly with its reviewed baseline
- **AND** it does not inject a synthetic inactive scene or claim native root/sheet cover wiring
- **AND** the duplicate hosted sheet-cover case is absent and the recording inventory matches the actual cases

### Requirement: Installed privacy cover capture boundary

The capture SHALL center the exact Veyrandi card with bounded native paging if
another application card is selected. It SHALL require the whole card to fit the
native screen before cropping, without intersecting away missing content. A
visible-content control SHALL prove that the capture reads the application card
rather than the SpringBoard label.

#### Scenario: Native card boundary calibration

- **WHEN** the checker excludes SpringBoard pixels outside the native card contour and its measured antialiasing boundary
- **THEN** the curved boundary excludes no more than the supported three-pixel antialiasing region
- **AND** the four-pixel flat boundary and detection of all sixteen pixels in the valid corner marker remain unchanged
- **AND** internal sheet chrome, nonuniform interior pixels, unexpected text, or nonopaque content still fail

### Requirement: Installed privacy cover wiring regression

Removing the sole AppShell scene/window cover integration SHALL fail both root
and Settings regressions; restoring it SHALL make both pass. No redundant sheet
cover SHALL be retained for a separate mutation test. Foreground return SHALL
restore the prior screen, sheet, and hidden state.

#### Scenario: Root cover wiring

- **WHEN** amounts are hidden and the app switcher opens over Overview
- **THEN** the application card shows only Veyrandi
- **AND** removing the sole scene/window cover integration from AppShell fails both privacy regressions

#### Scenario: Sheet cover wiring

- **WHEN** Settings is open with amounts hidden and the app switcher opens
- **THEN** the application card shows only Veyrandi
- **AND** removing the same sole AppShell integration fails both privacy regressions
- **AND** restoring it makes both pass with Settings still presented after foreground return

### Requirement: Installed iPad UI lane

The test runner SHALL offer an ipad lane for the existing UI bundle. It SHALL
reject a phone destination before building that lane. The lane SHALL exercise
the five destinations and root controls, native Search activation and Cancel in
both orientations and at largest Russian text, sheet dismissal, and stack
retention while changing native sidebar or tab presentation and orientation.

#### Scenario: iPad validation

- **WHEN** the ipad lane runs on a dedicated supported iPad Simulator
- **THEN** its installed-app navigation, toolbar, sheet, and orientation scenarios pass
- **AND** screenshot evidence includes the native sidebar or top tab bar
- **AND** its native orientation regression proves canonical Portrait cleanup after all four supported iPad poses

#### Scenario: Wrong device

- **WHEN** the ipad lane receives an iPhone Simulator identifier
- **THEN** it fails before any build or test starts

### Requirement: Installed iPad lane coverage and screenshots

The ipad lane SHALL include the native Portrait-cleanup regression after all
four supported iPad poses, bringing the selected lane to its known case inventory. Shared
adaptive UI scenarios SHALL also run in the normal UI and full gates, without
skipped tests. Screenshots SHALL show the native chrome in normal and larger
text and the dark appearance.

#### Scenario: Complete iPad lane selection

- **WHEN** the ipad lane is selected
- **THEN** it runs its known case inventory, including the native Portrait-cleanup regression after all four supported iPad poses
- **AND** the shared adaptive UI scenarios also run in the normal UI and full gates without skipped tests

### Requirement: Sheet focus request boundary

The shell SHALL request accessibility focus only after the sheet dismissal
callback. Add SHALL request its Add control and Settings SHALL request its
avatar, including Settings opened from the space menu. The target SHALL include
the presenting root so hidden stacks cannot compete for focus. A new
presentation SHALL clear the old request.

#### Scenario: Dismissal timing and target

- **WHEN** Add or Settings is dismissed on Planning while Analytics holds a page
- **THEN** only the callback requests the matching Planning control
- **AND** Analytics retains its page

#### Scenario: Repeated sheet presentation

- **WHEN** the same sheet is opened and closed again
- **THEN** a fresh focus request follows dismissal
- **AND** the earlier request does not focus a hidden root

### Requirement: Sheet focus evidence boundary

Model tests SHALL prove these requests and navigation preservation; Simulator
tests SHALL prove dismissal and reachable target controls. Neither SHALL claim
observed VoiceOver focus or speech.

#### Scenario: Focus evidence by test kind

- **WHEN** the sheet focus requests are validated
- **THEN** model tests prove the requests and navigation preservation, and Simulator tests prove dismissal and reachable target controls
- **AND** neither claims observed VoiceOver focus or speech

### Requirement: Bounded shared test execution

The repository check SHALL compile Swift package tests with at most four jobs and SHALL execute at most four Swift Testing cases concurrently. It SHALL retain all seven bundles, coverage instrumentation, combined production coverage, and every existing assertion and time bound. Concurrent readers within an individual test SHALL remain supported.

#### Scenario: Complete shared validation on the development host

- **WHEN** the repository check runs the shared test suite while another task uses the host
- **THEN** Swift Testing uses a maximum parallelization width of four
- **AND** all shared cases and the unchanged production coverage floor remain required

### Requirement: Retained combined package coverage diagnostics

The repository check SHALL preserve the combined report from all seven package test bundles at `.local-output/package-coverage.json` before the coverage verifier runs. The verifier SHALL report the exact covered and executable production line counts with the measured percentage and existing floor. Normal Apple CI SHALL include that exact report in its always-run diagnostics upload, including when the floor fails. The production coverage algorithm and floor SHALL remain unchanged.

#### Scenario: Coverage floor failure after passing tests

- **WHEN** all package tests pass but combined production coverage is below the tracked floor
- **THEN** validation fails with the exact covered and executable line counts
- **AND** the byte-identical combined report already exists at `.local-output/package-coverage.json` and remains available for the always-run CI upload
- **AND** the failure does not lower the floor or claim an unobserved missing-line cause

### Requirement: Canonical portrait isolation for rotating fixtures

Rotating shell UI fixtures SHALL use their dedicated destination in canonical
Portrait before work and return it to Portrait after work, including after
failure. They SHALL not promise to preserve an original physical pose reported
as Unknown or infer upside-down orientation from UIImage.up, which the observed
SDK capture also uses for inverted pixels.

#### Scenario: Unknown provider after rotation

- **WHEN** a dedicated fixture starts in Portrait, rotates, and the provider is set to Unknown without changing the actual pose
- **THEN** cleanup returns the actual screen and app window to canonical Portrait
- **AND** it does not treat Unknown getter readback as successful cleanup

#### Scenario: Supported device poses return to Portrait

- **WHEN** the regression exercises four supported iPad poses or three supported phone poses
- **THEN** cleanup returns to canonical Portrait after each pose
- **AND** it does not require UIImage.down to encode upside-down pixels or claim to preserve an unobservable original pose
- **AND** the actual pre/post PNG evidence does not claim that a separate OCR or system appearance failure is resolved

### Requirement: Failure-safe Portrait cleanup for rotating fixtures

Failure-safe cleanup SHALL use a synchronous nonisolated global native Portrait
setter, without capturing the test instance, a speculative pose mapper,
unchecked Sendable, an asynchronous actor hop, or a synchronous waiter. It SHALL
retain actual bitmap evidence in an XCTest activity.

#### Scenario: Fail-fast assertion still cleans up

- **WHEN** an async main-actor UI test fails with continueAfterFailure disabled
- **THEN** synchronous cleanup returns to Portrait without waiting for a teardown task on the held actor
- **AND** the earlier natural old-getter red and interrupted async cleanup remain historical evidence, without crediting diagnostic SIGTERM as natural cleanup or green

### Requirement: Native Portrait regression for rotating fixtures

The native regression SHALL check the concrete Portrait getter, screen metadata
and portrait app window, with pre/post PNG inspection. Existing fail-fast,
appearance, OCR, bounds, and ink assertions SHALL remain unchanged.

#### Scenario: Native Portrait regression

- **WHEN** the native Portrait regression runs
- **THEN** it checks the concrete Portrait getter, screen metadata and portrait app window, with pre and post PNG inspection
- **AND** the existing fail-fast, appearance, OCR, bounds and ink assertions are unchanged

### Requirement: Atomic counters for concurrent package coverage

Shared test coverage instrumentation SHALL update profile counters atomically when test cases run concurrently. The installed Swift SDK SHALL support the test-only LLVM atomic counter option, verified by its option help and a bounded real multithreaded profile probe before the repository command adopts it. Compilation jobs, Swift Testing width, all seven bundles, coverage exports, production filtering, assertions, and the tracked floor SHALL remain unchanged.

#### Scenario: Concurrent instrumented calls

- **WHEN** four workers call the same instrumented Swift branch a known number of times
- **THEN** atomic instrumentation records the exact call count and uses atomic counter instructions
- **AND** the probe is compiler evidence rather than shared-suite or hosted acceptance

#### Scenario: Repeated full package coverage

- **WHEN** the full seven-bundle package suite runs three times with unchanged source and atomic instrumentation
- **THEN** every test and the existing production coverage floor remain required on every run
- **AND** the exact combined counts and detailed counters for the two observed variable files are checked for impossible unsigned underflow
- **AND** a remaining coverage failure is reported rather than hidden with test-only count boosting or a lower floor

### Requirement: Deterministic invalid HTTP completion regression

Integration regression tests SHALL exercise completion with no error and no HTTP response before the existing body collector's continuation starts. The test SHALL assert the existing typed `SecureHTTPError.invalidResponse` result through its native delegate completion and start interfaces. It SHALL not rely on late cancellation callbacks to cover that failure boundary. This is coverage of pre-existing correct behavior, with no production change or fabricated behavior red.

#### Scenario: Response-free completion before registration

- **WHEN** native completion reports no error before registration and no HTTP response was received
- **THEN** starting the continuation delivers `SecureHTTPError.invalidResponse`
- **AND** the test does not start a network request or change production behavior, assertions, or the coverage floor

### Requirement: Actual normal-lane result verification

Every normal Simulator lane SHALL verify its generated xcresult summary before
reporting success. The result SHALL be Passed, with a positive total, every test
passed, and no failed, skipped, or expected failures. A successful Xcode exit
alone SHALL not earn acceptance.

#### Scenario: Successful Xcode command executed no tests

- **WHEN** Xcode exits successfully but the actual result summary reports zero tests
- **THEN** the normal runner fails without reporting a lane pass
- **AND** it retains the result summary for diagnosis

### Requirement: iPad lane result and sidecar verification

The dedicated ipad lane SHALL also verify exactly its distinct known passed UI
cases in the SDK test tree, including orientation restoration. Unique summary
and iPad test-tree sidecars SHALL be retained with CI diagnostics on success or
failure. Recording remains a separate command with its existing expected-failure
verifier.

#### Scenario: Incomplete or skipped iPad acceptance

- **WHEN** Xcode exits successfully but the iPad report lacks a known case, a skip, an expected failure, or a different case inventory
- **THEN** the dedicated lane fails
- **AND** a complete SDK report with its known distinct passed cases passes the verifier without being treated as mock live proof

#### Scenario: Exact orientation method selection

- **WHEN** the dedicated ipad lane selects the orientation regression
- **THEN** it uses the exact selector `VeyrandiUITests/ShellOrientationTests/testRotationFixturesReturnToPortraitAfterEverySupportedPose`
- **AND** the result tree still proves that method executed and passed, while all and ui keep the complete UI bundle

### Requirement: Owned-phone appearance preflight

After booting its exact job-owned phone, Apple CI SHALL perform one live CLI
Dark then Light transition before testing. It SHALL retain both appearance
getters and actual screenshots, using the built-in Settings app only as a
diagnostic foreground surface and terminating it before tests. This
initialization remains an experiment until exact-head native tests pass.

#### Scenario: Getter Dark with actual Light canvas

- **WHEN** a hosted run requests Dark and reads a Dark provider but the actual opaque canvas remains Light
- **THEN** the strict UI test still fails
- **AND** the next run's one-time owned-device CLI preflight retains actual mode images without claiming the getter proves delivery

### Requirement: Owned-phone preflight limits

The preflight SHALL not override the application style, retry a failed test, restart a shared service, erase data, or weaken the actual-canvas oracle.

#### Scenario: Preflight does not hide a mode failure

- **WHEN** the preflight reads the requested appearance but a strict UI test finds a different actual canvas
- **THEN** the strict UI test still fails
- **AND** the preflight does not retry, restart a service, or erase data

### Requirement: Native rendered-text completeness equivalence

Installed rendered-text checks SHALL retain exact canonical accessibility
labels, full element-capture geometry, complete visible-glyph ROI, actual opaque
canvas checks and original native crops. Their OCR completeness comparison SHALL
permit only Unicode lowercase equivalence and a native line-break hyphen
supported by independent OCR geometry. This comparison proves content
completeness, not the capitalization of each rendered glyph.

#### Scenario: Case-only recognition error

- **WHEN** the actual complete Add crop contains "пока" and Vision recognizes the Cyrillic case variant "поКа"
- **THEN** the semantic reading compares equal without altering canonical labels or native pixels
- **AND** a different letter, script, accent or missing word still fails

### Requirement: Rendered-text normalizer input and preserved characters

The normalizer SHALL receive recognized strings and boxes, not the expected
phrase. It SHALL preserve all other characters, including ellipsis, missing-word
boundaries, word-internal hyphens, punctuation, diacritics and confusable
letters. It SHALL NOT use language correction, custom words, retries, fuzzy
matching or an expected-character filter.

#### Scenario: Independent rejection regressions

- **WHEN** the pure test-support normalizer receives ellipsis, omitted syllables or descriptions, word-internal or double hyphens, or a same-row fragment
- **THEN** regression tests prove it does not turn that incomplete or ambiguous reading into the canonical phrase
- **AND** controlled strings and boxes are unit evidence, not installed-app rendering proof

### Requirement: Rendered-text line-break join

A join SHALL require one ASCII hyphen at the end of a recognized line, preceded
by a letter, and a lowercase letter at the start of the next geometrically
separate lower line. Determine continuation from the raw recognition before
lowercasing. Preserve ordinary line whitespace except this proved continuation
boundary. A lexical hyphen that cannot be distinguished from a wrap SHALL fail
canonical comparison rather than be repaired using the expected phrase.

#### Scenario: Native line-break continuation

- **WHEN** native pixels show the complete Russian word split across distinct lines as "Планирова-" and "ние пока недоступно"
- **THEN** the expected-independent reading retains the complete word for the canonical phrase comparison
- **AND** a missing syllable, ellipsis or omitted following word still fails

### Requirement: Rendered-text join geometry

Geometry SHALL have finite coordinates and positive dimensions; prove the
relation between observed rows, not an absolute zero-to-one range for a Vision
estimate. The native estimate MAY slightly extend beyond a crop edge. This SHALL
NOT relax the separate full visible target, ROI or opaque canvas checks.
Nonfinite or empty boxes SHALL NOT qualify. Same-row fragments, right-hand
peers, a second hyphen or ambiguous geometry SHALL NOT qualify.

#### Scenario: Join geometry does not qualify

- **WHEN** a recognized line ends with a hyphen but a box is nonfinite or empty, or the next fragment is on the same row or to the right
- **THEN** the join does not qualify
- **AND** the separate full visible target, ROI and opaque canvas checks stay unchanged

### Requirement: Compact diagnostics before full SDK upload

The full SDK artifact upload SHALL allow ten minutes. Its contents, action,
conditions and retention SHALL remain unchanged. Apple CI SHALL always upload
compact SDK summary and test-tree JSON, package coverage and bounded logs in a
separate artifact before its existing full SDK artifact upload.

#### Scenario: Full artifact transfer does not finalize

- **WHEN** the full SDK upload times out after transferring data
- **THEN** a separate compact upload has already been attempted
- **AND** actual failure metadata is present in the verification console independently of artifact service success

#### Scenario: Full SDK transfer exceeds the old capacity

- **WHEN** two complete uploads reach the five-minute deadline after transferring 243,269,632 and 234,881,024 bytes without finalizing
- **THEN** the full SDK upload has ten minutes with the same action, artifact contents, conditions and retention
- **AND** no retry, continue-on-error, filtering, test omission or assertion change is introduced
- **AND** successful test gates remain distinct from the failed artifact receipt until the new upload completes on the exact head

### Requirement: Failed test attachments and failure metadata

Apple CI SHALL export original PNG and TXT attachments for exact failed test
identities from SDK summaries, including keepAlways attachments, with bounded
collection and explicit incomplete-export errors. No image resizing or redraw,
assertion change, retry or test omission is permitted. On rejection, the
normal-result verifier SHALL print bounded actual SDK failure metadata to the
console, retaining test identity and available message/file/line fields.

#### Scenario: Failed test attachments are keepAlways

- **WHEN** a failed test has PNG and TXT attachments not marked associated with failure
- **THEN** the collector exports them by that exact SDK test identity
- **AND** passed-test attachments and videos are not exported

#### Scenario: Diagnostic export is incomplete

- **WHEN** an SDK command fails or the bounded collection deadline expires
- **THEN** partial original files and explicit errors remain available for the always-run upload
- **AND** the full artifact upload still runs with its specified capacity and unchanged contents

### Requirement: Python source-check runner keeps the caller directory

The runner SHALL retain the caller working directory in parent discovery and
worker import paths, as the original module-entry unittest discovery command
did.

#### Scenario: Tests import a package in the caller directory

- **WHEN** the public runner is launched by absolute script path from a caller directory whose separate test directory imports a sibling package
- **THEN** parent discovery and child execution both resolve that caller package
- **AND** every case executes without suppressing or excluding import errors

### Requirement: Measured raster recognition input

Native complete-phrase recognition SHALL analyze actual screenshot pixels inside the measured visible text region. It SHALL retain original captures and geometry. It MUST fail for empty or invalid regions, missing text, ellipsis and unexpected recognized characters. It SHALL NOT repair the recognized phrase from the expected text.

#### Scenario: Leading decorative image in a combined native label

- **WHEN** the native label capture includes a decorative image before the complete title
- **THEN** recognition input excludes only pixels outside the measured title viewport
- **AND** the original complete title comparison remains exact

#### Scenario: Fractional native geometry

- **WHEN** native point bounds do not divide evenly on the actual screenshot grid
- **THEN** the recognition crop stays inside the measured viewport and actual raster bounds
- **AND** an empty or invalid crop fails instead of passing with accessibility text

#### Scenario: Complete text inside a wide native row

- **WHEN** the measured visible text capture contains a complete caption and surrounding row decorations
- **THEN** recognition first detects all text observations inside that measured capture
- **AND** the final input encloses the union of every observation, rounded outward on the original raster with a fixed two-pixel margin and bounded by that raster
- **AND** empty or nonfinite geometry fails instead of selecting a subset or changing the expected phrase
- **AND** both original and final pixels, observation geometry and raw readings are retained
- **AND** accurate recognition, the requested language, disabled language correction, top-one reading and exact complete-phrase comparison remain unchanged
- **AND** crop selection never depends on recognized words, expected text, confidence or an audit result
- **AND** complete-phrase and exact-token glyph measurements use the same observation-based input; exact tokens retain their original currency, sign and boundary checks and their glyph coordinates refer to that input

#### Scenario: Scaled app-switcher image with a decorative leading symbol

- **WHEN** a visible Add positive control reads the actual scaled app-switcher card
- **THEN** it maps the complete measured title viewport after the native keyboard image into the actual card raster
- **AND** it recognizes those original pixels with the same exact complete-title comparison
- **AND** it retains the complete original card, measured geometry and raw recognition observations
- **AND** hidden-card privacy checks still inspect the complete card without this title crop

### Requirement: Scoped accepted-opening assertions

Native export fixtures SHALL verify accepted setup and relaunch through the uniquely named account row with its original currency and complete opening balance. They SHALL retain the original export-scope, disabled-delivery and no-pending-file assertions. A global cash-flow text query SHALL NOT stand in for account persistence.

#### Scenario: Accepted opening below the initial Overview viewport

- **WHEN** the export fixture creates its EUR account with the original 500 opening
- **THEN** it waits for the actual Overview and reveals the accepted account row through bounded native scrolling
- **AND** that unique row identifies the original account, EUR currency and complete €500.00 balance
- **AND** the cash-flow summary can correctly remain No records

#### Scenario: Empty scope and retained accepted opening

- **WHEN** the fixture deselects all books and then selects the original book again
- **THEN** scope selection stays enabled, delivery stays disabled while empty and selection creates no pending original file
- **WHEN** the same isolated store is relaunched
- **THEN** the revealed original account row still identifies the same currency and complete €500.00 balance

### Requirement: Native financial fixtures retain exact independent boundaries

Goal fixtures SHALL compare exact purpose-bearing full-currency speech
separately from exact visible money on the same original row capture.
Notification fixtures SHALL establish the actual pre-command authorization and
preserve complete pending, Recheck, relaunch and off behavior.

#### Scenario: Native popup disappearance observations share one deadline

- **WHEN** the original measured outside tap dismisses a native popup
- **THEN** the original item and its original native popup owner must both be observed absent within one shared ten-second deadline
- **AND** each public non-existence wait receives only its positive remaining budget
- **AND** a late result or an unobserved element fails, with no extra tap or extended wait
- **AND** sheet state and the selected root remain unchanged
- **AND** complete geometry, the original tap point, movement caps, authorization deadline and all pending, relaunch and off assertions remain required

#### Scenario: Spoken Goal currency differs from its visible symbol
- **WHEN** the original Goal journeys create, assign, correct and reopen their exact synthetic values
- **THEN** their full-currency spoken labels and original visible symbol amounts are checked independently
- **AND** all original correction, relaunch and unchanged-cash assertions remain required

#### Scenario: Repeat notification authorization without inventing first grant
- **WHEN** the initial localized readback positively identifies not-requested authorization
- **THEN** the explicit command must show the real Allow action within the original3 seconds and then read authorized
- **WHEN** it positively identifies already-authorized status
- **THEN** the explicit command shows no system alert during the same3 seconds and retains exact authorized readback
- **AND** every other initial status fails and no missing-alert fallback is accepted
- **AND** separate fresh English and Russian qualification runs require actual not-requested status, real Allow and the full pending/relaunch/off route

#### Scenario: A setup snapshot contains an empty keyboard root

- **WHEN** the same native setup snapshot contains one finite nonnegative zero-area Keyboard root inside the closed bounds of its action's window
- **THEN** that root has no occluding area and does not prevent readiness
- **AND** window and action frames remain finite, positive and wholly contained, with unique action and window ownership
- **AND** a positive-area keyboard retains the original containment and action-above-keyboard checks
- **AND** negative, nonfinite, outside-window or multiple keyboard roots remain non-ready
- **AND** enabled state, live hittability, the original ten-second deadline, reveal cap and single action remain required

#### Scenario: A popup owner binding does not match uniquely

- **WHEN** the original exact live identifier/frame filter rejects the observed closest popup collection
- **THEN** diagnostics retain the original snapshot chain and scalar values read by that filter with unchanged getter order and short circuit
- **AND** further AX and screen captures occur only after the original rejection decision
- **AND** diagnostics do not qualify an ambiguous owner, add a tap or extend the original closure deadline

#### Scenario: The exact app-switcher card is partially outside the screen

- **WHEN** the original privacy positive control must page the exact identified application card into view
- **THEN** each native pan starts in a complete 44-point region inside that card's visible intersection with the actual content and containing window
- **AND** the same sampled geometry projects the original card center to the actual content center, with a finite endpoint inside the content and window
- **AND** the original three-movement cap, 250 velocity,0.1-second press,0.5-second hold,2-second per-page wait and10-second existence waits remain unchanged
- **AND** the complete original card must remain hittable and wholly on screen before unchanged OCR, hidden-cover and exact unsaved-form resume assertions can qualify it

#### Scenario: Native editing menu pages its original commands

- **WHEN** the original investment-opening field exposes Select and a visible native Next Page control while Select All is on a later menu page
- **THEN** the fixture activates that actual complete visible page control and selects the observed Select All command before replacing the full original field value
- **AND** it preserves the original input, keyboard, save-failure recovery, actions and timeouts without selecting a partial value or bypassing the system menu

#### Scenario: CGRect accessors normalize a negative stored size
- **WHEN** a negative stored native size overlaps the positive window after Core Graphics standardization
- **THEN** the source geometry is rejected using its original stored width and height
- **AND** standardized positive extents cannot qualify an invalid original rectangle

#### Scenario: Retained Budget AX rows under opaque chrome
- **WHEN** native List accessibility retains combined rows whose actual text leaves are entirely covered by opaque chrome
- **THEN** pre-audit positioning uses the actual visible text leaves and original unobscured financial facts rather than requiring every retained parent rectangle to fit simultaneously
- **AND** the original full system contrast audit runs without issue filtering and the complete original raster traversal remains required

### Requirement: Native menu cancellation and reachability fixtures

Menu cancellation SHALL use one measured complete 44-point target outside the
actual entire popup presentation viewport and SHALL preserve the original
logical popup owner, item-disappearance, sheet-state and selected-root
assertions. Reachability SHALL use the actual unobscured native viewport with
original finite movement limits.

#### Scenario: Native popup overlaps the old fixed dismissal point
- **WHEN** the complete popup covers the former normalized outside point
- **THEN** one measured target inside the actual window below the top of its one native root navigation bar and outside the original popup dismisses it within the original timeout
- **AND** the target is a complete 44-point target when an outside band allows one; otherwise it is the largest outside band inset by one point from each edge
- **AND** the original item and popup disappear without opening a sheet or changing the selected root

#### Scenario: Native popup content exceeds its actual presentation

- **WHEN** the original native popup collection exposes a content frame larger than its observed presentation
- **THEN** its unique original item and closest collection owner are retained, while the same snapshot chain supplies a finite positive closest Other-ancestor viewport containing the complete item and contained by the collection
- **AND** one measured target inside the actual window below the top of its one native root navigation bar and outside that entire presentation viewport dismisses the original item and collection within the original timeout
- **AND** sheet counts, selected root and original root owner remain unchanged; no item subregion or system status-area tap substitutes for an app dismissal target

### Requirement: App-switcher opening uses the current foreground application

The shared privacy fixture SHALL resolve the existing normalized opening gesture from the actual foreground application window, require finite on-window points, and retain its sampled owner and geometry. SpringBoard SHALL remain the owner of the subsequent card query and bounded paging. The original complete-card, OCR, privacy and unsaved-form assertions SHALL remain unchanged.

#### Scenario: Modal and root privacy cards share one qualified opening boundary

- **WHEN** the original Root, Add and Settings privacy methods open their app-switcher cards
- **THEN** each opening uses that method's existing foreground app and actual window without an activation, timing change or extra movement
- **AND** all three complete original methods must pass on the required local runtime before this fixture change is accepted

### Requirement: Ordinary iPad selection has one complete exact inventory

The ordinary local iPad lane, CI planning and result verification SHALL use the same explicit case registry. It SHALL include both Add ink appearance cases and both EntryMethodInk appearance cases. The verifier SHALL reject missing, unknown, duplicate, failed, skipped and expected-failure executions. Expanding a selected test class SHALL NOT silently change this inventory.

#### Scenario: The native Add ink class gains method-ink cases

- **WHEN** ordinary iPad selection and result verification run against the current sources
- **THEN** both Add ink cases and both EntryMethodInk cases execute with every other registered iPad case
- **AND** the SDK result must match every distinct registered passed identity
- **AND** the full phone lane still includes every compiled test in every test bundle

### Requirement: Select an explicit local test artifact directory

The ordinary local iOS test entry point SHALL accept an explicit artifact
directory through VEYRANDI_TEST_OUTPUT_ROOT. An unset value SHALL use the
existing .local-output directory. Logs, native exit evidence, result bundles,
SDK exports and snapshot differences SHALL use the selected directory. Existing
result bundles SHALL remain intact. A path containing spaces SHALL retain its
exact argument boundaries.

#### Scenario: Ordinary full gate stores artifacts on the external volume
- **WHEN** the owner selects a writable external artifact directory and runs the ordinary all lane
- **THEN** logs, raw results, native exit evidence, SDK exports and comparison differences use that directory
- **AND** all targets and comparison-only behavior remain unchanged

#### Scenario: Default and repeated runs preserve prior results
- **WHEN** the directory is unset or a second run selects the same directory
- **THEN** the unset case uses .local-output
- **AND** each new result bundle has a distinct path without deleting an existing bundle

### Requirement: Local test artifact directory keeps native exit evidence

The selected directory SHALL NOT change the destination, selected test
inventory, job ceiling, snapshot comparison mode or assertions. The entry point
SHALL retain the actual native xcodebuild exit before it attempts SDK exports or
result verification. An unreadable or incomplete SDK bundle SHALL fail
acceptance without replacing or concealing the retained native exit. An
interrupted run without a recorded native exit SHALL remain interrupted.

#### Scenario: Native failure is followed by unreadable SDK output
- **WHEN** xcodebuild returns a failure and SDK export also fails
- **THEN** validation fails and the original native exit is retained independently
- **AND** the incomplete bundle and raw log remain available as failed evidence

### Requirement: Synthetic observation requests have complete exclusive publication

For ordinary observations, the synthetic Simulator observation client SHALL
publish only complete canonical requests under the reserved request filename. It
SHALL stage bytes in an exclusively created owned hidden file outside the
request/response namespace, close the file, publish the final entry without
replacing an existing entry and remove only its own staging file.

#### Scenario: An observation request is still staged

- **WHEN** a matching ping response confirms the installed observation service is active and the client holds its next complete request in a private staging entry
- **THEN** the installed app emits no response and continues waiting through the original bounded observation window
- **WHEN** the same complete request is published
- **THEN** the app answers with the exact original matching response within10 seconds

#### Scenario: Another final entry appears before publication

- **WHEN** a final request entry appears after staging but before publication
- **THEN** publication fails without replacing that entry and removes only its own staging file
- **AND** the complete existing rejection cases and original Budget glyph/contrast journey remain required

### Requirement: Installed-app consumer keeps its observation request checks

The installed-app consumer SHALL retain every directory, ownership, size,
canonical JSON, nonce, sequence and operation check and the existing10-second
response deadline.

#### Scenario: Consumer reads a published request

- **WHEN** the installed-app consumer reads a published observation request
- **THEN** it applies every directory, ownership, size, canonical JSON, nonce, sequence and operation check
- **AND** its response deadline stays 10 seconds

### Requirement: Visible native search geometry

The largest-text search audit SHALL require the complete native title inside the
window, below the top edge of its navigation bar, and clear of the search field.
In sidebar navigation the title SHALL also be clear of the sidebar control.

#### Scenario: Sidebar search after scrolling

- **WHEN** the same audit runs with native sidebar navigation
- **THEN** the complete visible title fits the window and does not overlap the identifiable sidebar control
- **AND** the same query, search field, keyboard, and unique Close checks remain required

### Requirement: Compact native search geometry and the audited window

The audit SHALL set each keyboard state itself: closed after Return, then open
after a tap on the field. In each state it SHALL examine the title after a short
drag and after a long drag. Both presentations SHALL retain the exact query, a complete visible search field, and exactly one
complete reachable native Close action. Its geometry and capture SHALL use the
app window being audited; an inactive display capture SHALL NOT serve as layout
evidence.

#### Scenario: Compact search after scrolling

- **WHEN** the audit enters a query with no result and drags the results on a compact phone, with the keyboard closed and then open
- **THEN** the audit fails if the title rests above the top edge of the native navigation bar
- **AND** the complete search field and one Close remain inside the window
- **AND** the exact query remains, and the open keyboard stays available until Close is tapped

### Requirement: Exact native build validation

Native CI and screenshot tests SHALL run only on the exact Xcode, SDK, and Simulator runtime build that CI registers for native validation. CI SHALL reject a mismatched toolchain before building. Duo-specific acceptance SHALL use a registered iPhone Duo runtime. Screenshot comparisons SHALL use a separate reviewed profile for each toolchain and runtime. Existing image references SHALL NOT be silently reused or overwritten for a different environment.

#### Scenario: Current toolchain identity

- **WHEN** CI starts a native build
- **THEN** it verifies the exact Xcode, SDK, and reference Simulator build registered for native validation
- **AND** a different toolchain fails before native execution

#### Scenario: New SDK image candidates

- **WHEN** screenshot candidates are recorded under a different toolchain or runtime
- **THEN** they are stored in a distinct rendering profile
- **AND** recording is followed by visual review and comparison-mode validation

### Requirement: Native validation artifact volume

The supported native test runner SHALL accept `VEYRANDI_TEST_OUTPUT_ROOT` as the
artifact root and SHALL use the repository's `.local-output` when it is not set.
Result bundles, summaries, test trees, snapshot differences, and the command log
SHALL stay under that root. Each run SHALL have a unique command log.

#### Scenario: Full gate on an external volume

- **WHEN** the runner starts with an output root whose path contains spaces
- **THEN** all test artifacts and the unique run log use that root
- **AND** no test artifact is written to the default root
- **AND** native selection and strict acceptance remain unchanged

#### Scenario: Independent concurrent logs

- **WHEN** two native test runs use the same artifact root
- **THEN** they use distinct log and result paths
- **AND** neither run overwrites the other's command output

### Requirement: Native artifact root keeps validation unchanged

The artifact root SHALL NOT change the selected tests, strict result acceptance,
screenshot comparison mode, or the separate DerivedData selection. An unwritable
root SHALL fail before native execution.

#### Scenario: Unusable artifact root

- **WHEN** the output root cannot hold a directory
- **THEN** the runner fails before calling xcodebuild

### Requirement: Visible native first-account input

The Duo acceptance drivers SHALL expose the selected currency row and
opening-balance field within the actual native viewport before tapping them. The
viewport SHALL exclude the navigation bar, software keyboard when present, and
fixed Continue or save control.

#### Scenario: Outer-display keyboard obscures the next field

- **WHEN** the software keyboard obscures the opening-balance field after the account name is entered
- **THEN** the driver scrolls the native form until the entire field is visible and hittable
- **AND** one tap and input complete the real first-account journey

#### Scenario: Largest text obscures the currency selection

- **WHEN** the fixed Continue action obscures the EUR row on the outer display at the largest Russian text size
- **THEN** the driver exposes the entire native currency row before one selection tap
- **AND** it waits for the actual Continue action to be ready before one tap
- **AND** the normal first-account and entry assertions remain required

### Requirement: Bounded native first-account input exposure

A control that is already fully visible and hittable SHALL not require
scrolling. An obscured control SHALL be exposed with bounded native drags before
one tap and exact text input where applicable. An impossible viewport SHALL fail
with observed geometry and a native capture. Account creation and retained-value
assertions SHALL remain unchanged.

#### Scenario: Field is already visible

- **WHEN** the opening-balance field is fully within the visible native form viewport and is hittable
- **THEN** the driver taps it without a preparatory drag
- **AND** it verifies the exact entered value and accepted account through the normal UI

### Requirement: Host card text recognition preserves rendered evidence

Host card checks SHALL recognize actual rendered images and full-resolution line crops using the fixture language and accurate recognition. They MUST preserve all expected, forbidden, geometry, and narrow-layout assertions. Recognition errors MUST fail without retry, fallback, substituted text, or skipped assertions. This contract does not mandate the withdrawn modern API migration.

#### Scenario: Read a complete rendered card

- **WHEN** an English or Russian host card fixture is rendered
- **THEN** text recognition checks the actual image and its expanded line crops
- **AND** the original exact-value, hidden-disclosure, and strict image-edge assertions run

#### Scenario: Recognition cannot run

- **WHEN** recognition throws
- **THEN** the test fails with that error instead of substituting expected text or reporting success

#### Scenario: Narrow card retains its sentence

- **WHEN** the long category fixture renders at the original narrow and wide widths
- **THEN** the original whole-sentence, exact amount, and relative-height assertions remain enforced

### Requirement: Native Budget contrast viewport

The Budget contrast fixture SHALL select the complete original period heading nearest the viewport center before bounded positioning. It SHALL preserve exact amount, complete caption and date glyph measurements, their existing contrast floors, and the complete system contrast audit. Every finding SHALL remain a failed check unless its complete conditional-adjudication requirement below is proved.

#### Scenario: A readable period heading is already visible

- **WHEN** a complete Budget period heading is already inside the fixture's clear central viewport
- **THEN** the fixture measures that original heading without scrolling another heading into its place
- **AND** the full system contrast audit retains every finding and enforces the conditional-adjudication requirement below

#### Scenario: Bounded positioning cannot complete

- **WHEN** native scrolling cannot place the selected complete heading inside the clear viewport
- **THEN** the fixture fails its unchanged containment assertion
- **AND** it does not lower the contrast floor or hide an accessibility leaf

#### Scenario: A later detail row crosses the audit window edge

- **WHEN** the selected original heading is clear but another detail text frame straddles the window or native chrome edge
- **THEN** the fixture derives a native scroll displacement from the actual text and chrome frames
- **AND** within the same maximum of ten positioning movements it retains the amount, caption and selected heading in clear content and obtains complete window-intersecting text frames
- **AND** it runs the complete contrast audit once, without hiding any accessibility leaf; only the conditional-adjudication requirement below permits provisional handling
- **AND** a failed geometry condition remains a failed test and is not credited as an audit result

#### Scenario: Native touch travel produces no content movement

- **WHEN** a positioning gesture leaves the selected heading and required-fact frames unchanged in the same window and content bounds, with the next intent in the same direction
- **THEN** the fixture adds the prior unrecognized physical travel to its next request within the existing bound
- **AND** it resets the carry after actual movement, direction change or coordinate-space change
- **AND** it selects the widest feasible interval in the existing negative-first policy and checks actual complete geometry after each movement
- **AND** the ten-movement bound, original pixel floors and complete issue retention remain unchanged
