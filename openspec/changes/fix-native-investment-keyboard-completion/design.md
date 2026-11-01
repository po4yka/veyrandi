# Design

## Context

Both observed forms use a keyboard ToolbarItemGroup with Spacer and Done, and already own a bottom Save area. The new diagnostic uses immutable original Main8932 compiled app/tests. Three actual AUT warnings reach _FrameLayout.init from InputAccessoryBar.body in UUID-verified iOS27 runtime images. This identifies the hosting path, not the exact invalid dimension or an SDK cause. See evidence.md for original failure scope and final guard limits.

The source reference is docs/design/mockups/root-screens.handoff.md at Main8932; DESIGN.md native controls, uncapped Dynamic Type and usable keyboard actions decide. No HTML or business composition changes are planned. The accepted Entry input-actions composition is the local implementation reference, not proof that these forms already work.

## Goals / Non-Goals

Goals: one real native Done while a field is focused, clear complete actions and input, unchanged financial review/save and privacy behavior, and empty original SDK runtime-warning arrays on qualification.

Non-goals: repairing the independently retained missing failed-save feedback, changing 17 unobserved toolbar hosts, parsing, exact financial values, focus permission, command retries, review retention, unknown-outcome handling or storage. Numeric keyboard hints are included only in the bounded candidate supported by the later M5 keypad evidence.

## Decisions

Remove only the two explicit keyboard toolbar hosts. Ordinary regular-height input keeps its existing conditional footer Done and regular Save view. Focused compact-height input places Done in native topBarLeading beside the existing outer Cancel and keeps the same compact Save/Review as the sole confirmationAction, with no action footer or explicit spacer. Focused accessibility-size regular-height input uses only Done in the native bar and the original regular Save/Review as the sole footer action. This avoids competing long Save and Done labels in the narrow portrait bar without restoring the earlier two-action stacked footer. Preserve current labels, native automatic styles and target checks. Shared toolbar Done uses the existing Goal pattern: horizontal ideal sizing on its Text label, then the minimum44 frame and content shape, with plain style followed by horizontal ideal sizing on the whole native Button; other actions retain their current Button frames and styles. Cancel remains native and unchanged. Focus ending hides Done and restores the same original full-width Save area. Neither action is duplicated across active placements.

Use a small stateless generic input-actions view shared by these two current forms, in the existing NativeInvestmentForm source file. It accepts each unchanged regular Save view and compact Save view plus focus/Done, so it does not own financial state or normalize their different current Save styling. The small shared native layout prevents diverging command placement without a new module, dependency or graph entry. Each form owns its original action, eligibility, identifiers and FocusState. Avoid a new generic financial-form abstraction.

Wrap the same Form in ScrollViewReader. Observe its own size and safe-area projection and center only the focused stable row, with no focus assignment, timer, task delay, stored geometry or custom keyboard inset. NativeInvestmentOpeningFields owns the Opening numeric row subtree; a minimal additional hunk is required there for stable row IDs and a same-children AnyLayout. Both forms retain regular vertical field rows and use a horizontal last-baseline row in compact height. No conditional replacement of the TextField, identity workaround, font cap or hidden caption is allowed. This extension-file dependency is explicit in the held proposal and needs parent review before application.

The largest English regression reuses the existing complete successful correction journey. It observes the real Position quantity row in New Holding(raw10) and Opening correction(raw12), each in portrait and landscape with no retap after rotation, then performs the same Done and exact Save/relaunch journey. It requires complete same-cell caption and field, raw value, unique Done and Save/Review targets, >=44-point action and input dimensions, clear native bar/viewport placement, no overlap with Cancel or keyboard/input-assistant UI, and keyboard dismissal without saving. Original quantity12, full cost0.0001, cash500 and ownership50% assertions remain. Cost/ownership entry still traverses the real unchanged helpers. This representative rotation probe does not claim every long cost-caption pose or keyboard profile is qualified; inspect those risks separately if observed.

Run the original real failed-save method without debugger or warning filters for the warning boundary. Its separate known-failed feedback assertion remains active and may still fail; do not call this whole method green until both issues are resolved. Run the unchanged successful correction journey and the largest regression for positive completion. Original runtime warning arrays and every failure stay unhandled. Full check, full analysis/fresh compilation, current relevant native routes and original captures remain qualification gates.

