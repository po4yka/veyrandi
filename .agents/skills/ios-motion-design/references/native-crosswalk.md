# Native crosswalk for motion

Use this file before you select a mechanism. It maps each row of
[DESIGN.md section 10](../../../../docs/design/spec/10-motion-and-feedback.md) to the
native code that exists now. Reuse the listed type. Do not build the effect again.

The table is a snapshot. It was read from the code, not from memory. To check it,
run the commands in "Find the current state". A row that says "none yet" has no
implementation. Its mechanism is a proposal, not a fact.

## The tokens

`Sources/VeyrandiUI/Motion/Motion.swift` holds every token.

- `Motion.settle(_:)` is a cubic timing curve. It uses `Animation.timingCurve` with the
  `settleCurve` control points (0.22, 0.61, 0.36, 1). It is not a spring. It is the
  same curve as the CSS `--mo-ease` token.
- `Motion.select` is a spring with bounce 0.1 (`Motion.selectBounce`) on the medium
  duration.
- `Motion.fade` is `easeInOut` on the short duration.
- `Motion.fast`, `short`, `medium`, `long`, `reduced`, `stagger`, and `menuFrom` are
  values. `Motion.seconds(_:)` converts a `Duration` to seconds.
- No code outside `Motion.swift` reads `Motion.select`, `Motion.menuFrom`, or
  `Motion.reduced` now.

The owner decided on 2026-11-13 that the settle token stays a timing curve
([section 10](../../../../docs/design/spec/10-motion-and-feedback.md)). Do not
propose a spring for it in a plan. The question opens again only for a custom gesture
that settles on release. Do not change `Motion.swift` for one effect.

## Crosswalk

