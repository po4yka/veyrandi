## ADDED Requirements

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

#### Scenario: A native Menu is completely covered by top chrome

- **WHEN** the native covered-Menu fixture positions the unchanged Menu under system chrome
- **THEN** its measured occluding region spans the actual window top to the actual navigation-bar bottom, with the navigation-bar width
- **AND** positioning and containment use that same measured region rather than fitting a64-point List accessibility wrapper inside a54-point navigation bar
- **AND** the complete original Menu frame remains inside the actual window and occluding region, outside the content viewport, non-hittable, and accompanied by exactly one plain inline space name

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

#### Scenario: A pushed Notifications page has a separate Form

- **WHEN** Notifications opens from the Settings root
- **THEN** positioning uses its actual unique page and native collection owner rather than a root-only identifier
- **AND** its viewport is the actual page collection intersected with its window below its own navigation bar
- **AND** an underlying root navigation bar or an arbitrary window inset cannot replace those observed boundaries
- **AND** the complete control, original tap point, hittability, movement limit and deadlines remain required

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

#### Scenario: Native action readiness has slow AX observations

- **WHEN** the original Save readiness predicate evaluates the actual native action
- **THEN** resolved existence, enabled state and frame, live hittability, original frame checks and original keyboard relation all remain required within the same 10-second wait
- **AND** bounded diagnostics retain the actual evaluation values and query times instead of qualifying readiness from later AX queries
- **AND** a snapshot error is non-ready and a timed-out waiter remains a failure, with no action retry or changed timeout

#### Scenario: A setup snapshot contains an empty keyboard root

- **WHEN** the same native setup snapshot contains one finite nonnegative zero-area Keyboard root inside the closed bounds of its action's window
- **THEN** that root has no occluding area and does not prevent readiness
- **AND** window and action frames remain finite, positive and wholly contained, with unique action and window ownership
- **AND** a positive-area keyboard retains the original containment and action-above-keyboard checks
- **AND** negative, nonfinite, outside-window or multiple keyboard roots remain non-ready
- **AND** enabled state, live hittability, the original ten-second deadline, reveal cap and single action remain required

#### Scenario: A DatePicker consumes a centered field-reveal drag

- **WHEN** the original lazy Form reveal starts within a DatePicker and does not move the Form
- **THEN** the same bounded reveal uses the existing complete44-point start region at the appropriate measured viewport edge
- **AND** the start region and endpoint remain inside that viewport and its actual window
- **AND** the original distance,0.1-second press, twelve-gesture cap, exact input, full-control checks and audits remain unchanged

#### Scenario: A popup owner binding does not match uniquely

- **WHEN** the original exact live identifier/frame filter rejects the observed closest popup collection
- **THEN** diagnostics retain the original snapshot chain and scalar values read by that filter with unchanged getter order and short circuit
- **AND** further AX and screen captures occur only after the original rejection decision
- **AND** diagnostics do not qualify an ambiguous owner, add a tap or extend the original closure deadline

#### Scenario: The same native popup frame differs only below the approved point tolerance

- **WHEN** the observed closest collection and a live candidate have the same type and identifier but their frame components differ by no more than0.000001 points
- **THEN** finite positive frame comparison accepts only differences within that maximum for each component
- **AND** the original ancestry and exactly one matched candidate remain required
- **AND** differences above that maximum, invalid geometry and ambiguous candidates fail
- **AND** the original full outside target, single tap, selected-root checks and shared ten-second closure deadline remain unchanged

#### Scenario: The exact app-switcher card is partially outside the screen

- **WHEN** the original privacy positive control must page the exact identified application card into view
- **THEN** each native pan starts in a complete 44-point region inside that card's visible intersection with the actual content and containing window
- **AND** the same sampled geometry projects the original card center to the actual content center, with a finite endpoint inside the content and window
- **AND** the original three-movement cap, 250 velocity,0.1-second press,0.5-second hold,2-second per-page wait and10-second existence waits remain unchanged
- **AND** the complete original card must remain hittable and wholly on screen before unchanged OCR, hidden-cover and exact unsaved-form resume assertions can qualify it

#### Scenario: Native shared edges contain floating-point roundoff

- **WHEN** complete native control and viewport edges differ by at most 0.000001 point
- **THEN** point containment and scroll direction may coalesce only the exterior shared edges within that limit
- **AND** raw finite positive geometry, complete raster containment, native hittability and the original eight-movement bound remain required
- **AND** clipping of 0.01 point or one physical pixel remains rejected on every edge

#### Scenario: Native editing menu pages its original commands

- **WHEN** the original investment-opening field exposes Select and a visible native Next Page control while Select All is on a later menu page
- **THEN** the fixture activates that actual complete visible page control and selects the observed Select All command before replacing the full original field value
- **AND** it preserves the original input, keyboard, save-failure recovery, actions and timeouts without selecting a partial value or bypassing the system menu

