# Chart forms

Each section maps one decided form to native code. DESIGN.md states the form; the
section names the DESIGN.md text it implements and does not change it. The
snippets are fragments; their complete versions typecheck for iOS 26.0 and iOS
27.0 Simulator targets against the Xcode 27.0 SDK, with the project Swift
settings (Swift 6 mode, warnings as errors, upcoming features). They are shapes of the
code, not finished views: the names
`DayColumn`, `ChartPalette`, and the other row types stand for the projection of
the change.

```swift
/// Asset colors from Colors.xcassets; each has a SOURCES row in the parity test.
/// Values come from docs/design/color-tokens.json: ink and neutral are palette-tinted,
/// and the track is ink at 8 % (light) or 14 % (dark) alpha.
struct ChartPalette: Sendable {
    let ink: Color
    let track: Color
    let positive: Color
    let neutral: Color
}
```

## Over time

DESIGN.md section 5, owner decisions of 2026-10-11 (columns, interaction, and
motion). The projection supplies one row per day of the period:

```swift
struct DayColumn: Identifiable, Sendable {
    let id: Date            // the start of the day in the person's calendar
    let expense: Decimal    // exact total of the day
    let plotted: Decimal    // the value drawn: capped at the scale top for a clipped day
    let isClipped: Bool     // the largest day above twice the next largest
    let hasIncome: Bool
    let isFuture: Bool      // after today: a short track stub, not selectable
    let parts: [DayPart]    // categories of the day, largest first, for the selection split
    let spoken: String      // from the amount formatter
}
```

```swift
Chart {
    ForEach(columns) { column in
        if column.isFuture {
            BarMark(x: .value("Day", column.id, unit: .day),
                    yStart: .value("Expense", 0), yEnd: .value("Expense", stub))
                .foregroundStyle(palette.track)
                .accessibilityHidden(true)
        } else if !hidden {
            if column.id == selection {
                ForEach(column.parts) { part in
                    BarMark(x: .value("Day", column.id, unit: .day), y: .value("Expense", part.amount))
                        .foregroundStyle(part.color)
                }
            } else {
                BarMark(x: .value("Day", column.id, unit: .day), y: .value("Expense", column.plotted))
                    .foregroundStyle(palette.ink)
                    .opacity(selection == nil ? 1 : 0.35)
                    .clipShape(Capsule())
                    .accessibilityLabel(Text(column.id, format: .dateTime.day().month()))
                    .accessibilityValue(Text(column.spoken))
            }
            if column.hasIncome {
                PointMark(x: .value("Day", column.id, unit: .day), y: .value("Expense", 0))
                    .foregroundStyle(palette.positive)
                    .offset(y: 8)
            }
        }
    }
    if !hidden {
        RuleMark(y: .value("Average", average))
            .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
            .annotation(position: .leading, alignment: .center) { Text("avg") }
    }
    if let selection, !hidden {
        RuleMark(x: .value("Day", selection, unit: .day))
            .foregroundStyle(palette.neutral)
    }
}
.chartXSelection(value: daySelection)
.chartXAxis {
    AxisMarks(values: axisDays) { _ in
        AxisValueLabel(format: .dateTime.day())
    }
}
```

`chartXSelection` reports the raw date under the finger, not the start of a day.
Normalize it in a binding with the person's calendar before you compare it with a
column:

```swift
private var daySelection: Binding<Date?> {
    Binding(
        get: { selection },
        set: { raw in
            // Unverified: the value can become nil when the touch ends. Confirm in the
            // Simulator before you decide how a selection stays or clears.
            guard let raw else { return }
            let day = calendar.startOfDay(for: raw)
            if columns.contains(where: { $0.id == day && !$0.isFuture }) { selection = day }
        })
}
```

The visible Clear selection action sets the selection to `nil`.

Notes:

- **Scale cap.** The projection decides the scale top (the next largest day when
  the largest is more than twice it) and sets `plotted` and `isClipped`. Set the
  domain with `.chartYScale(domain:)`, and draw the break and the amount of the
  clipped day as an annotation of its mark. The rule belongs in the projection
  tests, not in the view.
- **Average.** "Per covered day" is a domain definition. Calculate it in the
  projection with exact values.
- **Selection split.** Stacked `BarMark`s at one x value stack by default. The
  small surface gaps between parts and the dimming value need a render check
  against the mockup.
- **Income dots** sit under the baseline with an offset. Check in a render that
  the plot area does not clip them.
- **Future days** cannot be selected: the binding setter ignores them.
- **Hidden mode** hides the marks, the average, the guide, and the readout values;
  the future stubs stay.
- **Readout.** The readout is a SwiftUI view above the chart, not a chart
  annotation. At rest it shows the daily average; with a selection it shows the
  day. Its parts carry the mark colors, so the chart needs no legend.

