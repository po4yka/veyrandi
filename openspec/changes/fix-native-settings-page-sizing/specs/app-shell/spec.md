## ADDED Requirements

### Requirement: Adaptive Settings viewport
Settings SHALL use one native full-screen cover on iPhone and iPad with its own navigation stack and usable scrollable content at supported text sizes. Its presentation SHALL preserve Close, the current root and stack, privacy state and existing commands without hiding accessibility content or replacing the native host.

#### Scenario: Largest localized Settings
- **WHEN** Settings opens at the largest supported text size in English or Russian on iPad
- **THEN** its native full-screen cover exposes usable form content and scrolling with an operable Close action
- **AND** the complete original Add, Settings, More and Space audit method passes with every original audit type and no handled findings
- **AND** original full-screen images, accessibility trees and every reported issue remain available for review

#### Scenario: Ordinary and compact presentation
- **WHEN** Settings opens at ordinary text size or in a supported iPhone layout
- **THEN** its native full-screen cover adapts to the available window without changing its working commands or route ownership
- **AND** Close returns to the same root and stack and preserves the existing accessibility focus contract

#### Scenario: Privacy and nested navigation
- **WHEN** the user changes Hide amounts, opens a working Settings destination or backgrounds the app
- **THEN** the existing privacy projection, scene cover, nested Back navigation and return state remain intact
- **AND** the presentation change does not save, discard or expose private financial input

### Requirement: Bounded native Settings container comparison
The native grouped-container candidate SHALL change only the outer Settings Form to a native inset-grouped List. It SHALL preserve every existing Section, control, label, font, scope, action, binding, identifier, nested Form, sheet host, navigation and privacy authority. It SHALL NOT add custom accessibility labels, hide or remove rows, cap fonts, handle audit findings or waive an original check to reduce the finding count.

#### Scenario: Compare the native content container
- **WHEN** the outer grouped-container candidate is evaluated
- **THEN** the complete original English largest and Russian control methods retain all four audit types and every finding remains unhandled
- **AND** ordinary text, supported phone/iPad visuals, all scope groups and commands, Close/focus return, nested Back and hidden-mode privacy remain usable
- **AND** passing only the initial viewport does not establish acceptance if content displacement merely hides the unresolved offender
- **AND** original and shifted foreground audits must both run with their original controls and all issues unhandled before qualification
- **AND** a diagnostic-only result, empty Inspector output or changed opaque finding count supplies no acceptance credit
- **AND** a failed candidate is withdrawn by removing only its two container/style changes, preserving original evidence

### Requirement: Controlled Settings audit inspection
The test fixture SHALL keep its original Settings audit failure and default execution while permitting an explicit, bounded Inspector or foreground-scroll diagnostic. The diagnostic SHALL NOT grant accessibility acceptance or change production presentation.

#### Scenario: Default audit execution
- **WHEN** both explicit diagnostic environment values are absent or are not `1`
- **THEN** the original Add audit, Close, Settings, More and Space route and its error propagation remain unchanged
- **AND** all four original audit types and unhandled issue callbacks remain enabled

#### Scenario: Inspect an original Settings finding
- **WHEN** the Inspector pause value is `1`, the foreground-scroll value is not `1`, and the original Settings audit reports an unhandled issue
- **THEN** the fixture captures the original full screen, accessibility tree and public issue fields before an asynchronous pause of at most 300 seconds
- **AND** a readiness marker identifies the exact application PID from its public snapshot, the original issue and the route and source checkpoint
- **AND** a missing application PID prevents readiness and the pause without removing the original failure
- **AND** the external diagnostic retains its original 600-second total bound

#### Scenario: Preserve failure and continuation state
- **WHEN** either diagnostic completes or is cancelled
- **THEN** the fixture restores its previous XCTest continuation setting and retains every original recorded failure
- **AND** it rethrows the same original audit error when one exists, including when the pause is cancelled
- **AND** a successful audit or an operational error with no reported issue does not pause

