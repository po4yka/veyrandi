## Context

See proposal.md for the approved presentation change. The current shell owns one optional modal route and supplies the same environment above its presenter. Add already owns its navigation, raw entry, defaults, drafts, save and close policy. Record editing also hosts AddSheet(initialEvent:) in a sheet; it is a separate current use case.

## Decisions

Use a native full-screen cover for toolbar Add. Settings follows the separate full-screen decision approved on 29 October 2026 in fix-native-settings-page-sizing. Both presenters derive their active state from the existing single route. A presenter may clear only its matching route when it dismisses. Do not add a second stored selection, timer or asynchronous route copy. Retain the existing dismissal callback and origin/destination checks for accessibility focus return.

Keep AddSheet's business logic, privacy projections, keyboard behavior and draft safeguards unchanged. Its detent state remains used by the existing record-edit sheet. The toolbar full-screen cover does not use medium/large detents; the controlled native comparison confirmed that this does not require altering the inner content. Keep the original record-edit presentation intact.

The owner-approved full-screen flow replaces the earlier medium chooser on both iPhone and iPad. Existing native controls remain. Do not invent a custom background, navigation bar, transition, replacement data source or audit exception. The HTML reference and handoff must reflect this approved presentation. Give toolbar Add a separate full-window host inherited by its chooser, manual form and reopened draft. Preserve existing Settings, record-edit and other overlay geometry. Keep the current Date input and its actions; hidden controls must not create host overflow. The browser reference does not qualify native zoom or keyboard behavior.

## Public TDD boundary

Retain the actual closed red results from the three original installed-app sheet/menu audit methods before changing production code. Verify that the application sources and graph match that failed build. Add complete full-window navigation geometry and original screen/tree retention to the same methods, then pass every original audit type and later Settings, More and space-menu action. The new viewport assertion is a green acceptance criterion; do not claim a fresh viewport red that did not run. Inspect English normal and largest Russian states on iPhone and iPad.

Run the existing real entry save, draft/discard, Close/focus, adaptive and privacy checks selected from the current test inventory. They must use isolated synthetic stores and keep exact persisted values and failure/recovery assertions. No missing route, skipped audit or diagnostic fixture counts as Veyrandi acceptance.

## App-switcher privacy boundary

Keep the original scene privacy implementation until a valid installed-app regression demonstrates a production defect. The earlier diagnostic used an edge gesture that could remain inside the keyboard. SpringBoard exposed an app-switcher AX container and full-window card without opening the visible switcher. Those captures do not establish a privacy regression.

The fixture must enter the switcher with one gesture from one point above the screen edge, then require a positive native card smaller than the system viewport in both dimensions. A failed system precondition retains the original screen, AX and frames and stops inspection. This readiness check must not depend on cover text or pixels. Keep every original cover assertion, paging and containment check.

Run the original root and Settings controls before the new Add case against unchanged privacy production. The Add positive control requires the complete whitespace-delimited word Manual, allowing an adjacent icon OCR token. Hidden unfinished input must then produce the existing name-only opaque pixel cover through two actual inactive/resume cycles and retain its exact draft after explicit Show amounts. A nil-anchor lifetime correction remains an unproven candidate outside production pending that baseline.

## System decoration in a real iPad card

The corrected M5 root control exposes a SpringBoard icon over the bottom center of the native card. All 1239 differing pixels belong to that external icon. The full system image and original card prove its ownership. The AX tree does not expose a separate switcher-icon frame; the Dock icon cannot substitute for it.

Keep the zero-deviation, full-opacity and exact name-only assertions. For the observed M5 light portrait geometry only, permit a system decoration through an exact reviewed pixel template at its fixed card-relative position. Match the complete template without tolerance, rescaling, searching, or an exempt rectangle. Every other inspected pixel must still equal the solid cover. A changed or shifted template, a nearby/interior mark, or transparency must fail. Other geometries retain their existing checks and cannot inherit this profile's acceptance.

