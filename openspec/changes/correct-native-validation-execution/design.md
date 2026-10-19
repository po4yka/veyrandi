# Design

## Context

The phone setter reports Landscape while the actual screenshot remains Portrait. The Russian Manual title crop includes a keyboard image even with a measured Vision ROI. Two host card methods fail in Vision with e5rt error 13 before semantic comparisons.

## Decisions

Use the unchanged installed orientation test for a controlled A/B/A comparison of built plist configuration in isolated signed products. Read the effective scene/controller masks if that comparison does not separate the causes. Change the generator source only for a demonstrated cause.

Keep the original native screenshot, capture geometry, viewport, appearance and raw recognition attachments. Physically crop raster input to the measured text viewport on the actual pixel grid; do not filter OCR strings, change language/accuracy settings or remove complete-phrase comparisons. Cover subpixel drift and invalid or empty regions at the shared pure geometry boundary, then run the complete original native EN/RU methods.

For host Vision, compare automatic and explicitly supported compute-device selection using the same real render pixels and request configuration. If device selection is causal, configure each host request explicitly through supportedComputeStageDevices; missing support or execution errors still fail. Do not change global services, recognition accuracy, expected values or hidden-disclosure checks.

## Validation and TDD

Existing native failures and two consecutive host runs are recorded red evidence. Observe a current minimal reproducer, implement one confirmed fix at a time, and run the original complete scenario. Add pure geometry tests before its implementation. Production behavior changes require an actual red/green installed-app comparison. Test fixture corrections do not establish new product behavior.

Run ./tools/check.sh, fresh compiler and affected semantic analysis, the full dedicated phone Simulator gate and complete iPad lane. Inspect changed native captures. Record failures and positive results separately; no skipped tests, recording mode or CI credit.

## Remaining native fixtures

Correct removed-placeholder assertions to the real native Manual chooser with fresh accepted setup. Preserve the original space menu, Settings and privacy oracles. Diagnose menu delivery with a temporary DEBUG-only passive observer on the unchanged Menu; record only runtime types and geometry, and remove instrumentation before final acceptance. Accessibility issue handlers capture the actual issue and return false; audit types and failures remain enforced.

Native23 confirms that the same center tap reaches HostingUIButton on Overview but NavigationStackHostingController.HostingView on Transactions. The measured Menu label is only 20.33 points high. First qualify one bounded candidate: a 44-point minimum on the original label with a rectangular content shape, preserving the outer leading frame, largeSubtitle placement and navigationSubtitle. This corrects a measured target-size defect but does not establish the delivery cause. Keep the original all-root center-tap oracles and record the new actual recipient. If a complete target still loses delivery, reject the sizing hypothesis; do not grow padding or add touch forwarding. A future header-composition change must explicitly preserve collapsed context and avoid duplicate expanded names.

Native25 resolves that label to a 36-point native control, so the complete target has not been reached. Qualify the documented native `controlSize(.large)` environment as the next single control-sizing variable. Record the trigger frame before the same tap and check its size after the original menu-opening oracle, so diagnostics do not prevent observing delivery. No arbitrary padding or alternate tap is added.

Native26 still reports a 36-point visual AX frame. This is not proof of an undersized touch region: native controls can expand hit testing beyond their visible frame. Remove the new frame-size proxy, retain the original complete center-tap oracle and qualify the current label with the existing root audit, including its enforced hitRegion type. Do not claim the sizing hypothesis is falsified or confirmed before observing actual Transactions delivery.

Native26 compares the same populated Add chooser at medium and after one native drag to large. Medium fails element detection without an associated element; large passes. The medium screenshot shows blurred Overview amounts behind the sheet, while large looks opaque; the expanded recent rows also differ in clipping. Qualify one presentation variable at the original medium detent: an opaque system grouped background for the enclosing sheet. Keep the native navigation material, detents, data, labels, row actions and audit types. No other sheet is changed. Remove the temporary expansion diagnostic after the original medium scenario is qualified.

## Risks

A passing subset cannot establish full acceptance. A supported CPU choice can make real OCR execution portable but does not establish the underlying system-service cause. Pixel cropping must preserve every visible text pixel and original screenshot orientation. The phone plist hypothesis remains unproved until the controlled comparison.

## Current causal probes

Native27 falsifies opacity alone as the medium Add audit cause and confirms actual Transactions delivery still fails after label sizing. Qualify plain native Menu style with unchanged original center taps and passive recipient evidence. Separately compare a single actual content scroll while strictly retaining medium detent and all3 recent rows. These are temporary diagnostics, not acceptance substitutes. Remove diagnostics before final checks.

## Native header composition decision