## Risks / Trade-offs

- Native compact bar capacity or field geometry may fail at large text; the new test must fail rather than skip a pose or reduce a floor.
- A keyboard type may expose a separate numeric popover on iPad; no keyboard-hint change is included without new evidence.
- Registered focus observers still clear typed privacy permission. The same responder must survive rotation before Done clears it.
- The source-reference error text remains after the facts. This change does not make its feedback claim pass or use a test scroll to excuse it.

No migration or compatibility path applies to this UI-only candidate.

## Observed largest Currency arrangement

The first candidate run stopped before focused quantity because the private fixture treated a partially offscreen Cost currency button as ready. Keep its existing four-move bound and native commands. Arrange that precondition inside its unique native Investment Form, using finite complete target containment below its own modal navigation and above the observed footer/scroll viewport, then require the actual EUR choice. Retain original window pixels, full hierarchy and raw viewport before tapping. This arrangement does not change any production Picker or accept incomplete focused quantity/caption/actions geometry.


## Observed largest portrait row deficit

The closed 2026-10-20 two-method probe retained a real largest-text portrait
failure at the complete-caption assertion. The original caption spans y95 to
220.33 while the native bar ends at132. The field spans228.33 to293.33,
the first footer action starts317.33 and the keyboard starts589. The full
caption/field row needs about198 points; clear Form content above the footer
has only185.33. The original pixels show Position clipped beneath the bar.
Centering that same row cannot make it fit in this smaller content region.

The earlier candidate moved both actions into the bar whenever focused input
was compact-height or accessibility-size. It removed the stacked footer but
the later original portrait pixels confirmed that Save holding overflows its
44-point bar allocation and overlaps Done. The current decision above keeps
only Done in the regular-height accessibility bar and the original Save alone
in the footer. That remaining footer still needs actual full-caption/field
geometry qualification; neither prior row deficit nor action OCR is waived.
Ordinary regular text, stable fields, raw values and geometry observer remain
unchanged. Both poses and the complete financial relaunch remain pending.


## Observed largest pre-focus quantity arrangement

The four-method run on source6511/46c2b2a4 passed both ordinary complete journeys but both largest methods stopped before keyboard existence in New Holding. Before Currency and after the failed quantity tap, the original AX places the quantity field at y707.7..771.7 behind the unchanged Save footer y668.7..824, while the measured modal Form body ends at644.7. The same-cell caption extends below that clear body. This is not focused-input geometry evidence: the existing private reach checked only exists/isHittable and sent a tap to this occluded field.

Only the private New Holding input arrangement changes. Reuse the Currency helper's current unique Form, own modal navigation, Save, window and observed native scroll-indicator viewport. Before each enter tap, require the complete exact field and, for the numeric rows, its separate exact same-cell caption inside that viewport. The standard Name and Quantity unit TextFields have their native inline label inside the field, not an invented separate caption. Use at most the same four native vertical drags, wholly inside that observed viewport, directed by the current complete row's overflow. Capture the original window, full AX and all raw arrangement frames before assertions and one ordinary field tap. Unknown, ambiguous, invalid or unreachable geometry remains a failure. Keep general reach and Opening replace unchanged, all input/focus/rotation/financial assertions, timeouts and production untouched.


## Closed focused landscape caption red and Known cost arrangement

The next four-method run reached the actual focused largest-text quantity and rotation. In landscape the clear body is y78..231. The focused raw10 field ends at231, but the two-line caption ends at292.167. The original pixels show the lower caption behind the keyboard. The compact first-baseline HStack gives the caption189.667 points and the input488.333 points; the caption's first line aligns with the input while its second line extends below it.

Change only that compact HStack alignment to lastTextBaseline. Preserve its same AnyLayout children, row identity, native field responder, fonts, raw input, spacing, commands and centering observer. This is a candidate: it should align the multiline caption's last line with the field and move the caption upward, but only the unchanged native complete-caption/field assertion can qualify it. Do not add label-priority or width constraints without evidence that this one-variable candidate is insufficient.