This checks all visible application pixels. Pixels physically occluded by an opaque system decoration cannot be observed in the screenshot. Keep the native full-system/card originals and template provenance. Icon or OS-layout changes require fresh review rather than automatic re-recording. No privacy production change is justified by this fixture defect.

## Historical default-off original image representation diagnostic

This section records the earlier diagnostic contract. Its original-first rule remains the authority for those historical results; the approved normal measurement below supersedes it only for new runs.

The original Add positive control retains a complete Manual label in the actual 614x820 card, but its iOS OCR array contains only Personal and Add. The bounded Mac comparison reads Manual from the original and both uniform 2x variants. That result does not justify a resampling repair or establish a size cause.

The runner-only flag admits one five-observation sequence: the existing original first result, an immutable same-size RGBA8/sRGB copy, a PNG encode/decode of that copy, a uniform nearest-neighbor 2x RGBA copy, and the same original image again. The first original result alone still supplies every existing assertion. Each additional request uses the same accurate en-US configuration without language correction, custom words, expected text, cropping or phrase filtering. The attachment retains every raw phrase array, request revision, image format and image/provider identity. No diagnostic image replaces the source used by the raw opacity, uniformity or exact decoration checks.

The original/copy input is limited to 2,097,152 pixels, the 2x output to 8,388,608 pixels and encoded PNG data to 8 MiB. Integer overflow is checked before allocation. Errors stop additional probes and remain visible in the attachment. The same-size and 2x normalized copies supply a resolution comparison. The raw-to-normalized comparison still combines color conversion and provider materialization; one sequence cannot prove model causality. No privacy fix or native acceptance follows from these observations.

The original native case remains bounded at 600 seconds. A diagnostic-only coordinator may separately allow the known 600-second SDK result-finalization overhead. It must retain the original failure, report diagnostic scope and keep native acceptance false.

## Approved uniform OCR measurement (2026-10-26)

The user approved the reviewed uniform2x proposal after the closed H8 five-observation diagnostic. Its original-first Manual failure remains RED. This approval changes the normal OCR measurement rule; it does not claim unchanged test acceptance or a native privacy fix.

For every captured card, independently of expected words or state, make one direct whole-card nearest-neighbor2x RGBA8/sRGB copy from the original raster and use that copy for the sole normal Vision request. Keep accurate en-US recognition with language correction off, no custom or expected words, crop, region, phrase filter, retry, warmup or fallback. A copy or normal recognition failure throws. Only that first normal request supplies all positive-content and name-only text assertions.

Keep the original raster as the sole input to all opacity, uniformity, corner and exact unscaled decoration-template checks. Map normalized OCR name bounds to the original dimensions as before. Preserve all eight checker controls, complete-word Manual and private-text oracles, system gestures, unfinished-draft facts and original600-second case limits. The original source cap is2,097,152pixels and the2x output cap is8,388,608pixels, with reporting-overflow guards for area, dimensions and row stride before allocation. The optional diagnostic PNG round-trip retains its8MiB cap. No new dependency or product data flow is added.

The runner diagnostic remains default-off and admits one sequence: the first normal nearest2x measurement, original-after-acceptance, same-size RGBA8/sRGB, PNG round-trip of that copy, and original-again. All five requests keep the same recognizer settings. Diagnostic phrases never replace the first normal result; errors remain visible and stop probes.

The observed positive H8 probe drew2x from its normalized1x copy. The approved normal path instead draws2x directly from the original, so that exact path needs new native qualification. Run all three original Root/Settings/Add methods and all eight unchanged checker controls at the same source. Inspect original cover pixels with the new name-bound mapping, retain actual warnings/emitter/guards, and keep acceptance open until the complete original flows pass. No historical result is reclassified.

## Validation and risks

The owner approved the exact dark-decoration amendment on2026-10-26. The original light asset remains unchanged. Three independent hidden cards have identical6000-byte RGBA regions at the existing60x25 coordinates; their189 mismatches against the light asset account for the native failure. The observed black canvas is a supported appearance; geometry alone does not identify its decoration profile.

