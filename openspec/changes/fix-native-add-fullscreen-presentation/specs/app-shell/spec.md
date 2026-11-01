## MODIFIED Requirements

### Requirement: Add sheet host
Toolbar Add SHALL open one full-screen native flow on every root on iPhone and iPad. The flow SHALL retain its working chooser, manual entry, defaults, drafts, exact raw input and save commands. Closing the chooser SHALL preserve the selected destination and all stacks and return accessibility focus to its originating Add control. Opening the flow SHALL NOT itself create a record.

#### Scenario: Open Add
- **WHEN** the user activates Add on any root on iPhone or iPad
- **THEN** the Add flow fills the app window with native navigation and its existing chooser commands
- **AND** the underlying root remains the same but is visually covered
- **AND** no record is created until the existing Save command succeeds

#### Scenario: Close Add
- **WHEN** a page is open in Analytics, the user selects Planning, opens Add, and closes its chooser
- **THEN** Planning is still selected
- **AND** the Analytics page is still open after the user selects Analytics

#### Scenario: Focus after Close
- **WHEN** the user closes the full-screen Add chooser
- **THEN** accessibility focus returns to its originating Add control after native dismissal

#### Scenario: Unsaved entry
- **WHEN** the user edits raw entry text and requests Cancel or another existing close command
- **THEN** the existing Keep editing, draft and Discard choices preserve their current behavior
- **AND** no raw input is silently discarded or saved by a presentation change

#### Scenario: Original accessibility audit
- **WHEN** the English normal, English largest or Russian largest native sheet/menu audit opens Add
- **THEN** the full-window Add navigation geometry passes and every original accessibility audit remains enforced
- **AND** the later Settings, More and space-menu checks remain in the same method

## ADDED Requirements

### Requirement: Exclusive shell modal ownership
Add and Settings SHALL retain one current modal route. Dismissal of one presentation SHALL NOT clear a different current route. Settings SHALL use the native full-screen host approved on 29 October 2026 and retain operable controls, privacy state and focus return. Record editing SHALL retain its existing sheet and draft safeguards.

#### Scenario: Settings after Add
- **WHEN** the user closes Add and then opens Settings
- **THEN** only Settings is presented in its native full-screen cover
- **AND** closing it preserves the root and returns focus to its originating avatar

#### Scenario: Record correction
- **WHEN** an accepted record opens its existing Edit route
- **THEN** its existing editor sheet, exact values and save or discard rules remain available

#### Scenario: Hidden or inactive app
- **WHEN** amounts are hidden and the app resigns active while Add is open
- **THEN** Add reads the same privacy state and the existing privacy cover protects its scene
- **AND** returning to the app does not save or discard the unfinished entry

### Requirement: Native card OCR uses one uniform bounded measurement input
Every captured card SHALL use one uniform nearest-neighbor 2x RGBA8/sRGB copy as the sole normal Vision OCR input. Recognition SHALL remain accurate en-US with language correction off and no expected words, custom words, regions, cropping, phrase filtering, fallback, retry or warmup. The first result from that chosen measurement SHALL supply all positive-content and name-only text assertions. A copy or recognition failure SHALL fail the method.

The original captured raster SHALL remain the sole input to every opacity, uniformity, corner, decoration-template and other pixel assertion. Normalized OCR bounds SHALL map to the original dimensions without replacing its pixels. Original pixel thresholds, complete-word positive controls, private-text oracles, gestures, draft facts, negative controls and the 600-second case bound SHALL remain unchanged.

#### Scenario: Measure all card text through the same representation
- **WHEN** any real card is inspected, independent of its content or expected state
- **THEN** exactly one bounded whole-image nearest-neighbor 2x copy supplies the one normal OCR request
- **AND** original input is at most 2,097,152 pixels and output is at most 8,388,608 pixels, with overflow checks before allocation
- **AND** no diagnostic observation can replace that first result or convert its failure to success
- **AND** all pixel checks still inspect the original raster and exact unscaled decoration template

### Requirement: Native card OCR diagnostics cannot replace the chosen measurement
A runner-only diagnostic SHALL be off by default and run at most once per runner. It SHALL retain the normal first normalized OCR result as the sole result for all existing positive-content and cover text assertions. Additional diagnostic observations SHALL NOT replace that result or turn its failure into a pass.

