## Context

Earlier installed detail failures led to explicit primary financial facts and the canonical secondary explanatory caption role. Current Budget limit, caption and date glyph measurements pass at 21, 5.4596 and 18.8194 against the unchanged 4.5 floor. The full phone SDK audit still reports second-period Spending `€0.00` at `(324,798.1667,46,20.3333)`, behind native TabBar `(0,791,402,83)`. It supplies no supported failing color pair or root-cause attribution.

## Goals / Non-Goals

Retain the observed native visual improvement without changing financial facts, privacy, native navigation or accessibility content. Full system contrast qualification remains required and open. This slice does not claim a phone full-audit fix, a system defect, a chrome-excluding List viewport or unobserved appearance acceptance.

## Decisions

Keep explicit primary semantic financial facts and the generated secondary explanatory captions. Preserve native text size, owner masking, exact formatting, hidden/incomplete branches and calculations.

Use `.scrollEdgeEffectStyle(.hard, for: .bottom)` on the existing Budget List. The pre-hard original shows Spending and amount glyphs through the tab controls; the hard-only original removes that bleed while preserving the controls. This follows DESIGN sections 2 and 9: financial text uses stable readable surfaces, and system scroll-edge effects remain native. Apple describes [hard](https://developer.apple.com/documentation/swiftui/scrolledgeeffectstyle/hard) as a nearly opaque boundary. The API is available at the iOS 26 deployment floor.

Remove the isolated `VStack(spacing: 0)` wrapper. Actual NEXT measurements leave `native.budget.detail` at `(0,0,402,874)`, identical to hard-only FINAL, and report the same occluded amount rectangle. Its phone full audit fails; the plain-stack viewport hypothesis is rejected. Keep the title, toolbar and editor sheet on the original List chain. Do not replace it with another unverified container or gesture adjustment.

The HTML reference `docs/design/mockups/root-screens.html` and handoff at base `0805845606c4fc9480d52d3e973fdc08251a2e44` do not model UIKit scroll-edge compositing or the backing accessibility viewport. The retained deviation is native system edge treatment, with no HTML layout change. Parent owns the matching handoff update.

## Validation boundaries

The same original contrast method, required limit/caption/date measurements and full unhandled SDK audit remain the public boundary. Keep every issue unhandled, existing floors, ten-move fixture bound and default diagnostics. A visible improvement does not convert the known phone audit failure into acceptance. Native and source receipts remain tied to their exact source seals.

The closed NEXT run passed both rotation methods and M5 contrast, but phone contrast stayed red. FINAL hard-only had the same phone red. Preserve both results; do not infer a source palette cause, hide the occluded leaf or declare an SDK misattribution proved. Remaining appearance checks and full contrast qualification stay open.

## Risks / Trade-offs

- A clearer native bottom boundary does not fix accessibility viewport exposure. Keep the failed full audit and its open qualification task.
- The visual comparison covers the observed light phone state. Do not extend it to dark mode, largest text or other detail owners without corresponding evidence.
- Retaining native chrome avoids a custom material or bar implementation. No color token, padding, clipping or accessibility-hiding change is introduced.

## Data policy

No schema, data format or migration change. No user data enters logs or diagnostics from this modifier.