The same run's largest retained-failure method stopped earlier at Known cost setup. Its full switch row y600..755.333 intersects the Save footer y668.667..824; the existing normalized trailing-centre tap resolves to y677.667 inside that footer. Arrange this unique switch and its exact same-cell caption inside the same measured native Form body before the unchanged single setShellSwitch action. Reuse the input arrangement's four-move bound and physical native drags, with original PNG/AX/viewport capture before assertion and tap. Preserve the switch's bounded value readback, financial facts and every later failed-Save assertion. This is a fixture precondition, not feedback acceptance or a production Toggle change.


## Native action ink and target ownership

The same original landscape screenshot independently shows Done and Save holding ink touching even though their AX targets have a16-point gap. AX geometry alone cannot qualify complete visible labels. Extend only the existing focused quantity observation, in both poses and both forms: after original window/AX capture and uniqueness/finite guards, capture both exact native target screenshots before running the unchanged NativeExactValuePixels.exactValue recognizer on each complete label. Recognition receives only native target pixels; the expected label is matched after recognition, with no custom words or OCR hint. Preserve every existing assertion and cap. First observe the new public native OCR boundary against current production; visual evidence is not an executed OCR failure.

A separate held source candidate moves fixed ideal sizing, min44 frame and content shape from each compact label Text to the whole native Button. The three affected controls are shared Done and the existing two compact Save/Review buttons. It retains labels, action, eligibility, identifier, native placement and plain style. This may make native toolbar measurement account for the complete control rather than permit fixed-size text to overflow its allocated target. It is not applied or qualified; the native full-label and existing geometry/financial checks must decide. No font reduction, label abbreviation, background or custom toolbar is proposed.


## Acknowledged creation completion reachability

The closed15e350be largest retained-failure method reached Holding saved, but its
creation helper immediately tapped a Done that was not materialized. The full
failure AX retains the completion Form, its accepted facts and a two-page scroll
indicator at0%. Ownership50% already extends below the window; the same source
places cost and Done after that row. This does not prove a lost Save or a dismissed
completion. Sampled movie frames do not capture the brief completion and cannot
replace that full hierarchy.

After the existing saved acknowledgement, bind the unique native CollectionView
that contains that acknowledgement. Retain its public query index so lazy removal
of the scrolled acknowledgement does not change the target container. Make at most
four native upward movements in that same Form, with stable Form count and unique
modal navigation, until the exact unique Done is enabled, hittable and completely
inside its finite Form/window viewport below that navigation. Capture original
native-window pixels, full AX and observed owner/action frames before assertion
and the single Done tap. Ambiguous or failed reach returns failure and stops the
journey. Reuse this helper in both original creation sites, including sub-cent
creation. Do not change general reach, correction completion, Save acknowledgement,
financial expectations, timeouts or any no-scroll failed-Save feedback requirement.
This is a bounded fixture correction supported by the actual missing-Done red;
only another native run can qualify the corrected complete journey.

## Confirmed portrait action overflow and bounded placement correction

Closed receipt f6910c71c84b9364d560f9a0f3e787da1943a2c5a2f6eef144223aab87907102 records a largest-input portrait failure before rotation. The exact method is exported under case-2-attachments, not the first execution-order slot. Its full native PNG and own target crops show Save holding extending beyond the right window edge and overlapping Done. AX still gives separate44-point targets with a16-point gap; target geometry alone is insufficient. Exact native OCR expected Save holding and read only e hol. No money assertion failed at this boundary.

Compute two placement decisions in each mounted form: focused compact height places Save in the bar; focused compact height or accessibility Dynamic Type places Done in the bar. Pass those Boolean values into the shared actions helper. Its toolbarContent must not read Environment values from an unmounted helper instance. Keep the helper's existing Environment use only in its mounted footer body. Do not change the TextField subtree, focus state, raw input, field centering observer, command eligibility, Cancel, failed/unknown feedback, privacy reset or persistence. The existing full-label target OCR,44-point geometry and complete caption/value checks decide the next run. Landscape bar capacity remains a native verification risk.


## Complete wrapped action reading

Closed652e7d91 case2 reaches an intact wrapped Save holding target. Original PNGs B55FBCCB and1F38E2 retain both lines. OCR564E0E4B records separate Save and holding observations, each confidence1. The monetary exactValue utility searches for the complete phrase in one observation; using it for this multi-line action is a test oracle error. The earlier genuine e hol clipping red remains valid evidence.