#### Scenario: Compare the foreground after one native scroll
- **WHEN** VEYRANDI_SETTINGS_FOREGROUND_SCROLL is `1` and the original Settings audit completes, including with zero findings
- **THEN** the fixture retains the original full screen, accessibility tree and every reported issue and failure before moving any content
- **AND** it binds one Settings Form, navigation bar and Close action in the same application window and PID, with finite complete geometry and no keyboard
- **AND** it sends at most one native upward drag inside the measured clear Form body, without a pause, repeated gesture or action retry
- **AND** it retains the resulting full screen and accessibility tree and requires the same PID, window, Form, navigation and Close frames plus an observed upward displacement of the same uniquely identified foreground row
- **AND** only a valid comparison runs a second audit with the same four audit types and every issue unhandled, in a separate named activity
- **AND** zero initial findings do not omit that measured comparison or its second audit
- **AND** the original audit error has priority over a later diagnostic error and all original recorded failures remain failures
- **AND** the external diagnostic retains its original 600-second total bound and supplies no accessibility acceptance credit
- **AND** the absent-flag default path and the separate Inspector pause path remain unchanged

#### Scenario: Localize three foreground boundaries without acceptance
- **WHEN** VEYRANDI_SETTINGS_STAGED_SCROLL is `1` and both earlier diagnostic flags are absent or not `1`
- **THEN** the existing selected method runs a diagnostic-only sequence on the restored Form with a fresh accepted app launch for each stage, retaining the original baseline audit before movement
- **AND** the three named stages place the toggle fully above the clear viewport while its footer and the complete scope header remain visible, then the footer fully above while the complete scope header remains visible, then the complete scope header above
- **AND** every baseline and shifted audit uses the same four enforced types and returns false for every issue, retaining original failures and original-error priority
- **AND** each stage binds unique finite Form, window, navigation, Close, scope-header cell and Payees owners in the same positive application PID without a keyboard
- **AND** at most four measured native upward drags per stage use the current clear viewport and observed remaining travel, including only measured unconsumed travel from the preceding drag
- **AND** before each drag the current uniquely owned Form supplies finite nonempty realized-cell frames; the X coordinate is the midpoint of the strictly positive leading strip between the clear viewport edge and the minimum cell leading edge, and the full vertical segment stays inside the actual Form/clear viewport and outside every current realized cell
- **AND** absent or invalid cells, no clear strip or a segment that touches a cell fails before a gesture; original Y endpoints, requested travel, measured loss, slow press/hold timing and all exact following-content criteria remain unchanged, with current cells, lane and endpoints retained
- **AND** the host frames stay equivalent under the existing immediate-adjacent-edge test policy and the two retained native anchors must show the same finite nonnegative upward displacement, unchanged shapes and ownership
- **AND** a target removed by native virtualization is explicitly reported as a projected target derived from those two agreeing actual anchors, never as its actual after-frame or evidence of an offender
- **AND** a still-exposed target must agree with that projection; missing or ambiguous anchors, inconsistent movement, changed owners, invalid geometry or unmet stage boundaries prevent the shifted audit
- **AND** original full-screen images, full accessibility trees, actual and projected frames, requested and observed travel, issue counts and every unhandled issue remain available per named stage
- **AND** the three-stage sequence has one unchanged external 600-second total bound with no SDK-finalization reserve and no Inspector pause
- **AND** its runner must record diagnostic_only true and native_acceptance false, even when no issue is reported
- **AND** a first observed count transition requires a later separate fresh run before localization credit; no count supplies accessibility acceptance or identifies an offender
- **AND** absent-flag normal execution and the existing Inspector and one-scroll paths remain unchanged; conflicting diagnostic flags fail before a launch

