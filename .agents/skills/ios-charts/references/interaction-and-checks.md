# Interaction and checks

The complete versions of the snippets typecheck for iOS 26.0 and iOS 27.0
Simulator targets against the Xcode 27.0 SDK, with the project Swift settings
(Swift 6 mode, warnings as errors, upcoming features). Typechecking does not prove gesture
behavior: check selection, scrub, and hover in the Simulator and with a pointer on
iPad.

## Selection

DESIGN.md section 5 states the selection behavior of each chart: a quiet neutral
band by default, and the Over time exception (dim, guide, category split). On a
screen that shows the light, the selection follows the
[Lumen foundation](../../../../docs/design/overview-visual-foundation.md): the
selected day of Over time is in the tint, and a selected strip segment grows and
glows (owner decision 2026-11-22). A selected value on a line chart shows the
glass marker `NativeChartValueMarker` on the line, with a dotted guide to the
baseline, in a chart overlay; Over time keeps the scrub lens (owner decision
2026-11-23, DESIGN.md section 10, Chart scrub). List
rows make the same selection. A selected mark reveals its value and its records,
and visible actions (Show operations, Clear selection) do what gestures do.

- Use `.chartXSelection(value:)` with a binding that normalizes the raw value:
  the setter receives the date under the finger, so convert it with the person's
  calendar (`startOfDay(for:)`) before you compare it with a row. The setter also
  ignores values that cannot be selected, such as days after today
  ([Over time](chart-forms.md#over-time)).
- **Unverified:** the selection value can return to `nil` when the touch ends,
  and a custom `chartGesture` can change the default selection gesture. A lasting
  tap selection, and a second tap that clears it, are not proven by these
  snippets. Confirm the behavior in the Simulator before you rely on it, and give
  the person the visible Clear selection action in any case. A custom chart, such
  as the radial plan, owns its own tap logic.
- Keep the selection in view state, not in the domain. A period step or a mode
  change clears it unless DESIGN.md says otherwise.

**Scrub inside a scroll view.** DESIGN.md gates the drag with a touch and hold when
it competes with the scroll view. `chartGesture` (iOS 17) attaches a custom gesture
that can drive the selection through `ChartProxy.selectXValue(at:)`. Apple's page
for it gives no description, so confirm in the Simulator how it interacts with the
default selection gesture of `chartXSelection`:

```swift
.chartGesture { proxy in
    LongPressGesture(minimumDuration: 0.3)
        .sequenced(before: DragGesture(minimumDistance: 0))
        .onChanged { value in
            if case .second(true, let drag?) = value {
                proxy.selectXValue(at: drag.location.x)
            }
        }
}
.chartXSelection(value: $selection)
```

Check on a device or the Simulator that a plain tap still selects and that the
page still scrolls. The hold duration is a design value: take it from the motion
plan, not from this snippet.

On iOS 27, `LongPressGesture` and `DragGesture` take `inputKinds:`. Use
`.directTouch` so that the scrub does not compete with pointer hover on iPad.
Attach it in an `if #available(iOS 27, *)` branch; keep the gesture above for
iOS 26:

```swift
@available(iOS 27, *)
@MainActor
func touchScrub(_ proxy: ChartProxy) -> some Gesture {
    LongPressGesture(minimumDuration: 0.3, inputKinds: .directTouch)
        .sequenced(before: DragGesture(minimumDistance: 0, inputKinds: .directTouch))
        .onChanged { value in
            if case .second(true, let drag?) = value {
                proxy.selectXValue(at: drag.location.x)
            }
        }
}
```

**Pointer hover on iPad.** A hover previews a day without a selection, and leaving
the plot restores the previous state:

```swift
.chartOverlay { proxy in
    GeometryReader { geometry in
        Rectangle().fill(.clear).contentShape(.rect)
            .onContinuousHover { phase in
                switch phase {
                case .active(let location):
                    guard let frame = proxy.plotFrame else { return }
                    hovered = proxy.value(atX: location.x - geometry[frame].origin.x, as: Date.self)
                        .map { calendar.startOfDay(for: $0) }
                case .ended:
                    hovered = nil
                }
            }
    }
}
```

Like the selection, the hover value is a raw date: normalize it to the day. An
overlay that covers the plot can take taps from the chart. Check that tap selection
still works with the overlay in place.

## Readouts and annotations

- The readout above a chart is a SwiftUI view that reads the projection and the
  selection. It is the first thing VoiceOver reads for the chart.
- Use `.annotation` only for text that belongs to a mark: the "avg" capsule, the
  amount of a clipped column, a difference label at today.
- Every amount is text from the amount formatter; every planned value keeps the
  word Planned or Estimate.
- Axis labels, count phrases, and readout copy are localized strings: follow
  [ios-localization](../../ios-localization/SKILL.md).

## Axes

- Use `AxisMarks(values:)` with the values that DESIGN.md names, for example the
  first day, each week start of the person's setting, and today on Over time. Do
  not rely on automatic ticks for a decided axis.
- Format dates with the person's locale and calendar; the week start comes from the
  setting, not from the device default.
- Hide an axis that the form does not show (`.chartYAxis(.hidden)` on tiles).

## Scrolling and ranges

DESIGN.md uses period steppers, range controls, and Show as list, not scrolling
plots. Do not add `chartScrollableAxes` unless a decision asks for a scrolling
chart. A range control offers only covered ranges and All (net worth history).

## Performance

- Compute the projection off the main actor when it reads many records, and pass
  a value array to the view. Do not filter or sum records in `body`.
- Keep stable identities for rows, so a selection or a hidden-mode change does
  not rebuild every mark.
- A month of days is small. For a long history with hundreds of marks, use the
  vectorized plots (`BarPlot`, `LinePlot`, iOS 18) and measure with
  [ios-performance](../../ios-performance/SKILL.md) before you optimize further.

## Tests and evidence

- **Projection tests** (Swift Testing, in a package test target, as
  `Tests/VeyrandiCardTests` does for the summary card): plotted values, the scale
  cap, averages, shares that add up to 100%, the parts of a selection, hidden
  mode, empty and partial states, Russian text, and the boundary between earlier
  and current periods. Calculate expected values independently.
- **Snapshots**: record candidates only for stable charts, in the profiles of
  [docs/testing.md](../../../../docs/testing.md), and inspect each one. Cover light,
  dark, hidden mode, and one accessibility text size.
- **UI tests**: add the chart screen to the accessibility audit
  ([ios-accessibility](../../ios-accessibility/references/swiftui-patterns.md#automated-audit)).
  On an iOS 27 Simulator, `XCUIDevice.shared.voiceOverService` can move VoiceOver
  through the summary and the marks and return the spoken text; use it inside
  `if #available(iOS 27, *)`.
- **Manual**: VoiceOver reading of the summary and the marks, the audio graph,
  Reduce Motion, and selection with touch and with a pointer. A screenshot does not
  prove these.