#### Scenario: Compare original card representations
- **WHEN** the original privacy method runs with the explicit runner diagnostic environment flag
- **THEN** one diagnostic sequence records the normal first nearest-neighbor 2x result, the original after that measurement, an immutable same-size RGBA8/sRGB copy, a PNG round-trip of that copy and the original again, with at most five accurate en-US OCR requests including the one normal request
- **AND** every request keeps language correction off, adds no custom words or expected text, and uses the whole image without cropping or phrase filtering
- **AND** all raw phrase arrays, request revisions and each image's dimensions, bit depth, color space, alpha, stride and object/provider identities are retained; a diagnostic error is visible and stops additional probes
- **AND** the original image is limited to 2,097,152 pixels, the 2x copy to 8,388,608 pixels and encoded PNG data to 8 MiB, with overflow checks before allocation
- **AND** the complete whitespace-delimited Manual positive control, name-only opaque uniform cover, original pixels, exact decoration template, gestures, draft facts and 600-second case deadline remain unchanged
- **AND** diagnostic observations and a separate SDK-finalization allowance do not establish native acceptance or a production cause

### Requirement: Reviewed system decoration has exact canvas-specific profiles
For the existing reviewed M5 portrait geometry, the original hidden-card canvas SHALL select a separate exact light or dark system-decoration fixture. The existing original-image sample at row4 and the horizontal center SHALL be opaque white or opaque black. Any other canvas SHALL fail. The selector SHALL reject dimensions other than614x820 before reading the sample. Other geometries SHALL retain their existing checks and SHALL NOT inherit this profile.

The original light fixture and the earlier approved dark fixture SHALL remain unchanged. One additional observed dark-capture fixture SHALL be stored separately and SHALL contain exactly its native60x25 region at x278..<338 and y791..<816, with unchanged RGBA8 pixels and sRGB metadata. For the opaque-black canvas, the selector SHALL use the additional fixture only when all1500 original-region RGBA pixels match it exactly; otherwise the existing exact earlier-dark pixel comparison SHALL remain in force. Any region that matches neither dark reference SHALL fail. No per-channel tolerance, variant interpolation, shifted match or future-variant admission SHALL be introduced. The earlier approved dark fixture SHALL contain exactly the original60x25 region at x278..<338 and y791..<816 from the reviewed native dark cards, with unchanged RGBA8 pixels and sRGB metadata. All1500 region pixels, including their background, SHALL match the selected fixture exactly. No region exemption, tolerance, rescaling, search, admission of an unreviewed profile or change to original opacity, uniformity, name bounds, corner masks or normal OCR SHALL be introduced. Selection between the two separately reviewed exact dark references SHALL be permitted; this SHALL NOT permit any other profile.

#### Scenario: Match a reviewed light or dark hidden card
- **WHEN** a hidden card has the existing reviewed M5 geometry and its original canvas sample is opaque white or opaque black
- **THEN** white selects the unchanged light fixture and black retains the separately reviewed earlier dark fixture, except for an exact all1500-pixel match to the separately reviewed additional dark capture
- **AND** the original complete region and every other inspected original pixel retain their exact checks

#### Scenario: Reject a changed or unsupported decoration profile
- **WHEN** the region is changed, shifted or missing, a nearby or interior mark or transparency is introduced, or the selector receives an unsupported canvas or dimensions
- **THEN** the pixel assertion or selector fails without admitting an unreviewed profile
- **AND** all eight original checker controls remain enforced with their original inputs and assertions, with the two existing light/dark selection and rejection controls unchanged, plus two additional-capture controls for exact matching and rejection of a single RGB-channel change by1 on one opaque pixel, another single changed pixel, shift, missing decoration, nearby or interior marks and transparency

#### Scenario: Qualify the complete native privacy journeys
- **WHEN** the approved dark profile is implemented
- **THEN** all three complete original Root, Settings and Add methods and all twelve checker methods run with the original600-second per-case bounds and no reserved time
- **AND** original cards, both inactive/resume cycles, draft facts, native and strict results, warnings, emitter coverage and owned cleanup are inspected before acceptance

### Requirement: Shared native setup validation waits for its numeric keyboard

All native first-account test fixtures that type into native.setup.opening SHALL guard a visible native keyboard with one XCTestCase waitForNativeKeyboard(in:) helper before their original numeric input. The existing initial account-name caller SHALL use the same readiness policy.