#### Scenario: Compare baseline text with actual VoiceOver speech without acceptance
- **WHEN** VEYRANDI_SETTINGS_BASELINE_VOICEOVER is `1` on the existing English largest Sheets and Menus selector and all three earlier diagnostic flags are absent or not `1`
- **THEN** the diagnostic retains the original accepted synthetic Overview, Add audit, Close and Settings baseline route with all four enforced types and every finding unhandled
- **AND** it retains every original failure, restores XCTest continuation and gives the original Settings audit error priority over a later diagnostic error
- **AND** one positive public AUT PID and unique native window, Settings Form, bar, Close, Footer cell and Scope-header cell own the three exact visible StaticText leaves Footer, This space and Personal, with complete labels and finite frames inside their original cell and clear Form body
- **AND** original full-screen pixels, full hierarchy and owner/leaf geometry remain available before the comparison and at each observation
- **AND** the fixture records the initial VoiceOver state, registers teardown restoration before enabling it and restores that state on every path before app termination using the existing ShellSheetTests public service pattern
- **AND** before each target a unique noninteractive Settings navigation-title StaticText in the same bar/window has its full label, finite visible frame and separation from Close proved, receives one focus tap and supplies a complete actual Settings speech observation under the existing10-second predicate bound
- **AND** each exact native leaf receives one focus tap and one bounded existing10-second currentSpeech predicate observation, requiring its complete existing text words in order at the start of the actual utterance, without a Button-role expectation
- **AND** that target utterance must differ from its retained Settings sentinel utterance; missing sentinel evidence or no text transition fails closed, including when VoiceOver was already enabled before launch
- **AND** actual utterance transitions, no-speech and service-error facts, waiter result, target label/frame and original focus pixels bind each reading without claiming a private focused-element identity
- **AND** before and after each focus the same PID, unique owners, labels and equivalent original frames remain required; changed ownership or geometry invalidates the baseline comparison
- **AND** there is no Hide amounts activation, double tap, scrolling, reveal, focus retry, new timeout, production change, handled issue or waived audit finding
- **AND** the diagnostic retains one600-second external total with no reserve, diagnostic_only true and native_acceptance false, even if all three readings match
- **AND** matching speech does not remove the original audit RED, identify an opaque issue or establish an SDK defect; all normal, staged, Inspector, foreground and Core Catalog paths remain unchanged when this flag is absent or not `1`
- **AND** a conflicting diagnostic flag or an unavailable iOS27 public VoiceOver service fails explicitly before launch, with no skip or alternate path


#### Scenario: Compare explicit accessibility isolation of the Settings underlay

- **WHEN** the isolated native comparison applies the Settings-only accessibility-hidden modifier to the tab root before both modal presenters
- **THEN** Settings retains its original native sheet, navigation, full text, controls, identifiers, actions, scopes and privacy behavior
- **AND** the original three native sheet/menu audit methods retain every enforced audit type, unhandled finding, command and time bound without a diagnostic fixture flag
- **AND** original full-screen pixels and AX must confirm the foreground Form, visible complete labels and Close remain accessible; the complete methods must close Settings and reach the original root commands and menus
- **AND** original phone and M5 audit profiles and the complete privacy profile are required before adoption; an audit count alone does not qualify the change
- **AND** preview receipts remain diagnostic-only with native acceptance false; all source, product, signature, runtime-warning and owned lifecycle guards remain unchanged
- **AND** failure retains the original result without an assertion waiver, extra gesture, retry, timeout increase or full-screen production change


#### Scenario: Compare a separate native full-screen Settings presentation

- **WHEN** the isolated diagnostic changes only the baseline Settings sheet presenter to a native full-screen cover
- **THEN** SheetScaffold, Settings content, navigation, Close, onDismiss, environment, scopes, values and privacy remain unchanged
- **AND** every original audit type, unhandled finding, command, source/product/signature guard and 600-second case bound remains required
- **AND** the original M5 three-method audit profile runs first; phone audits, complete privacy and original visual/interaction evidence are required before an adoption proposal
- **AND** the rejected tab-root accessibility-hidden modifier is absent and all preview receipts remain diagnostic-only with native acceptance false
- **AND** production Settings remains a sheet until an explicit owner decision approves the concrete alternative; a different audit count alone grants no production acceptance or framework-cause claim


#### Scenario: Adopt the owner-approved full-screen Settings host

- **WHEN** the owner-approved Settings presentation is applied after the 29 October 2026 decision
- **THEN** the native presenter, DESIGN.md, HTML root and native handoff consistently use the full-screen Settings navigation host on iPhone and iPad
- **AND** the existing Form, route binding, dismissal callback, scopes, commands, Back, Close and privacy projection remain unchanged
- **AND** original phone and M5 audit methods retain every audit type and unhandled finding; privacy, navigation, focus and final composition require their relevant original checks
- **AND** the retained Add focus failure remains open until corrected and qualified; a Settings audit or privacy pass does not close it or prove a framework cause
