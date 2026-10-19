# Design

## Current input completion

The Budget editor keeps one native Form and its existing raw Name, Limit and conditional Rollover cap bindings. It uses the native numbers-and-punctuation keyboard for money input with autocorrection disabled. The exact locale parser determines validity; the keyboard hint does not filter input or change currency, precision, validation or Save eligibility.

At regular height, the stateless NativeBudgetInputFooter shows one localized Done action above Save while an input is focused. At compact height with input focus, the owning navigation bar shows Done and Save instead of the footer. Ending input restores the footer. Both placements use the same identifiers and handlers. Done clears the existing FocusState only: it dismisses the keyboard without saving, closing the editor or changing raw input. Save retains its original preparation, review, stage, submission and retry path.

Compact Done and Save use native plain buttons with intrinsic-width labels and minimum 44-by-44-point frames. No font cap or alternate activation coordinate is used. Complete visible Done text is checked independently with the existing captured-native OCR helper. The regular footer retains its existing native capsule and bordered-prominent styles.

## Active row and privacy

The same Form is wrapped in ScrollViewReader. Name and outer money rows have stable identifiers. One observational Form size/safe-area signature centers the current focused row when the native viewport changes. It does not observe scroll offset, reapply measured insets, write focus or raw input, introduce state, schedule work or recreate the Form. The input-completion change and its landscape follow-up preserve the existing hidden-input bindings and focus/privacy reset observers.

Completing Name before choosing Currency is an explicit native user sequence. The fixture proves Name retention and keyboard dismissal, then activates the registered EUR choice after readiness. EN/RU and cap setup use the existing localized completion helper. This removes an unobserved input boundary; it does not establish the cause of historical 60-second XCTest animation-notification waits.

## Native replacement and next focus

Fresh-field validity tests retain their exact raw replacement and eligibility checks. Original Save/edit and restored-draft journeys use one native long press and the actual software Select All command, wait for that command to disappear, then type the exact replacement. They preserve every later Save, relaunch, draft and accounting assertion. No screenshot delay, shortcut fallback, retry tap or programmatic input assignment is inserted into that sequence.

Before each rotation's focus, the fixture obtains the Form/window intersection below its owning navigation bar and above footer Save. An exposed field outside that viewport is centered by native travel derived from its actual frame. A slow drag and 0.1-second terminal hold use the existing 44-point touch insets; 44 points is not a minimum travel distance. At most eight movements are permitted. Before/after geometry is retained, and complete window/viewport containment and hittability remain required. After focus and rotation, the separate landscape contract requires both the active value and its label to remain clear.

## Measurement and acceptance

Visibility containment/intersections use the existing shared ShellTextReading capture-grid projection and the actual captured-window scale. Raw 44-point target floors are unchanged. The exact observed subpixel drift and a real one-pixel overflow are covered at 2x and 3x. This is a fixture measurement correction, not a production tolerance.

Production TDD uses the retained public native input-completion and active-visibility reds, followed by real native green at the same boundaries. Fixture-only positioning and capture-grid changes do not change production behavior; production TDD is not applicable to those corrections. Historical attempts remain in evidence.md. Latest FINAL18 and NEXT critical receipts support only their explicitly recorded cases. The exact selected e83dbaac source has passed repository checks, full compiler/semantic analysis and unsigned build. Parent has reviewed the matching final handoff and the scoped integration slice. The independent full Budget contrast audit remains open; these source gates do not imply full app, VoiceOver or broader appearance acceptance.