#### Scenario: Enter the first opening balance

- **WHEN** a first-account input fixture performs its original single tap on native.setup.opening
- **THEN** it waits for the actual native keyboard with the existing shellTimeout through the shared Bool guard before its original single numeric typeText
- **AND** a failed keyboard precondition records failure and stops that setup input operation
- **AND** every original financial value, assertion, native readiness, command count, success condition and time bound remains unchanged; shared launchAcceptedShell retains its single Save and ten-second native.accounts wait
- **AND** production logic, timeouts and every original privacy/checker assertion remain unchanged; no extra tap, Done, dismissal or retry substitutes for the keyboard precondition

#### Scenario: Save immediately after numeric input

- **WHEN** any of the60 saved first-account input routes has typed its original opening balance and waits for its original Save
- **THEN** it requires a visible native keyboard through the existing waitForNativeAction with requiresVisibleKeyboard true and the unchanged shellTimeout
- **AND** absent, empty, nonfinite or offscreen keyboard frames fail readiness; the actual keyboard frame must fit fully in the application window through the existing ShellFrameContainment comparison
- **AND** all original action existence, enabled, finite in-window frame, position above the keyboard and hittable checks remain enforced
- **AND** callers outside the typed first-account Save context that can act without a keyboard keep the explicit default false; no fixed sleep, key-layout special case, extra tap, Done, retry, timeout or financial assertion change is introduced

#### Scenario: Compile the shared readiness policy in both native runners

- **WHEN** UI and E2E tests compile the shared native action readiness helper
- **THEN** both test targets include the same existing Tests/VeyrandiShellTests/ShellFrameContainment.swift source through project.yml
- **AND** the generated project retains all existing test helpers, resources and targets without a duplicate geometry implementation or new dependency


#### Scenario: Shared first-account name waits for native input readiness

- **WHEN** launchAcceptedShell enters the unchanged synthetic first-account name
- **THEN** after the original single account-field tap it requires the existing bounded native keyboard readiness before the original typeText command
- **AND** it verifies the complete unchanged raw name before entering the original opening balance
- **AND** the original opening-field readiness, values, Save, accepted-state assertions and total case bound remain unchanged
- **AND** absent readiness fails without a second tap, sleep, retry, timeout increase, programmatic input or claimed Add/Settings acceptance

#### Scenario: Reject an existing keyboard without visible geometry

- **WHEN** the shared keyboard helper runs after the original first-account name or opening-field tap
- **THEN** its single original shellTimeout predicate wait requires keyboard existence and ShellFrameContainment.contains for the actual keyboard frame inside the current application window
- **AND** an absent, zero-area, nonfinite or offscreen keyboard fails readiness; the existing shared frame comparison remains unchanged
- **AND** failure reports the actual keyboard frame or absence and current window frame before stopping that input operation
- **AND** every caller, original focus tap, typeText command, raw-value assertion, visible-keyboard Save requirement and case deadline remains unchanged, without a second tap, retry, extra wait, host setting or production change
- **AND** a failed software-keyboard precondition supplies no Settings or privacy acceptance and does not establish why the keyboard is hidden

#### Scenario: A completed sheet request is delivered once to its exact origin

- **WHEN** the existing native dismissal callback publishes a valid request and its presenting control is mounted or reappears
- **THEN** the original modifier observes the initial request and changes native accessibility focus only after an exact model claim succeeds
- **AND** each presentation has a distinct transient delivery identity; claim matches that exact published request, destination, route and origin while the sheet is nil and its page is still selected
- **AND** a successful claim clears the published request once; a nil acknowledgement, wrong control or stale identity does not clear actual focus or consume a newer request
- **AND** real model selection or origin-path navigation invalidates the published request; unchanged or unrelated paths do not, and a new real presentation clears any earlier delivery
- **AND** real presentation, modifier disappearance or owner navigation clears only an already focused local binding; unrelated controls do not write redundant false values
- **AND** no sleep, yield, delay, retry, UIKit focus bridge, onAppear replay, substitute target, greater timeout or weaker native focus assertion is permitted
- **AND** the original full Add and Settings command journeys, target identities,10-second focus waits, case bounds, exact financial/privacy/setup assertions and source/product/lifecycle guards remain required