#### Scenario: Lazy restored header and largest landscape selection
- **WHEN** Search restores ordinary Transactions with retained List scroll
- **THEN** the original Menu is revealed within the existing native movement bound before exact existence, uniqueness and hittability checks
- **WHEN** the largest selection action fits the actual unobscured native viewport
- **THEN** invented fixture margins do not prevent bounded native scrolling
- **AND** the complete action remains clear of real native bars and retains every Select and Done state assertion

#### Scenario: A financial token is part of a different amount
- **WHEN** the original Vision observation contains a negative or positive sign absent from the expected money, a foreign currency prefix, an extended number or two occurrences of the expected money
- **THEN** its substring cannot qualify one exact visible monetary value
- **AND** generic native label and date callers, original request accuracy, complete captures and all monetary signs retain their existing requirements

#### Scenario: CGRect accessors normalize a negative stored size
- **WHEN** a negative stored native size overlaps the positive window after Core Graphics standardization
- **THEN** the source geometry is rejected using its original stored width and height
- **AND** standardized positive extents cannot qualify an invalid original rectangle

#### Scenario: Absent lazy target during native positioning
- **WHEN** an original root control is not exposed after one bounded native movement
- **THEN** diagnostics record absence without dereferencing that missing element's identifier, label or frame
- **AND** the original remaining movement budget, target, complete-frame and final context assertions remain required

#### Scenario: Native scroll drawer changes the final viewport
- **WHEN** native drag feedback collapses or expands the Search drawer around a reachable original selection control
- **THEN** the fixture measures the coherent final pose after the established slow native gesture and terminal hold before choosing another direction
- **AND** no extra movements, larger timeout, truncated text or incomplete target can qualify it

#### Scenario: Search keyboard occludes inherited lazy content
- **WHEN** minimized landscape Search leaves insufficient native content height for the inherited example banner
- **THEN** the fixture retains the actual occluded pose and all original Search field, keyboard, Menu, exact query and cancellation checks
- **AND** after the original native submit it reveals and verifies that same banner and own-data exit within the existing bound while Search and the exact query remain active
- **WHEN** the original English empty-result caption is below the first native content viewport
- **THEN** the fixture reveals that same caption through bounded scrolling before its exact text check, while preserving the original keyboard visibility assertions, active Search, exact query, Menu and selected root; native scrolling may naturally dismiss the keyboard

#### Scenario: Retained Budget AX rows under opaque chrome
- **WHEN** native List accessibility retains combined rows whose actual text leaves are entirely covered by opaque chrome
- **THEN** pre-audit positioning uses the actual visible text leaves and original unobscured financial facts rather than requiring every retained parent rectangle to fit simultaneously
- **AND** the original full system contrast audit runs without issue filtering and the complete original raster traversal remains required

#### Scenario: Budget period header is virtualized before a visible fact

- **WHEN** a current native Budget cell inventory starts with period facts whose preceding header has been virtualized away
- **THEN** the fixture reads the complete current inventory once and identifies its actual unique ordered period headers by exact independently generated interval labels
- **AND** leading facts use only the immediately following actual header and must equal the complete ordered suffix of the immediately previous accepted interval, with one to three Spending, Outgoing carry or Remaining rows
- **AND** missing, ambiguous, duplicate, unordered or invalid headers, missing or interposed facts, changed labels or values and invalid interval boundaries fail; repeated amounts never select an interval
- **AND** normal terms and all represented period rows retain exact order and values, and context validation still runs for previously measured rows
- **AND** the original entire-cell viewport guard, unique visible rows, exact per-leaf OCR and contrast, all59 rows/103 leaves/13 intervals, stable bottom,64-step bound, unchanged pan geometry, full unfiltered contrast audit, native chrome and initial/terminal semantic audits remain required

### Requirement: Native menu cancellation and reachability fixtures

Menu cancellation SHALL use one measured complete 44-point target outside the
actual entire popup presentation viewport and SHALL preserve the original
logical popup owner, item-disappearance, sheet-state and selected-root
assertions. Reachability SHALL use the actual unobscured native viewport with
original finite movement limits.

#### Scenario: Large native fields are outside their lazy viewport

- **WHEN** the selected account is committed but AX5 amount input is below the Form viewport, or Note is under the Save footer
- **THEN** the fixture uses its existing bounded full-control reveal before the original single tap and input
- **AND** it preserves exact input, failed-save recovery, discard, cash and privacy assertions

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

#### Scenario: Fractional native viewport edge preserves a complete pan target