## Columns on tracks

DESIGN.md section 5, "charts are neutral first", and section 4 (Week tile). Each
column has its own track from the baseline to the top of the plot.

```swift
Chart(days, id: \.day) { item in
    BarMark(x: .value("Day", item.day, unit: .day),
            yStart: .value("Expense", 0), yEnd: .value("Expense", scaleTop))
        .foregroundStyle(palette.track)
        .accessibilityHidden(true)
    BarMark(x: .value("Day", item.day, unit: .day), y: .value("Expense", item.expense))
        .foregroundStyle(palette.ink)
}
.chartYScale(domain: 0...scaleTop)
.chartYAxis(.hidden)
```

A column chart with a negative period (for example the monthly change of net
worth) draws one zero line: gains rise from it and losses hang below it. Use a
symmetric domain from the projection and a `RuleMark(y: 0)`. Days after today on
the Week tile are tracks only. In hidden mode, keep the tracks and remove the value
marks.

## Trend and step lines

**Trend line** (DESIGN.md section 5): two solid lines meet at the start of the
current period. Put the boundary point in both series.

```swift
Chart(points) { point in
    LineMark(x: .value("Date", point.id), y: .value("Net worth", point.value),
             series: .value("Segment", point.segment))
        .foregroundStyle(point.segment == "current" ? AnyShapeStyle(.tint) : AnyShapeStyle(palette.neutral))
        .lineStyle(StrokeStyle(lineWidth: point.segment == "current" ? 2.5 : 2))
    if point.id == lastPoint.id {
        PointMark(x: .value("Date", point.id), y: .value("Net worth", point.value))
            .foregroundStyle(.tint)
            .symbolSize(40)
    }
}
```

The current period keeps a heavier stroke and an end dot, because a muted tint is a
weak color cue and Graphite has no hue (DESIGN.md section 9, D9). The dot sits on the
last point of the current series.

An incomplete net worth snapshot breaks the line: start a new series after the
gap. Below three snapshots, show the two-point comparison instead (DESIGN.md
section 5, Planning and Capital screens).

**Budget pace chart and price history**: step lines, a limit rule, a today rule,
and dashed planned steps after today.

```swift
Chart {
    ForEach(points) { point in
        LineMark(x: .value("Day", point.id), y: .value("Spent", point.spent),
                 series: .value("Series", point.planned ? "Planned" : "Recorded"))
            .interpolationMethod(.stepEnd)
            .lineStyle(point.planned ? StrokeStyle(lineWidth: 2, dash: [4, 3]) : StrokeStyle(lineWidth: 2))
    }
    ForEach(evenPace, id: \.day) { item in
        LineMark(x: .value("Day", item.day), y: .value("Spent", item.value),
                 series: .value("Series", "Even pace"))
            .foregroundStyle(palette.neutral)
    }
    RuleMark(y: .value("Limit", limit))
    RuleMark(x: .value("Today", today))
}
```

The even-pace basis is a domain definition that DESIGN.md says must exist before
implementation. The chart does not extrapolate.

**Period comparison**: one cumulative `LineMark` series for each period on a
day-of-month axis. The earlier period is thin and neutral; the current period is
tint up to today, with a difference label at today.

## Rings

**Top spending ring** (DESIGN.md section 4: an exception to the section 5
defaults; the accessible label lists every category):

```swift
Chart(slices) { slice in
    SectorMark(angle: .value("Amount", slice.amount), innerRadius: .ratio(0.72), angularInset: 1.5)
        .cornerRadius(2)
        .foregroundStyle(slice.color)
}
```

**Progress ring** (goal and other single measures): a ring below its target keeps
a gap of at least two stroke widths, so one stroke width of track shows between
the round caps. Only a reached target closes the ring. A part smaller than its cap
stays hidden.

```swift
GeometryReader { geometry in
    let circumference = Double.pi * Double(min(geometry.size.width, geometry.size.height) - lineWidth)
    let gap = 2 * Double(lineWidth) / circumference
    let shown = fraction >= 1 ? 1 : min(fraction, 1 - gap)
    // A part shorter than its round cap stays hidden.
    let visible = shown * circumference >= Double(lineWidth)
    ZStack {
        Circle().stroke(palette.track, lineWidth: lineWidth)
        if visible {
            Circle().trim(from: 0, to: shown)
                .stroke(palette.ink, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }
    .padding(lineWidth / 2)
}
```

`fraction` is for drawing only. The shown and spoken percent comes from the exact
projection.

## Strips and bars

A share strip and an envelope bar have no axis and no selection inside the bar, so
build them from SwiftUI shapes, not Swift Charts.