Native28 plain Menu style still fails ordinary Transactions activation. Move the same real Menu into the existing first-content-header seam. After the Main merge, the concrete NativeRootHeader composes it before the inherited app header, preserving the example banner and own-data exit. List roots use the existing native Section header; Overview keeps its ScrollView. RootChrome receives exact visibility through a private preference rather than an environment override. Use native subtitle placement for plain inline context only once the real Menu leaves its parent scroll viewport. Keep native title, Search drawer, query and cancellation. This changes Transactions ordering from title/space/search to title/search/space; a native large-subtitle custom view has repeatedly failed delivery there. Do not emulate its hit testing or replace native Search. Update DESIGN with this explicit native composition rule. Qualify actual List visibility callbacks, all-root center taps, title collapse, Search, iPad and large text before acceptance. No invisible placeholders or coordinate forwarding.


Meaningful Add account captions and the Repeat recent header use the canonical secondary-label color. Retained Native39 pixels show that hierarchical secondary styling inside a tinted Button produces a 2.274:1 account caption; the native default section header produces 3.287:1. Both are below the existing 4.5:1 floor. Measure each complete original native text leaf separately; retain all four semantic audit types. This color correction does not establish the cause or resolution of the unassociated element-detection issue.

## Exact root visibility boundary

Native54 reaches the original partial-rest oracle on Overview and fails because the inline Personal subtitle appears while part of the Menu remains in the unobscured viewport. Replace the default 50-percent scroll visibility threshold with positive-area intersection in an explicit root coordinate space. GeometryProxy.bounds(of:) returns the ancestor viewport in the Menu's local coordinates. Preserve that origin and intersect it with the Menu's local bounds. Missing, zero or nonfinite transitional geometry must preserve the known visibility; disappearance clears it. Do not subtract safe-area insets twice. Qualify named-space propagation through both ScrollView and native List, partial rest, full navigation coverage and return before acceptance.

## Native Add presentation ownership

Native57,59,63 and65 preserve all four semantic audit types and show the same SwiftUI-medium failure while the public UIKit page-sheet control passes. Explicit SwiftUI background removal, form/page sizing and the public prefersPageSizing property alone do not resolve it. A scoped native page-sheet adapter owns both existing Add entry points; Settings retains its existing SwiftUI sheet. Preserve the whole inherited environment with a stable UIHostingController and explicit required Close callback rather than inheriting the presenting root's DismissAction. Add emits one options value for large-only and unsaved dismissal prevention; the controller is the only detent owner. Serialize physical Add/Settings presentation, keep stale dismissals from clearing a different current route, and complete focus return only after actual dismissal. Teardown cancels its pending UI task and dismisses its own retained host. This is not acceptance until original real-app medium, drafts, edit, privacy and broader local checks pass.

## Measured title pixels in an app-switcher positive control

Native77 raw Vision observations read the real keyboard symbol and complete title together as `E Manual`. The native StaticText frame also includes that symbol. Reuse the existing Manual title viewport after the exact native keyboard image, shared with the complete UI phrase checks. Normalize the measured viewport within the actual foreground window and map it through the existing eight-orientation inward raster crop onto the actual scaled card. Keep the full card and original foreground geometry. Only the visible-title positive control uses this crop; hidden cover checks retain the complete original image and strict opacity, text and pixel assertions. Do not strip the prefix, change candidates or add recognition vocabulary.

Native85 passes medium Add, physical rotation and the complete Overview context roundtrip. Transactions now passes the former partial-rest assertion, then exposes an impossible covered-position fixture: its original native List Menu wrapper is64 points high, while the collapsed navigation bar is54. The actual failed pose still leaves5 points in the content viewport. Position against the measured contiguous native top chrome (actual window top through navigation bottom), and use that same rectangle for the unchanged whole-Menu containment contract. Preserve the complete outer AX frame, window bounds, non-hittable, outside-viewport and unique-inline assertions. No production height, inner-leaf substitution, fixed padding or assertion removal applies. Later covered assertions did not execute in the red and are not credited.

## Accepted opening in the export fixture

The full Native134 run and unchanged Native139 reproduction fail before export opens: the fixture waits for a global StaticText labeled `€500.00` immediately after setup. Actual Native139 AX shows the accepted Overview, a correct No records cash-flow summary and an Assets amount spoken as `500.00 euros`. The Accounts section is below the initial viewport and its lazy account row is not yet exposed. The original opening is not a cash-flow transaction.

Use the existing `native.accounts` readiness and bounded `revealNativeOverview` helper, as the accepted-opening persistence test already does. Scope assertions to the single native account button and retain the original account name, EUR currency and complete €500.00 balance before export and after relaunch. Retain actual row AX and screenshot attachments. Preserve every original scope switch, disabled-delivery and absent-pending-file assertion. Do not alter production amount speech, timeouts, stores or export behavior. This is a test-fixture correction, not a production-behavior TDD cycle.