Change action-only reading to the existing ShellTextReading.reading over every top native observation from the original target pixels. Compare the entire lowercased expected phrase only after recognition. Retain the original target/window PNGs, full AX and raw OCR lines/bounds/confidence. No expected text enters recognition, no words or observations are removed, and partial, duplicate or extra ink remains a mismatch. The monetary recognizer and glyph floors are untouched. Add pure characterization of complete wrapped Save holding and missing/partial/duplicate/extra-line failures; compiler/native results remain pending.


## Safe-area command Window ownership

Closed0d49c96b exposes an incorrect test assumption introduced in the phase-owner repair: all four methods fail before input because Save is a safeAreaInset sibling of the native CollectionView, not a descendant of that Form or bar. Both production editors install this native inset outside their Form content. Replace only that test ownership rule with one exact Window containing the unique Form, exact modal bar and unique phase command, with matching global/window command identifier/frame. Require complete finite positive bounds within that Window and the command below navigation. Keep the measured clear-body formula and indicator limits unchanged. No fallback, first-window choice, input/action OCR relaxation or production change is authorized. This run never reaches Opening or wrapped-action recognition; those remain pending.


## Exact adjacent representable Window boundary

Closed d0459b59 retains both ordinary complete journeys passing and both largest methods failing after one successful quantity arrangement drag. The complete quantity/caption has moved inside the body; the newly added raw Window/Form containment alone rejects Form.maxY874.0000000000001 against Window.maxY874. This is exactly the immediate next representable CGFloat, not visible clipping. The native target is not tapped because the helper returns a null viewport.

Use Main's byte-identical test-only ShellFrameContainment in only the existing Window.contains predicate. It coalesces an immediately adjacent outward shared edge and nothing farther. Retain the raw Form/window intersection, indicator limits, identity/phase-owner rules, bar/footer order, four drags, one tap, all raw/action/financial assertions and caps. Do not round to a native pixel grid: that would also admit a real0.01-point overhang at3x. A second outward representable neighbor,0.01point, one physical pixel and invalid geometry must still fail. Copy the existing six pure tests unchanged, then add the exact874.nextUp observation; compiler/native results remain pending.


## Intrinsic native action labels after the 22 October red

The closed original-four receipt `4b5408aabb08a11f7fba613c3894e51511c55ae93d6a1468c0f46a23285b3fdc` contains two passes and two failures. The largest landscape Save holding target visibly contains only `ave holdir`, while its full-window capture shows glyphs outside the target. Move the existing horizontal fixedSize and minimum44 frame/contentShape into each unchanged Text label for Done and the two compact Save commands. Keep Button style, action, identifier, eligibility and ordinary footer unchanged. This uses the existing Entry/Goal pattern; it does not authorize a new visual design or claim native green. Apple's fixedSize documentation states that horizontal ideal size represents the entire string and may exceed a constraining parent. Native whole-target phrase and geometry assertions remain the acceptance boundary.


## Closed intrinsic-label candidate and next native grouping candidate

The22October27083ed99868669715bda2477e1a4fd73878b2764f6706339ce0de580ad447dc original-four run is4FAIL. Moving sizing inside Text did not cure Save holding clipping. The exact original landscape target953CBC1D-F885-41A9-8672-5AFA2CEC13F7.png still shows `ave holdir`; fullwindow4A2EFA83-8866-4682-800A-39A20DC6CC90.png shows Done and Save holding joined in one glass group. UIImage2 is correctly mapped to Vision8 in BA3EBB90-6FCB-4626-B3E1-4ED7BD6308B7.txt, so this remains an actual visual defect, not an orientation waiver.

The next HELD candidate separates the existing Done and compact Save into native confirmation ToolbarItems with one system fixed ToolbarSpacer. This changes only logical toolbar grouping, retaining complete labels, native fonts/styles, minimum44 target labels, action closures, eligibility and identifiers. Apple documents that ToolbarSpacer separates logical glass groups; no documentation proves that grouping will fix this observed intrinsic width. Strict validation precedes any source application; actual original four methods remain required.

Complete-caption qualification remains independent. BFE4F19B-0589-4AFE-9E75-8E58B95FF7F4.txt and the original fullwindow show the quantity caption26..151.3333 beneath navigation24..78, while the same focused input is87..152 and keyboard starts231. The entire label/input union can fit the153-point clear body, but this actual product positioning does not. The whole row already carries the proxy target ID, so this is not grounds to change the test target or allow a postrotation fixture scroll. No font, row spacing, arbitrary anchor or geometry tolerance repair is part of the grouping candidate. The same complete-caption assertion must still pass before any native qualification.


