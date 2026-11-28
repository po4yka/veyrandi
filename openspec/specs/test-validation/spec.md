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

E2e validation MUST launch the installed app, move it to the background, restore
it, terminate it, and launch it again. It MUST verify the home screen after each
foreground transition. It MUST use bounded state waits and synthetic app data.

#### Scenario: Resume and relaunch the shell

- **WHEN** the user backgrounds, restores, and relaunches the current empty app
- **THEN** the product title and initial empty state remain visible
- **AND** the test does not claim to cover financial persistence or external services

### Requirement: Reviewed image comparisons

Screenshot validation MUST compare the home screen with tracked, reviewed image
baselines for phone light, phone dark, maximum accessibility text, tablet portrait,
and tablet landscape. Missing baselines and image differences MUST fail normal tests.

#### Scenario: Appearance changes

- **WHEN** the rendered screen differs from its approved baseline
- **THEN** the screenshot test fails and saves visual evidence

#### Scenario: Baseline is absent

- **WHEN** the expected baseline does not exist in a normal test run
- **THEN** the test fails without writing a new baseline

### Requirement: Controlled snapshot environment

Visual validation MUST select an explicit profile for Xcode build, SDK, runtime
build, device type, and host architecture. It MUST fix language, theme, text size,
and view dimensions. Unsupported environments MUST fail before comparison.
The current approved compiler tuple SHALL be Xcode 27.2 / 27B52 and iOS Simulator
SDK 27.2. Historical profiles SHALL retain their complete original toolchain,
runtime, device identities and reference images. The `xcode27.1-ios27.0` profile
SHALL bind the current compiler tuple with the iOS 27.0 / 24A434 reference runtime.
Registering a compiler tuple SHALL NOT itself record or accept references;
explicit recording requires visual review and comparison-mode validation. Normal
comparison differences MUST remain failures.

#### Scenario: Different rendering environment

- **WHEN** a screenshot run uses an unsupported runtime, toolchain, or device
- **THEN** the command fails with the environment mismatch instead of choosing a fallback

#### Scenario: Approved compiler upgrade with an exact reference environment

- **WHEN** the current profile uses Xcode 27.2 / 27B52 and SDK 27.2
- **THEN** the reference runtime stays iOS 27.0 / 24A434 on iPhone 17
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
UI and end-to-end tests SHALL find shell elements by accessibility identifier and SHALL wait for each element with a bounded timeout. A test SHALL NOT assert existence immediately after launch.

#### Scenario: Launch assertion
- **WHEN** the launch test checks the home title
- **THEN** it waits up to the bounded timeout for the element with the home title identifier

#### Scenario: Changed copy
- **WHEN** the visible home copy changes and the identifiers do not
- **THEN** the lifecycle and launch tests still find the elements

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

CI SHALL run source checks and semantic analysis once and reuse its signed native build only through a private current-run cache bound to source, absolute build checkout, owner, host and SDK. Wrong or unsafe cache inputs SHALL fail. Cleanup SHALL affect only validated current-run resources.

#### Scenario: Changed source or host

- **WHEN** a consumer sees different source, product hashes, host or SDK
- **THEN** it fails before tests rather than rebuilding or using a substitute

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

### Requirement: Measured CI phase bounds

CI SHALL keep admitted execution bounded at 60 minutes for source checks, 15 for Release exclusions, 120 for semantic analysis, 30 for signed preparation, 50 for each native child, 10 for final verification and 20 for explicit candidate recording. Machine-gate admission SHALL retain its default 60-minute bound. Each outer step SHALL allow admission, its unchanged execution cap and five minutes of bounded ownership cleanup. Each job SHALL allow the existing 120-minute host-lock wait plus every declared step bound. A timeout SHALL fail without omitting tests or granting acceptance. Existing native coordinators SHALL own their timeout in process, without a second subprocess coordinator that can kill them before their separately owned children are reaped.

#### Scenario: Full semantic work exceeds the old bound

- **WHEN** the retained complete semantic run spans91minutes49.852seconds of admitted elapsed metadata
- **THEN** CI provides the separately bounded 120-minute admitted semantic phase
- **AND** the outer step also permits the default machine-gate wait and bounded cleanup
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

#### Scenario: Admission and execution budgets remain independent

- **WHEN** a heavy phase waits for a machine slot
- **THEN** that wait does not consume its admitted execution allowance
- **AND** job limits cover the host-lock wait and the sum of all outer step limits
- **AND** timeout, cancellation and nonzero child status remain failures with owned cleanup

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
- **THEN** its identity names 27B52 / 27.2 and retains runtime build 24A434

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

A source check MAY skip work only when its inputs are provably unchanged since a passing run. The icon validator SHALL skip only the pixel comparisons, and only when a stamp from a passing run matches a digest of the validator script and both icon manifests. It SHALL still read every icon file, check its pinned SHA-256, and decode its PNG structure. The artwork LFS check SHALL use Git's comparison of working files with the index instead of a full rehash, and it SHALL reject artwork entries that Git does not compare because they are marked assume-unchanged or skip-worktree. A reused result SHALL be reported as reused.

#### Scenario: Unchanged icon manifests

- **WHEN** the validator script and both icon manifests equal those of the last passing run
- **THEN** the icon validator skips the pixel comparisons, still checks every hash and PNG structure, and says that the pixels match the last pass

#### Scenario: A refreshed hash after a passing run

- **WHEN** a layer image changes and its manifest hash is updated after a passing run
- **THEN** the stamp does not match and the icon validator compares the pixels again and rejects the drift

#### Scenario: An edited artwork file

- **WHEN** the bytes of a hydrated artwork file differ from its staged LFS object
- **THEN** the artwork LFS check fails and names the file

#### Scenario: A hidden artwork entry

- **WHEN** an artwork entry is marked assume-unchanged or skip-worktree
- **THEN** the artwork LFS check fails and names the entry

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

The five remaining sheet/Menu fixtures SHALL use real first-account setup in fresh stores before accepted-shell commands. They SHALL retain their original Menu, Settings, privacy and semantic-audit checks and require the current localized Manual chooser rather than unavailable-feature copy.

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
- **THEN** the actual Manual button has the localized title Вручную
- **AND** Settings privacy checks and the selected-space Menu assertions remain intact

### Requirement: Lifecycle fixtures exercise accepted native content

Lifecycle fixtures SHALL create the first account through real native setup in an isolated namespace. They SHALL retain original scene-state and app-switcher privacy assertions and SHALL inspect current account and analysis content.

#### Scenario: Account and analysis context survive lifecycle transitions

- **WHEN** the accepted app backgrounds, resumes and then relaunches with the same test namespace
- **THEN** analysis context and hidden state survive resume
- **AND** process relaunch returns to Overview with amounts shown and the saved account present

#### Scenario: Accepted content receives the app-switcher privacy cover

- **WHEN** an accepted root or Settings sheet enters the app switcher with amounts hidden
- **THEN** the original positive control, real system-card capture and image assertions execute unchanged