- **Category share strip**: one row of solid category segments in rank order, with
  small gaps and rounded ends on the whole strip (clip the row with a `Capsule`).
  The projection gives each segment its exact share; the view divides the width.
  The rows below are the legend and the accessible equivalent. The strip does not
  show in hidden mode, with an incomplete total, or with a negative category net
  amount; a caption gives the reason.
- **Neutral share strip** (asset mix): ink strengths by rank that keep 3:1 against
  the surface. Define the strengths as asset colors with tokens.
- **Envelope and budget bars**: the category color, or the ink for a total budget,
  on a neutral track, with the even-pace tick in the label color at the passed
  share of the period. An over envelope uses the negative color with its symbol
  and the word Over, and shows no tick. Hidden mode hides the tick and the pace
  words. The root mockup `mini()` draws the overflow segment and its gap.

## Custom charts

Swift Charts has no polar scale and no flow layout. Draw these with SwiftUI
`Path` or `Canvas`:

- **Flow**: the layout rules of DESIGN.md section 5 (pooled Income node, category
  nodes, Difference and shortfall nodes, rows as tall as their label or node). A
  custom flow chart needs its own accessible node order and relationships: make
  each node an accessibility element with its value, in reading order.
- **12-month subscription plan**: a radial plot with spokes, three hairline rings,
  the planned stripes over a faint ink base, and spoke labels that are buttons.
  Each spoke label is the accessible element with its month or subscription and
  amount; the rows below stay the list equivalent.

Give a custom chart `accessibilityChartDescriptor` (a SwiftUI view modifier), so
VoiceOver users can use the audio graph.

## Subscription cost views

DESIGN.md section 5, owner decision of 2026-10-11 (subscription review and cost
views):

- **Charge stream**: one row per subscription. Use
  `BarMark(xStart:xEnd:y:)` for the striped span and `PointMark` for the charges,
  with the subscription name on the y axis. A price change is a `PointMark` in the
  chart ink with an `arrow.up` or `arrow.down` symbol and the new price as an
  annotation, not a tint mark (DESIGN.md section 5, owner decision 2026-10-14).
- **Months by type**: stacked `BarMark`s with ink strengths by rank; the rows are
  the legend.
- **Renewal calendar**: 12 month tiles in a SwiftUI `Grid`, not a chart.
- **What-if result bar**: outlined because it is not a plan. `BarMark` has no
  outline modifier in the iOS 27 SDK interface; draw the outline with a SwiftUI
  shape in an overlay, or decide another form with the owner.

Hidden mode hides these views and keeps the names.

## Planned and estimated parts

One striped pattern at 135 degrees in the series color for planned and estimated
bars and areas, and a dashed line after a today divider (DESIGN.md section 5). The
pattern is one geometry, but each series color needs its own stripe style: an
asset image cannot follow the color. One way is to render a tile for each color
and appearance and use it as `ImagePaint`:

```swift
struct StripeTile: View {
    let color: Color
    var body: some View {
        Canvas { context, size in
            var path = Path()
            for offset in stride(from: -size.width, through: size.width, by: size.width / 2) {
                path.move(to: CGPoint(x: offset, y: size.height))
                path.addLine(to: CGPoint(x: offset + size.width, y: 0))
            }
            context.stroke(path, with: .color(color), lineWidth: 1.5)
        }
        .frame(width: 8, height: 8)
    }
}

@MainActor
func stripes(_ color: Color, scale: CGFloat) -> ImagePaint? {
    let renderer = ImageRenderer(content: StripeTile(color: color))
    renderer.scale = scale
    return renderer.uiImage.map { ImagePaint(image: Image(uiImage: $0), scale: 1 / scale) }
}
```

Render the tile in the appearance of the chart (an asset color resolves per
appearance), cache it for each color, and compare the angle and spacing with the
mockup in a render. A Metal shader is another option; choose one in the first
change that draws planned values.

Each planned value keeps the word Planned or Estimate in its text.

## Mockup references

Find these with `mockup-map.py --find NAME` (see
[render check](../../ios-html-mockup/references/render-check.md#read-a-large-mockup)):

- `docs/design/mockups/root-screens.html`: `cashChart` (Over time), `flowChart`,
  `paceChart`, `mini` (envelope bar), `categoryBreakdown` (strip and rows),
  `netWorthChart`, the Overview tile functions `ovWeekTile`, `ovSpendingTile`,
  `ovAssetsTile`, `ovGoalTile`, `ovLiabilitiesTile`, `ovGrowthTile`, and the
  subscription views `scChart`, `scRadar`, `svCalendar`, `svStream`, `svByType`,
  `svCompare`, `svWhatIf`.
- `docs/design/index.html`: the chart gallery (`GAL_FIXTURE` and the gallery
  tiles). `tools/tests/test_design_index_charts.py` keeps its facts equal to the
  root fixture.