Select the exact fixture from the existing original-image background sample: opaque white or opaque black. Reject any other canvas and reject unsupported selector dimensions before sampling. Keep the entire original pixel loop, masks, thresholds and2x OCR path. The dark asset is a direct RGBA8/sRGB crop; no pixel in the region becomes exempt. Keep the eight original controls and add two controls for exact selection and rejection, including changed/shifted/missing decoration, nearby/interior marks, transparency and a tiny image. Complete native qualification remains required; the earlier189-pixel failures remain RED.

A presenter-specific binding could clear another modal route or lose focus return; keep the single route and verify both Add and Settings dismissal. Full-screen presentation can affect privacy cover and adaptive navigation; run the relevant installed-app checks and the full Simulator gate. Source acceptance requires check.sh, full analyze.sh and an unsigned build. Keep unrelated existing failures explicit rather than relaxing their gates.

No schema or stored-format change is needed. No migration, compatibility adapter, entitlement or network change is part of this view-host update.

## First-account fixture keyboard precondition

G14 privacy validation passed Add, Root and all ten checker controls. Settings stopped in shared launchAcceptedShell before opening Settings: its Create account readiness observation saw no keyboard and a Save frame at y1237.5, then the post-Save failure hierarchy retained a focused opening field with raw0!, a keyboard at y1028 and disabled Create account at y910.5. The original value0 assertion had passed. The exact synthesized hit coordinate is not measured; these facts support a missing keyboard input precondition, not a confirmed SDK defect.

Reuse one XCTestCase waitForNativeKeyboard(in app: XCUIApplication) -> Bool. It waits for actual app.keyboards.firstMatch existence with the unchanged shellTimeout, asserts the result and returns that result. Guard it after each original opening.tap at all61 observed first-account input sites in53 test files. This includes launchAcceptedShell and both Overview and Investment-general setup sites, as well as the other independently owned fixtures. Stop only that setup operation on failure. Only then send the original single numeric typeText. Keep every original raw value, assertion, native readiness, command count, success condition and time bound. In launchAcceptedShell, retain raw0, one Save tap and the native.accounts ten-second wait. The unsaved lock-input test retains no Save. Do not change generic readiness, add a tap, Done, dismissal, retry or timeout, or alter production. Each owner changes only its assigned input sites; no route or general UI refactor is part of this correction.

G16 retained all61 pre-input presence guards but all three privacy setup journeys failed after Save. The normal SDK binds each failure hierarchy to raw0! and the shifted, disabled Create account. Before Save, the original readiness trace accepted an absent keyboard and action y1237.5; the later keyboard starts at y1028 and action at y910.5. The pre-opening screenshot retains Name focus and an alphabetic keyboard that also has a0 key, so a key-specific check cannot establish numeric readiness. The exact extra-character event coordinate is not measured.

Add requiresVisibleKeyboard: Bool = false to the existing action readiness context. All60 saved first-account input routes set it true only for their original Save after opening input. The one unsaved Lock route retains its original absence of Save. This context rejects an absent or invalid keyboard and requires its full current frame inside the actual application window with ShellFrameContainment. It then keeps the existing action-above-keyboard and other action checks. Default false preserves legitimate keyboard-free actions. Retain all61 pre-input guards, original10-second waits, raw0 assertion and one Save. No production or keyboard-layout change is part of this fixture correction.

The shared helper is compiled by both native UI and E2E targets. Include the existing test-only ShellFrameContainment source in E2E as in UI, with project.yml as the graph source and normal XcodeGen regeneration. Keep one numerical policy and all existing helper and resource memberships.

## Approved additional exact dark capture

The user approved the separate G17 dark-capture reference on2026-10-27. All three complete Root/Settings/Add originals match its6000 RGBA bytes, while26 pixels differ from the earlier approved dark reference. The cause of the observed system-decoration variant remains unknown. Keep the official G17 native65/strict1 result as RED.