- **WHEN** the actual root viewport has a fractional edge, including the retained top116.00000000000001
- **THEN** the fixture builds the complete44-point start region directly within the original viewport and derives its gesture center from that region
- **AND** it preserves raw geometry validation, the original distance and endpoint guards, the eight-movement bound and every complete-header assertion without added gesture space

### Requirement: Lazy Analytics content has an independent scroll owner

Native header fixtures SHALL resolve the actual Analytics List independently of its lazy report card. They SHALL retain the original positive report-card assertion after bounded native materialization, before testing the root Menu and example banner. Post-menu root-context checks SHALL identify the stable selected root container instead of requiring an offscreen lazy child to stay mounted. No report failure, loading state or different caption may substitute for the original accepted report card.

#### Scenario: Largest Russian example opens Analytics in compact height

- **WHEN** the complete original demo journey opens Analytics after its landscape relaunch
- **THEN** its actual List is uniquely identified before the report card is mounted
- **AND** at most eight native content movements reveal the original report-card identity before the unchanged positive existence assertion
- **AND** the same original Menu, current space, Settings command and example banner remain reachable with their existing complete-target bounds and movement limits


### Requirement: App-switcher opening uses the current foreground application

The shared privacy fixture SHALL resolve the existing normalized opening gesture from the actual foreground application window, require finite on-window points, and retain its sampled owner and geometry. SpringBoard SHALL remain the owner of the subsequent card query and bounded paging. The original complete-card, OCR, privacy and unsaved-form assertions SHALL remain unchanged.

#### Scenario: Modal and root privacy cards share one qualified opening boundary

- **WHEN** the original Root, Add and Settings privacy methods open their app-switcher cards
- **THEN** each opening uses that method's existing foreground app and actual window without an activation, timing change or extra movement
- **AND** all three complete original methods must pass on the required local runtime before this fixture change is accepted

### Requirement: Owner-approved canonical final phone acceptance

The final full phone gate for PR13 SHALL use the owner-approved `xcode27.1-ios27.0` profile: Xcode27A9275, iOS Simulator SDK27.1, runtime27.0/24A434, iPhone17 and ARM64. It SHALL use the separate references from main and run all eleven targets with normal exact snapshot comparison. Earlier iOS26.5 failures SHALL remain separate unresolved evidence and SHALL NOT become passed results through this profile decision.

#### Scenario: Explicit acceptance-profile decision

- **WHEN** the final phone gate runs after the owner's2026-10-22 toolchain decision
- **THEN** it verifies the exact canonical profile and runs the complete original inventory without skips, recording mode or weakened assertions
- **AND** the original complete Root, Add and Settings privacy methods must pass on that profile
- **AND** earlier26.5 failures, later same-profile focused passes and unresolved cause limits remain distinct

### Requirement: Reuse mockup selector syntax without caching mutable DOM results

The test-only mockup runtime SHALL reuse a bounded selector syntax plan for repeated matching. It SHALL evaluate each plan against the current node, attributes, classes, state and ancestry. It SHALL preserve existing selector behavior, document order and fresh tree traversal after mutations. No cache entry may retain a document, node or query result. The VM3000ms limit, existing subprocess limits, four Python workers and every current fixture assertion SHALL remain unchanged.

#### Scenario: Repeated selectors across current and replaced trees

- **WHEN** repeated queries use the same selector across multiple nodes and after class, attribute, checked/disabled, ancestry or innerHTML changes
- **THEN** selector syntax is reused while matches and ordered query results reflect the current tree and state
- **AND** existing selector lists, descendant relations, attributes, tag/id/classes and supported pseudo-classes keep their current results and errors
- **AND** bounded cache eviction only repeats syntax parsing and never changes matching or accepts a failed VM call

#### Scenario: Full check after a profiled render timeout

- **WHEN** the original complete four-worker Python suite and ordinary repository check run with the selector-plan correction
- **THEN** they retain every original method, assertion and deadline without retries or skip filters
- **AND** earlier timeout results remain failed evidence; isolated profiles do not supply full-check acceptance or prove an unobserved scheduling cause


### Requirement: Ordinary iPad selection has one complete exact inventory

The ordinary local iPad lane, CI planning and result verification SHALL use the same explicit twelve-case registry. It SHALL retain the ten original cases and both EntryMethodInk appearance cases. The verifier SHALL reject missing, unknown, duplicate, failed, skipped and expected-failure executions. Expanding a selected test class SHALL NOT silently change this inventory.

#### Scenario: The native Add ink class gains method-ink cases

- **WHEN** ordinary iPad selection and result verification run against the current sources
- **THEN** both Add ink cases and both EntryMethodInk cases execute with the original remaining eight iPad cases
- **AND** the SDK result must match all twelve distinct passed identities
- **AND** the full phone lane still includes every compiled test in all eleven bundles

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
- **AND** all eleven targets and comparison-only behavior remain unchanged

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
