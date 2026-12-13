# 0014. Decisions in Charts

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiUI: Accessibility

- The readout is a SwiftUI view and not a chart annotation. It is the first thing VoiceOver reads for the chart. (`Sources/VeyrandiUI/Overview/NativeChartReadout.swift`)

### VeyrandiUI: Chart accessibility

- The boundary point of the current segment is in both series. The earlier series speaks it, so the current series does not speak it twice. (`Sources/VeyrandiUI/Charts/NativeTrendLineChart.swift`)
- NativeTrendDescriptor counts days from the first point on the x axis. Each spoken value is the formatter text of the exact amount, never the Double. A missing value breaks the audio series, so one series is published for each run. (`Sources/VeyrandiUI/Charts/NativeTrendLineChart.swift`)

### VeyrandiUI: Chart axis

- axisStep returns at least minimum, one whole unit by default, so amount labels stay whole units. (`Sources/VeyrandiUI/Charts/NativeChartGeometry.swift`)
- A plot that must show its zero line passes includeZero. The domain then spans zero (DESIGN.md section 5, zero line rule). (`Sources/VeyrandiUI/Charts/NativeChartGeometry.swift`)

### VeyrandiUI: Chart data

- A missing value breaks a line into separate runs. An incomplete snapshot breaks the line, and no change is inferred across it (DESIGN.md section 5). (`Sources/VeyrandiUI/Charts/NativeChartGeometry.swift`)

### VeyrandiUI: Chart numbers

- NativeChartGeometry holds renderer-only numbers. Financial text keeps its own exact formatting, and a Double here never becomes a shown or spoken amount. (`Sources/VeyrandiUI/Charts/NativeChartGeometry.swift`)

### VeyrandiUI: Chart performance

- The stripe paint renders in the chart appearance, because an asset color resolves per appearance. It is cached per color, scheme, and display scale, so a chart body does not render the tile again. (`Sources/VeyrandiUI/Charts/NativeShareTrack.swift`)

### VeyrandiUI: Chart selection

- nearest picks the point nearest to the target, and the earlier point wins a tie. A point without a position, or with a position that is not finite, is never chosen. (`Sources/VeyrandiUI/Charts/NativeChartGeometry.swift`)

### VeyrandiUI: Hidden mode

- Hidden amounts draw the empty share track. A missing value draws a dashed empty track, and a valid zero draws the plain track. A fill shorter than its round cap stays hidden. (`Sources/VeyrandiUI/Charts/NativeShareTrack.swift`)

### VeyrandiUI: Previews

- A hosted snapshot draws no glass. Check the marker states in the canvas or on the Simulator. (`Sources/VeyrandiUI/Charts/NativeTrendLineChart+Previews.swift`)
- A preview cannot set Reduce Motion. Turn it on for the canvas device or the Simulator. (`Sources/VeyrandiUI/Charts/NativeTrendLineChart+Previews.swift`)

### VeyrandiUI: Privacy mode

- Hidden amounts keep three fixed gridlines in NativeTrendLineChart. The spacing then does not describe the data. (`Sources/VeyrandiUI/Charts/NativeTrendLineChart.swift`)

### VeyrandiUI: Trend chart

- In NativeTrendPoint, `value` is geometry only and `spoken` is the formatter text of the exact amount. A nil value is a missing snapshot. It breaks the line, and the chart infers no change across it. (`Sources/VeyrandiUI/Charts/NativeTrendLineChart.swift`)
- The selection setter of NativeTrendLineChart only assigns. A scrub writes many values, and several writes that map to one point must not flip the selection. Hidden amounts ignore the selection. (`Sources/VeyrandiUI/Charts/NativeTrendLineChart.swift`)
- The marker overlay fills its container, so the scale transition anchors at the marker position to keep it in place. (`Sources/VeyrandiUI/Charts/NativeTrendLineChart.swift`)