## Actual scroll viewport resize candidate

The actual27083 native Form spans874x402, while its own vertical scroll indicators span `(841,78,30,153)`, binding the navigation/keyboard-clear scrolling body to78..231. The row already owns the focused proxy ID. No retained artifact records the old outer GeometryProxy callback's safe-area values or timing; its exact internal ordering is unresolved. Replace only that outer-size/inset notification with onScrollGeometryChange of ScrollGeometry.visibleRect.size in both existing forms. Keep the same whole-row IDs and center anchor. The public visibleRect derives from scroll content offset, insets and container size. Observe size only, so centering-induced content offset changes do not create a feedback loop. This is a plausible source-boundary candidate, not proof of the internal cause or native green. Do not add a delay, arbitrary anchor, focus rewrite, fixture gesture, font cap, padding or geometry tolerance.

## Original Settings reach diagnostic scope

The largest retained route reaches the real retained failed Save and then fails the original Settings Unfinished changes reach. Its full movie frame205 remains at Language and region after the existing four global upward gestures; the explicit Settings owner/viewport AX is missing. Add only full original window PNG, app.debugDescription and all exact native.settings.form/window/Settings-navigation-bar/Close/target frames before the reach, before each of its original at-most-four gestures and before the unchanged final assertions. Record actual counts rather than choosing an ambiguous owner. Keep the original gesture receiver, direction, count, assertions, tap and timeouts unchanged. These captures diagnose this independent fixture boundary; they do not qualify a new reveal policy or accept the failure.


## Native Button content sizing after the current phone red

The recovered current phone largest Investment method fails99.164seconds in New holding landscape before Done. Its original Save holding target is(745,24,87,44). The original full window and exact target crop show the leading and final glyphs outside that native target; correct orientation-aware OCR reads `ave holdir`. Separate ToolbarItems and a native spacer did not fix this label overflow.

Remove horizontal fixedSize and the44-point frame/content shape from the three toolbar Text labels. Leave those labels plain so their complete intrinsic text participates in native Button measurement. Set native `.buttonSizing(.fitted)` on each unchanged plain Button, then place its minimum44 frame and content shape on the Button itself. Preserve native styling, font, complete localized titles, IDs, actions, eligibility and regular footer. The shared Done uses the same rule as the two compact Save/Review controls. This uses native content sizing, not a guessed string width or a label allowed to draw beyond its target. Native fitted sizing can still be constrained by a bar; only the unchanged original whole-target OCR and geometry checks can establish success.

The local Xcode27.1 SwiftUICore interface declares ButtonSizing.fitted and View.buttonSizing available at iOS26.0, matching this app's deployment floor. No compatibility branch is needed. Apple documents label ideal sizing and native Button sizing at https://developer.apple.com/documentation/swiftui/view/fixedsize(horizontal:vertical:), https://developer.apple.com/documentation/swiftui/buttonsizing/fitted and https://developer.apple.com/documentation/swiftui/view/buttonsizing(_:). The existing root-screens handoff continues to select native SwiftUI controls; no mockup composition or design decision changes.

## Complete native Button ideal width after the 26 October portrait red

The current phone largest-input method fails64.575seconds in portrait, before its first Done. Original full window62AD3708, exact Done cropF1CF9E88 and AX/framesFE910D8A show a sole trailing Done Button at(338,78,44,44) that visibly renders `Do...`. Its AX label remains Done. The complete quantity caption and raw10 are visible; the complete wrapped Save holding remains in the footer. This red does not involve two confirmation actions competing for toolbar space.

Keep plain Text labels and native fitted Button sizing. Apply `.fixedSize(horizontal: true, vertical: false)` to each of the three actual toolbar Buttons after its plain style and fitted sizing, before the existing minimum44 frame and content shape. The whole control must request its complete native ideal width; the label must not draw beyond a smaller declared target. Keep the shared Done and both compact Save/Review controls coherent. Do not change fonts, titles, placement, footer, geometry observer, focus, eligibility, financial commands or test oracles. Complete target containment, nonoverlap and original phrase recognition must still pass. This is a production measurement candidate, not native qualification or an SDK-cause claim.

