# Test validation delta

## MODIFIED Requirements

### Requirement: Real shell lifecycle coverage

E2e validation MUST launch the installed app, move it to the background, restore it, terminate it, and launch it again. It MUST verify the app shell after each foreground transition: the five destinations, and either the root toolbar or the open page. It MUST verify that a resume keeps the open page and the Hide amounts state, and that a relaunch starts on Overview with amounts shown. It MUST wait for the privacy cover to leave after a resume. It MUST use bounded state waits and synthetic app data.

#### Scenario: Resume and relaunch the shell

- **WHEN** the user backgrounds, restores, and relaunches the current app
- **THEN** the five destinations remain visible after each foreground transition
- **AND** the root toolbar or the open page is visible after each foreground transition
- **AND** a resume keeps the open page and the hidden state, and a relaunch shows Overview with amounts shown
- **AND** the test does not claim to cover financial persistence or external services

### Requirement: Reviewed image comparisons

Screenshot validation MUST compare the app shell with tracked, reviewed image baselines. The baselines cover phone light, phone dark, maximum accessibility text, phone Russian, tablet portrait, tablet landscape, the privacy cover, and the privacy cover over a sheet. Missing baselines and image differences MUST fail normal tests. The evidence MUST state which system chrome each image shows, because a hosted render can omit the tab bar or glass.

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

### Requirement: Readable empty state at maximum text size

The empty-state title of the Overview root MUST remain fully readable at the largest accessibility text size in the fixed phone layout. Its text SHALL wrap instead of truncating.

Installed longest-root tests SHALL also prove that the complete title and description are fully visible or reachable through existing native scrolling at the largest text size in both orientations and actual appearances. The rendered-text check SHALL recognize the entire canonical phrase only within the unobscured visible ROI. A complete AX frame can include blank leading outside that viewport; AX containment alone SHALL NOT replace visible-pixel completeness. Derive that viewport from the window and visible chrome frames, intersecting a native scroll frame only when that scroll exists; whole-window containment alone SHALL NOT credit text hidden behind a tab bar, navigation bar or search surface. Scrolling SHALL be bounded, re-query native geometry, preserve root selection and retain the actual target image. The full element capture and its geometry SHALL remain retained, and its original PNG orientation SHALL remain unchanged. Intersect the existing title ROI with the native viewport projected onto the actual capture pixel grid; reject an empty visible ROI. Existing complete-phrase OCR and actual-canvas checks SHALL remain strict; OCR portability issues require a separate decision and SHALL NOT be hidden by this layout correction.

#### Scenario: Largest text size

- **WHEN** the app shell renders with the maximum accessibility text category
- **THEN** the full title "Overview is not available yet" is readable without an ellipsis

#### Scenario: Description below the landscape viewport

- **WHEN** the largest English Transactions description extends below the phone landscape content viewport
- **THEN** the regression scrolls that native root until the complete description is unobscured
- **AND** it fails if the description remains clipped or only whole-window bounds pass
- **AND** it checks the complete rendered title and description separately after reaching each target

#### Scenario: Native empty content fits without a scroll surface

- **WHEN** the native empty-root title and description fit and no ScrollView is exposed in the accessibility hierarchy
- **THEN** the fixture uses the actual window and visible chrome to derive the unobscured viewport without requiring a ScrollView or issuing drag gestures
- **AND** it retains the same exact canonical AX labels, actual appearance checks, full original captures and complete-phrase OCR in the visible ROI
- **AND** absent scrolling does not permit clipped glyphs, an empty ROI or a missing phrase to pass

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

## ADDED Requirements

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
four supported iPad poses, bringing the selected lane to ten cases. Shared
adaptive UI scenarios SHALL also run in the normal UI and full gates, without
skipped tests. Screenshots SHALL show the native chrome in normal and larger
text and the dark appearance.

#### Scenario: Complete iPad lane selection

- **WHEN** the ipad lane is selected
- **THEN** it runs ten cases, including the native Portrait-cleanup regression after all four supported iPad poses
- **AND** the shared adaptive UI scenarios also run in the normal UI and full gates without skipped tests

### Requirement: Installed iPad lane in normal Apple CI

Normal Apple CI SHALL run the ipad lane on a separate, job-owned 11-inch iPad in
Dark appearance with the fixed iOS 27 rendering runtime after the full phone
gate. CI SHALL retain both result bundles and clean up only the exact device
identifiers created by that job. Snapshot recording SHALL not run the iPad
acceptance lane.

#### Scenario: CI protects regular-width toolbar behavior

- **WHEN** normal Apple CI validates the app shell
- **THEN** it runs the full phone gate and the installed ipad lane on an 11-inch iPad
- **AND** a missing root action or duplicate Search trigger fails validation
- **AND** an interrupted creation or test still cleans up each exact job-owned device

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

### Requirement: CI analysis capacity

CI SHALL retain full compiler evidence and semantic analysis, with at most four analysis groups. The semantic-analysis step SHALL allow 50 minutes. The job SHALL preserve the 120-minute host-lock wait and allow 120 minutes for the validation run, with a 240-minute total limit. No test or analysis input SHALL be removed to meet these limits.

#### Scenario: Full source analysis

- **WHEN** the current 713-file inventory needs more than 40 minutes
- **THEN** the CI analysis step retains all source checks within its 50-minute budget
- **AND** the complete job retains its Simulator and integrity checks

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