Keep the original light and earlier dark PNGs unchanged. The additional asset is the exact approved60x25 RGBA8/sRGB crop at x278..<338,y791..<816, SHA256 `f96ea0ae757f0500a87a0507e3cae4047490b91097d957b764ac75daf18404cd`. Copy these bytes without editing or regenerating the image. For opaque black, select it only after an exact match of all1500 original-region RGBA pixels; otherwise retain the existing exact earlier-dark comparison. Unknown variants still fail. The geometry, zero-deviation threshold, opaque background, name bounds, corner masks,2x OCR and original pixel loop stay unchanged.

Keep all ten existing public checker bodies and default fixture inputs unchanged. Two additional controls require26 deviations against the old reference and0 against the selected capture, and reject a single RGB-channel change by1, another changed pixel,1px shift, missing decoration, nearby/interior marks and transparency. No other pixel becomes exempt. The unchanged E2ETests source glob generates only the new asset's four resource references.

Qualification requires the three original complete native privacy routes plus all twelve checker controls,15 methods in total, each with its original600-second bound and no reserved time. Preserve both inactive/resume cycles, Add draft facts, original cards/metadata, SDK warnings, emitter/PID coverage, source/product/signature guards and owned cleanup. Source/static checks cannot close these native gates.


## Shared initial-name keyboard dependency

The original A29 phone failure is a typeText event-synthesis error: the account-name TextField had no keyboard focus. The native setup source has no application focus-reset handler on that field. A visible TextField is not proof that its keyboard transition has finished. Add only the existing native keyboard Bool guard after the original single account tap and require exact raw name readback before moving to the original opening field. If readiness never arrives, retain a test failure without another tap or a claimed Settings result. Keep the existing case deadlines, opening-field readiness, Save and accepted-state assertions. This remains a fixture dependency correction until the complete original methods pass.

The post-reboot A32 Settings comparison retained an existing Keyboard with frame(0,1376,1032,0) after the name had been typed. Original ordinary English, largest English and largest Russian captures show no software keyboard, while Opening balance and Save are complete. The existence-only guard credited readiness that did not meet the later visible-keyboard Save contract. This does not establish a product occlusion defect or the reason the keyboard is hidden.

Strengthen only waitForNativeKeyboard. Replace its one existence wait with one predicate wait at the same shellTimeout, requiring existence and the existing ShellFrameContainment.contains policy for the current keyboard and application-window frames. Include the actual frame or absence and window frame in the failure message. Keep all callers, single focus taps, original input, raw-value assertions, Save conditions and case deadlines. Do not add a second wait, keyboard-layout rule, retry, host preference or production change. Existing invalidFrames coverage already rejects zero-height, nonfinite and invalid viewport geometry; reuse it instead of adding a duplicate geometry test. Actual software-keyboard availability and unchanged complete native journeys remain required.

## One-shot delivery of sheet focus requests

A34 on the canonical Settings-sheet source still fails the original Add Close oracle: the modal closes, but speech identifies Settings rather than its originating Add control within the unchanged10-second bound. Entry Settings passes. This proves an Add focus-return defect, not a missed-observer timing cause.

Use the existing model request and native AccessibilityFocusState. Each presentation gives its request a unique, transient delivery identity. The model publishes after native dismissal as before. A claim must match that exact request, destination, route and origin, while the sheet is nil and that route is still selected. A successful claim clears only the published request and succeeds once. Wrong controls and stale delivery identities cannot consume it. Actual selection or origin-path navigation invalidates a published request; a new real presentation clears it too. Pending dismissal validation and all navigation, data and privacy meaning remain unchanged.

The modifier uses onChange(initial:true) so a mounted control can claim an already published request. Nil acknowledgement and unrelated controls perform no focus assignment. Only a successful exact claim sets focus true. Real presentation, disappearance, destination departure or owner-path change clears its local binding only when it was true. No onAppear replay, delayed task, sleep, yield, retry, UIKit bridge or alternative focus target is added.

Model regressions cover consume-once, wrong origin/destination/route, stale identical delivery after repeated presentation, navigation invalidation, unchanged/unrelated navigation and a new presentation. They do not prove native focus. Keep the complete original Add and Settings commands, target identities, actual accessibility focus assertions,10-second waits, financial/privacy/setup assertions, original case bounds and source/product/lifecycle guards. Full original native qualification remains open.