The separate M5 animation-idle failure starts at setup Save before the Investment editor exists. It does not establish this form's viewport observer as the cause and does not authorize an observer change.

## Automatic native toolbar measurement after the V3 landscape red

The whole-Button ideal-width candidate passes the portrait Done phrase but the same original method fails after rotation in 77.096 seconds. Official landscape full window BC9347C5 and exact Save crop05E16A32 show Save holding glyphs outside the declared target at(745,24,87,44), with ink reaching toward Done. AX/frames76988A29 retain the complete focused caption and raw10; the correct orientation-aware OCR reads `ave holdir`. The fitted/ideal stack therefore does not keep the long action's visible title inside its native target.

Use the existing Account completion pattern for all three Investment toolbar Buttons: unchanged Text and automatic native toolbar styling/sizing, followed by the existing Button-owned minimum44 frame and content shape. Remove only the explicit plain/fitted sizing and horizontal fixed-size modifiers. Keep placement, spacer, actions, IDs, eligibility and footer unchanged. This delegates the title's measurement to the native toolbar control instead of combining custom presentation and external ideal sizing. Account's observed Done behavior supports this bounded comparison; it does not qualify the longer Save or Review labels. The same four complete original methods, both input poses, full target phrases, complete caption/raw values and persistence remain the acceptance boundary. No observer, font, parser or oracle change is part of this candidate.

## Automatic opening action ideal width after H8 DoneR

The largest-phone original method reaches opening quantity12 and then fails201.485seconds in landscape. Original native pixels show Review opening changes extending past both edges of its target and into Done. The exact Done crop visibly contains DoneR; the exact Review crop loses text at both ends. The separately bound AX rectangles remain disjoint and44points high, so bounds alone do not establish label containment. The original orientation-aware OCR exposes a visible overflow, not a measurement-only false negative.

Request horizontal ideal size on only NativeInvestmentOpeningForm.compactSave's actual automatic Button, before its existing minimum44 frame and content shape. Keep vertical sizing native and every complete Review/Save/Check status title unchanged. The creation Save and shared Done retain their current automatic sizing. This combination was not tested by the earlier plain/fitted/ideal candidate: it keeps automatic native styling and adds only the complete opening action's intrinsic width request.

This is a bounded production measurement candidate. No fixed label frame, guessed width, font, placement/spacer, footer, viewport observer, focus, parser, callback, eligibility, failure/unknown authority or fixture/oracle change is permitted. The unchanged original method must prove complete nonoverlapping target phrases and geometry, raw values, explicit financial save and relaunch before acceptance; static checks cannot establish native success.


## Compact-only opposite-side completion after the G11 opening overflow

The4031 automatic whole-Button ideal-width opening candidate fails the original G11 largest phone method. Exact original Done pixels visibly contain DoneR, while Review opening changes clips at both ends. The declared targets are separate,44points high and20points apart; this does not contain their glyphs. This is actual native label overflow, not an OCR waiver or proof of an SDK cause.

The proposed single confirmationAction group with plain Buttons and Text-level fixedSize/44 sizing was rejected before implementation: it exactly repeats the executed27083 candidate, whose largest creation action still clipped. Do not replay that composition or its label sizing.

Change only compact placement when the existing saveInToolbar flag is true: place unchanged shared Done at topBarLeading beside the existing outer Cancel, leaving compact Save/Review as the sole confirmationAction. Remove the now-unused explicit ToolbarSpacer and the failed opening Button's horizontal fixedSize. Keep every Button's automatic style, complete title, native font, Button-owned44-point frame/content shape, callback, identifier and eligibility. No other action group, regular footer, row, observer or focus state changes.

When saveInToolbar is false, shared Done keeps its existing trailing confirmationAction and the regular footer remains byte-identical. This is a distinct native placement hypothesis within the approved design, not a promise of width or SDK causality. The unchanged failing phone method must pass its original full target phrases, geometry and financial/persistence journey before any acceptance; the original phone/M5/recovery inventory remains required afterward. No width constants, font caps, shortened labels, title-role change, OCR adjustment or fallback is allowed.

## Direct Review fact navigation after the G12 late RED