Integration regression tests SHALL exercise completion with no error and no HTTP response before the existing body collector's continuation starts. The test SHALL assert the existing typed `FXError.invalidResponse` result through its native delegate completion and start interfaces. It SHALL not rely on late cancellation callbacks to cover that failure boundary. This is coverage of pre-existing correct behavior, with no production change or fabricated behavior red.

#### Scenario: Response-free completion before registration

- **WHEN** native completion reports no error before registration and no HTTP response was received
- **THEN** starting the continuation delivers `FXError.invalidResponse`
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

The dedicated ipad lane SHALL also verify exactly ten distinct known passed UI
cases in the SDK test tree, including orientation restoration. Unique summary
and iPad test-tree sidecars SHALL be retained with CI diagnostics on success or
failure. Recording remains a separate command with its existing expected-failure
verifier.

#### Scenario: Incomplete or skipped iPad acceptance

- **WHEN** Xcode exits successfully but the iPad report has nine cases, a skip, an expected failure, or a different case inventory
- **THEN** the dedicated lane fails
- **AND** a complete SDK report with the ten known distinct passed cases passes the verifier without being treated as mock live proof

#### Scenario: Exact orientation method selection

- **WHEN** the dedicated ipad lane selects the orientation regression
- **THEN** it uses the exact selector `VeyrandiUITests/ShellOrientationTests/testRotationFixturesReturnToPortraitAfterEverySupportedPose`
- **AND** the result tree still proves that method executed and passed, while all and ui keep the complete UI bundle

### Requirement: Owned-phone appearance preflight and complete run capacity

After booting its exact job-owned phone, Apple CI SHALL perform one live CLI
Dark then Light transition before testing. It SHALL retain both appearance
getters and actual screenshots, using the built-in Settings app only as a
diagnostic foreground surface and terminating it before tests. This
initialization remains an experiment until exact-head native tests pass.

#### Scenario: Getter Dark with actual Light canvas

- **WHEN** a hosted run requests Dark and reads a Dark provider but the actual opaque canvas remains Light
- **THEN** the strict UI test still fails
- **AND** the next run's one-time owned-device CLI preflight retains actual mode images without claiming the getter proves delivery

### Requirement: Owned-phone preflight limits and full phone capacity

The preflight SHALL not override the application style, retry a failed test,
restart a shared service, erase data, or weaken the actual-canvas oracle. The
full phone step SHALL allow fifty minutes while retaining every test and
diagnostics collection. The job, host-lock and intended validation-run budgets
SHALL remain unchanged.

#### Scenario: Full phone flow exceeds the earlier deadline

- **WHEN** the previous thirty-five-minute run is cancelled while Settings privacy is still executing
- **THEN** the complete phone gate retains its forty-nine UI cases, seven E2E cases and thirty-four snapshot cases within a fifty-minute step budget
- **AND** the larger capacity is separate from the five observed mode failures and does not make them pass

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

### Requirement: Source-validation capacity for the complete checkout

Normal Apple CI SHALL allow fifteen minutes for its unchanged source,
specification and package check. The check SHALL retain every Python and Swift
case, all source checks, four compiler/execution workers, atomic coverage
instrumentation, combined production measurement and its unchanged floor. Budget
correction SHALL NOT skip tests or shorten native diagnostics.

#### Scenario: Budget configuration regression

- **WHEN** the workflow still gives the source check only ten minutes
- **THEN** the configuration regression fails without a compiler, Simulator or mocked live result
- **AND** the corrected workflow continues to invoke the same complete check command

### Requirement: Source-validation capacity covers the merge checkout

The capacity SHALL cover the actual PR merge checkout, including current main
changes; a previous branch-only count SHALL NOT stand in for that checkout's
completed result. The 240-minute job, 120-minute host wait and intended run
envelope, fifty-minute phone and twenty-five-minute iPad limits SHALL remain
unchanged.

#### Scenario: Python completes near the old source deadline

- **WHEN** the PR merge checkout completes 1,591 Python checks in 583.996 seconds and starts Swift compilation before the old ten-minute timeout
- **THEN** the source step has fifteen minutes to complete the same package tests and coverage verification
- **AND** the interrupted Swift build is not credited as a package or coverage pass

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

### Requirement: Bounded nonempty Python source-check runner

The complete source-check Python runner SHALL execute every discovered test ID
with at most four concurrent worker processes regardless of host CPU count. It
SHALL reject zero discovered tests and continue to reject test failures, import
errors, count mismatches and missing worker results. It SHALL retain parallel
batching and SHALL NOT narrow test selection or change application behavior.

#### Scenario: High-core host

- **WHEN** the public runner starts on a host reporting more than four CPUs
- **THEN** a bounded concurrency regression observes no more than four simultaneous test workers
- **AND** all discovered test IDs still execute

#### Scenario: Empty discovery

- **WHEN** the selected source-test directory discovers zero tests
- **THEN** the runner exits nonzero with an explicit diagnostic
- **AND** it does not report a successful complete Source check

### Requirement: Python source-check runner keeps the caller directory

The runner SHALL retain the caller working directory in parent discovery and
worker import paths, as the original module-entry unittest discovery command
did.

#### Scenario: Tests import a package in the caller directory

- **WHEN** the public runner is launched by absolute script path from a caller directory whose separate test directory imports a sibling package
- **THEN** parent discovery and child execution both resolve that caller package
- **AND** every case executes without suppressing or excluding import errors