| Section 10 row | SwiftUI mechanism | Reuse (file) | Reduce Motion |
| --- | --- | --- | --- |
| Card to detail | `navigationTransition(.zoom)` with `matchedTransitionSource`; other pushes use the system transition | `nativeTripZoomSource` and `nativeTripZoomDestination` in `Sources/VeyrandiUI/OverviewContent/NativeTripZoom.swift`; the same mechanism in `NativePlanningCalendarSheet` in `Sources/VeyrandiUI/Planning/NativePlanningAgendaSection.swift` | Trip zoom: the destination has no custom code, so the system chooses its reduced transition. Calendar sheet: `NativePlanningCalendarTransition.zooms` returns false and the sheet uses its plain stack |
| Dashboard reorder | `List` `.onMove` (native) | `Sources/VeyrandiUI/Overview/NativeOverviewCustomization.swift` | System behavior; no custom code |
| Palette change | none yet | none | Proposal: `Motion.fade` on the palette value, with `nil` animation when Reduce Motion is on |
| Cash flow mode | `.transition(.opacity)` with `.animation(Motion.fade, value: mode)` | `Sources/VeyrandiUI/Overview/NativeOverviewCashFlow.swift`; the same pattern for `mode` in `Sources/VeyrandiUI/Planning/NativeSubscriptionCostsPage.swift` | `reduceMotion ? nil : Motion.fade` |
| Cash flow mode: frame height change | none yet | none | Proposal: `withAnimation(Motion.settle())` around the mode change |
| Cash flow mode: Over time columns rise | An async loop that inserts each day into a `revealed` set with `withAnimation(Motion.settle())` and waits `Motion.stagger` | `revealColumns()` in `Sources/VeyrandiUI/Overview/NativeOverviewDailyChart.swift` | The method returns early: no reveal, final chart at once |
| Period/filter change | `.animation(Motion.settle(), value:)` on the chart data | `Sources/VeyrandiUI/Charts/NativeTrendLineChart.swift`; also `Sources/VeyrandiUI/Overview/NativeCapitalTileCharts.swift` and `Sources/VeyrandiUI/Overview/NativeCapitalBalanceBar.swift` | `reduceMotion ? nil : Motion.settle()` |
| Card to trip page | `matchedTransitionSource` and `navigationTransition(.zoom)` | `Sources/VeyrandiUI/OverviewContent/NativeTripZoom.swift` (callers: `Sources/VeyrandiUI/OverviewContent/NativeOverviewTripsSection.swift`, `Sources/VeyrandiUI/OverviewContent/NativeOverviewTripDetail.swift`) | The system reduced transition |
| Category selection | none found for the selection emphasis; `Motion.select` exists and has no caller | none | Proposal: `Motion.select` on the selected part, with static selection and the text explanation under Reduce Motion |
| Chart scrub | `distortionEffect` shader with an animatable strength | `scrubLens(at:)` in `Sources/VeyrandiUI/Shaders/NativeShaderEffects.swift`, caller `NativeOverviewDailyChart.swift`, constants in `Sources/VeyrandiUI/Shaders/NativeShaderPlan.swift`; the glass marker of a line is `NativeChartValueMarker` in `NativeTrendLineChart.swift` | No lens: `active` is false when Reduce Motion is on. The marker only fades. The readout stays |
| Budget over the limit | `colorEffect` shader on a `TimelineView`, started by a status flip after a save | `inkBleedOnFlip(status:size:afterSave:)` in `Sources/VeyrandiUI/Shaders/NativeShaderEffects.swift`; caller `Sources/VeyrandiUI/Planning/NativeBudgetBar.swift` | The effect is disabled; the final bar shows |
| Amount update | `contentTransition(.numericText(value:))` for the hero figure; `.numericText()` with no value for the sentence text | `HeroFigure` in `Sources/VeyrandiUI/SummaryCard/HeroFigure.swift` (`roll`, `rollValue`); the sentence text in `Sources/VeyrandiUI/SummaryCard/DifferenceCard+Parts.swift` | `HeroFigure` returns `.identity`; `DifferenceCard.swift` sets the animation to `nil` |
| Hide or show amounts: frost reveal | `layerEffect` shader on a `TimelineView` run | `frostOnShow(hidden:)` in `Sources/VeyrandiUI/Shaders/NativeShaderEffects.swift`; callers `DifferenceCard+Parts.swift` and `Sources/VeyrandiUI/Overview/NativeOverviewTile.swift` | The effect is disabled |
| Hide or show amounts: chart marks and captions fade | `.animation(Motion.fade, value: hidden)` | `NativeTrendLineChart.swift`, `NativeCapitalTileCharts.swift`, `Sources/VeyrandiUI/Planning/NativeBudgetPacePlot.swift`, `NativeBudgetBar.swift` | `reduceMotion || hidden ? nil : Motion.fade` |
| Hide or show amounts: menu icon | `contentTransition(.symbolEffect(.replace))` | `Sources/VeyrandiUI/Chrome/MoreMenu.swift`, `Sources/VeyrandiUI/Chrome/ContextItem.swift` | No custom handling; the system applies its own setting |
| Card height | none found | none | Proposal: `withAnimation(Motion.settle())` around the hide or show toggle, so the card height and the content below move together |
| Space change | none found | none | Proposal: `.id(space)` with `.transition(.opacity)` for the new content as one unit |
| App lock | The page frost for the unlock; a UIKit window alpha animator for the cover | `frostOnUnlock(locked:)` in `NativeShaderEffects.swift` (caller `Sources/VeyrandiUI/Privacy/PrivacyCover.swift`); `PrivacyCoverPolicy.removalDuration` in `Sources/VeyrandiUI/Privacy/PrivacyCoverPolicy.swift` | Frost disabled; `removalDuration` returns 0 and the cover goes at once. The animator uses the UIKit `easeOut` curve because `Motion` has no UIKit curve |
| Context opening | Same as Card to trip page | `NativeTripZoom.swift`; `Sources/VeyrandiUI/Planning/NativePlanningContextCard.swift` | The system reduced transition |
| Confirmed save | Haptic only: `nativeResultHaptic(.success, when:)`. No checkmark draw for a save | `Sources/VeyrandiUI/Entry/NativeEntryForm.swift` | The haptic stays. For the checkmark, none yet. A pattern exists for another feature: the `drawOn` checkmark of the AI answer footer in `Sources/VeyrandiUI/Analysis/NativeConversationProvenance.swift` (`transition(.symbolEffect(.drawOn))`, shown once, at once with Reduce Motion) |
| Goal reached | A static "Reached" label with a checkmark on the goals tile | `Sources/VeyrandiUI/Overview/NativeOverviewTile.swift` (`goalReached`) | The static state is the only state. The ring fill, the checkmark swap, and the icon scale: none yet. Proposal: `Motion.select` for the icon scale and `symbolEffect` for the checkmark. The owner decision of 2026-10-04 permits the small bounce for this moment; the token table of section 10 names the select curve for a selection indicator only, so confirm the token with the owner |
| AI package preview | none found | none | Proposal: local highlight with `Motion.fade`; static emphasis under Reduce Motion |

### Haptics