The G12 largest phone method passes the original compact action/caption/raw boundaries, then fails after271.544 seconds because direct Review's Original quantity does not appear after four upward swipes. Official failure AX shows corrected policy/account and the native six-page scrollbar at100%. NativeInvestmentOpeningFacts places Original opening before Corrected opening. This establishes a fixture direction error at that observed direct Form; it does not prove lost data or qualify the full method.

Change only assertValue navigation for original/corrected fact IDs when the explicit direct native.investment.opening.form is present. Reuse its unchanged existing clear-viewport measurement. Require the same unique Form, Edit investment opening bar, window, Save opening changes owner and positive PID; actual realized fact IDs plus Save establish pending Review. Source orders quantity, ownership, cost, date, policy and account within Original, then Corrected. A missing target may move only toward consistent fully visible realized anchors. A realized target uses its own current frame. Preserve four native gestures and the existing ten-second existence/value gate; ambiguity fails closed with original captures. No reviewed ID, target frame, fallback direction or geometry tolerance is invented.

The retained generic Review uses a separate List and native.review.confirm, so it is outside this confirmed repair. Holding-detail assertions also remain unchanged. Preserve the foreign Settings-reach capture hooks, every original expected financial value and one Review/Save action. Production45985/287e, action phrases and every input/rotation oracle remain unchanged. A complete new native run is required before qualification.

## Native numeric keyboard candidate

The closed K M5 run shows a system decimal-pad preview popover and its full-window dismissal region while Position quantity retains raw10. Done exists and is enabled, but all ten original readiness observations report it as not hittable. Before the original field tap, no popover is present. This confirms the blocking surface, not its precise creation call or an SDK defect.

Use the existing Goal numbersAndPunctuation/autocorrectionDisabled pattern in the two shared Investment numeric-field builders. The DESIGN amount-entry rule uses the numbers-and-punctuation keyboard for amount entry and has no decimalPad requirement. Change only keyboard configuration. Keep bindings, locale parsing, precision, privacy, focus, captions, actions and Save/Review authority unchanged. The fixture must not dismiss the popover or add a tap. Native qualification of both complete journeys remains required.


The committed3b79aa29 positive failure/recovery feature is merged into the existing keyboard candidate. Keep its pinned reviewFeedback and known-failure Review again, use the committed Save title in regular/compact controls, and keep every keyboard action, native placement, responder and financial command unchanged. Historical Save opening changes evidence remains historical; the current direct-Review title binding is Save.

## Complete Done target pixels after G14 (2026-10-26)

The original four Done target crops are132 by132 pixels and cut the glyphs at both horizontal edges, although original Vision still reads Done with confidence1. Their normalized observation extends to x approximately-0.0084. The shared toolbar Done wraps the automatic native Button in a minimum-width44 frame. Reuse only the existing NativeGoalInputActions toolbar Done pattern: horizontal fixed ideal sizing on the Text label followed by its44-point minimum frame/content shape, and plain style on the Button. Keep the current opposite-side compact placement and trailing regular-height placement. Do not change the label, font, callback or any other action. This is a distinct combination from the previously failed grouped Investment controls; it does not restore that grouping or style Save/Review. Native qualification must prove complete original target pixels and the unchanged44-point floor.

Retain every original OCR observation before validation. Reject any observation whose finite, nonempty normalized bounds are outside CGRect(0,0,1,1) under the existing ShellFrameContainment immediate-neighbor rule. Keep the same orientation, candidates, text reading and complete-phrase assertion, with no added epsilon or altered pixels. This closes the observed false-positive reading; it does not repair or explain the separate idle timeout.

## Whole Done control ideal size after G15 (2026-10-26)

The exact Goal label-sizing/plain-style candidate still exposes a44-by44 Done target in the original G15 portrait creation capture. Its132-by132 crop cuts both horizontal glyph edges and the strict normalized observation guard rejects x=-0.007599807700270349. Keep that guard and the existing label pattern. Add only horizontal ideal sizing to the whole Done Button after plain style so the toolbar receives the control-level ideal-size request. This is a native layout candidate, not proof of a framework defect or guaranteed propagation of the label ideal width. Keep minimum44 target checks, all placements, callbacks, fonts, other actions and financial behavior unchanged.