| Result | SwiftUI mechanism | Reuse (file) | Reduce Motion |
| --- | --- | --- | --- |
| Durable save succeeds | `sensoryFeedback(.success)` through `nativeResultHaptic` | `Sources/VeyrandiUI/Preferences/NativeHaptics.swift`; callers `Sources/VeyrandiUI/Entry/NativeEntryForm.swift` and `Sources/VeyrandiUI/Preferences/NativeAppearanceSettings.swift` | Not read. The haptic stays on. The Settings switch reaches it through `nativeHapticsEnabled` |
| Validation blocks Save | `nativeResultHaptic(.error, when: entry.saveWasBlocked)` | `NativeEntryForm.swift` | Same |
| Chart scrub | `nativeScrubHaptic(_:)` (`.selection`) | `NativeHaptics.swift`; callers `NativeOverviewDailyChart.swift` and `NativeTrendLineChart.swift` | Same |
| Typing, navigation, Add, chips, toggles | Native feedback only | none | Not applicable |

### Processing indicators

| Row | SwiftUI mechanism | Reuse (file) | Reduce Motion |
| --- | --- | --- | --- |
| Text or voice run: Thinking Orb | `TimelineView(.animation)` that pauses when inactive | `ThinkingOrb` in `Sources/VeyrandiUI/ThinkingOrbs/ThinkingOrb.swift`; `Sources/VeyrandiUI/ThinkingOrbs/ThinkingOrbStatusRow.swift` for the status row | Draws one static frame (`OrbGeometry.representativeTime`) and no voice level |
| Document run: scan sweep | `colorEffect` shader on a `TimelineView` | `scanSweep(active:)` in `NativeShaderEffects.swift`; callers `Sources/VeyrandiUI/Capture/NativeCaptureFlow.swift`, `Sources/VeyrandiUI/Capture/NativeCaptureImageInput.swift`, `Sources/VeyrandiUI/Import/NativeBankImportSheet.swift` | The timeline pauses and `NativeShaderPlan.sweepPhase` returns the still phase 0.4 |

## Find the current state

Run these from the repository root. Each returns hits now. If a command returns
nothing, or a row above names a missing file, the table is stale. Update it.

```sh
rg -l 'Motion\.' Sources App Widgets -g '*.swift'
rg -n 'navigationTransition|matchedTransitionSource' Sources App Widgets -g '*.swift'
rg -n 'numericText|contentTransition|symbolEffect' Sources App Widgets -g '*.swift'
rg -n 'sensoryFeedback|nativeResultHaptic|nativeScrubHaptic' Sources App Widgets -g '*.swift'
rg -n 'TimelineView|phaseAnimator|keyframeAnimator|matchedGeometryEffect' Sources App Widgets -g '*.swift'
rg -n 'frostOnShow|frostOnUnlock|inkBleedOnFlip|scrubLens|scanSweep' Sources -g '*.swift'
rg -l 'accessibilityReduceMotion|isReduceMotionEnabled' Sources App Widgets -g '*.swift'
rg -n 'static (let|func) ' Sources/VeyrandiUI/Motion/Motion.swift
```

`App` and `Widgets` have no motion code now. Keep them in the commands.

## Reduce Motion in the code

The reference pattern is `Sources/VeyrandiUI/Overview/NativeOverviewCashFlow.swift`
and the chart files that match it. A view reads the setting once:

```swift
@Environment(\.accessibilityReduceMotion) private var reduceMotion
```

It then passes `nil` to the animation. For example, `reduceMotion ? nil : Motion.settle()`
in `.animation(_:value:)` or `withAnimation`. A `nil` animation shows the final state
at once. Variants in the code:

- A shader modifier disables its effect: `isEnabled: progress > 0 && !reduceMotion`
  (`NativeShaderEffects.swift`).
- A content transition becomes `.identity` (`HeroFigure.roll`).
- A `TimelineView` pauses, and the code draws one static frame
  (`ThinkingOrb`, `ScanSweepModifier`).
- A UIKit object cannot read the SwiftUI environment. `PrivacyCover.swift` reads
  `UIAccessibility.isReduceMotionEnabled` and passes it to `PrivacyCoverPolicy`.

The code keeps the policy in a small pure function when a test needs it, for
example `NativeShaderPlan.playsFrost` and `PrivacyCoverPolicy.removalDuration`.
Haptics do not read Reduce Motion.

The repository SwiftLint rule `native_motion_literal` flags a raw duration or curve.
Read the token from `Motion` instead.