The current official [fixedSize reference](https://developer.apple.com/documentation/swiftui/view/fixedsize(horizontal:vertical:)) applies ideal sizing to the view that receives the modifier. A Text-only request can leave its parent control constrained. The parent review retrieved this API reference through three successful Context7 commands before this candidate. The separate [toolbar reference](https://developer.apple.com/documentation/swiftui/view/toolbar(content:)) does not establish grouping alone as a width repair. These API facts support the control-level request; the original native pixels must decide whether it fixes this layout.


## Absent Review fact uses the actual clear viewport (2026-10-27)

G18 largest phone recovery reaches the failed Save state but cannot reveal corrected.quantity after four whole-Form upward gestures. The exact diagnostic-only facts retain five unchanged owner/anchor snapshots: Window402by874, Form(0,62,402,812), clear viewport(0,132,402,359), AUT54220 and original.account(16,832.3333333333335,370,222.66666666666674). Original.cost remains a complete direction anchor. The absent-target branch ignores that clear viewport. Actual default swipe endpoints and native displacement are not proven.

Replace only that absent branch with the existing measured owner pan. Use the same ordered direction, native slow drag/holds and44-point internal endpoint margins, with the full remaining clear span for discovery (271points in the captured viewport). Keep realized-target center distance and half-viewport travel unchanged. The total limit remains four movements; no action, deadline, fallback or financial assertion changes. Both shared callers require fresh complete native qualification. Requested travel does not guarantee actual scroll distance or target reach.

## Approved local direct Review Form measurement after G20

The user approved this local criterion on2026-10-27. The largest G20 phone input reaches one measured downward native pan, then stops before its next fact enumeration. Its original normalized Form bottom is874; the next bottom is873.9999999999997. The existing shared immediate-neighbor comparison rejects this three-ULP difference. The current window, bar, Save and computed clear viewport remain unchanged in the retained observations. The data do not prove the upstream coordinate arithmetic or an SDK defect.

Change only normalized Form comparison inside positionOpeningReviewFact. Capture the scale from the actual native screen image. One private Investment-only function validates finite raw origin and size, strictly positive width and height, positive finite scale and finite physical edge coordinates. Compare corresponding unrounded edges after multiplication by that scale; allow an absolute difference of at most one physical pixel. Do not round, clamp or change ShellFrameContainment.

Every current normalized Form must match both the original baseline and the immediately preceding accepted Form. Do not add permitted residuals between movements. Native window, navigation bar and Save retain their existing shared comparisons and current window containment. Retain exact unique Form/bar/Save/window queries, positive unchanged PID, no keyboard, Save label/eligibility/hittability, finite current geometry and the unchanged clear-viewport calculation.

The local rule does not apply to fact geometry, target visibility, direct native containment, final existence/value assertions, current holding readout, retained generic Review or any other caller. Keep the existing absent-target full clear span, realized-target half-viewport calculation, native gesture settings, four-total movement cap and ten-second value gate unchanged. Keep every complete input/action-pixel/rotation, exact original/corrected quantity and cost, ownership, cash, retained recovery and relaunch assertion.

The new rule deliberately admits real normalized Form edge movement up to one physical pixel even when its cause is not arithmetic. A native run must still prove complete reach and every existing acceptance boundary. Add four actual XCTest methods against the private Swift function for the observed Form, the one-pixel edge and next representable over-bound edge, invalid raw rectangles including negative self-comparisons and overflow, and cumulative baseline drift. A separate arithmetic model cannot qualify Swift/CoreGraphics or native behavior.


## Reveal the observed clipped native selection row

A26 Investment retains native65/strict1. After the original one page action, Select All is unique but its126-point row ends at596.6667, below the physical popup bottom565 and keyboard-clear bottom590. The874-point virtual collection is not the visible popup. Retain this RED and the original captures. This is separate from Overview's word-selection context without Select All.

Use one measured native popup pan only when the row is clipped. Resolve the unique direct Other parent of the collection, intersect its frame with the app window and keyboard/assistant-clear body, and reject nonfinite derived edges before use. Keep44-point inner gesture margins. Bind the same PID, editor, field frame and raw value before and after the pan. The physical popup and surrounding geometry stay fixed; its virtual collection can translate vertically. Require actual target progress and full original action readiness plus popup containment after the pan. Do not add a Form movement, another page, another selection gesture, a timeout or a weaker acceptance criterion. Four actual Swift regressions cover the observed rectangle, bounded reverse movement and invalid or unsafe geometry; they do not prove native displacement.
