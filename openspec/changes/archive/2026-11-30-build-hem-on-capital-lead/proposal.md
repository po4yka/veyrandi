# Proposal

## Why

The owner selected the hem as the hero mark of the Capital root (2026-11-28) and its form, the Sheet, on 2026-11-29. The form exists only as DEBUG code in the Lumen lab. The Capital lead shows a balance bar and a plain trend line, which are the default marks of the category and state the composition of the net worth only for the last day.

## What Changes

- The line of the net worth history becomes the hem: each monthly snapshot is one vertical with its assets above the zero line and its liabilities below it, the part between the zero line and the net worth is lit in the mood colors, and the net worth line is the edge of that light.
- The hem replaces the plain trend line in each place that shows the net worth history: the Capital lead and the net worth page of Overview. The app keeps no switch between the two marks.
- **BREAKING** The balance bar leaves the Capital lead. The rays of the last snapshot state the same two parts. The net worth page of Overview keeps its balance bar.
- The range control stays. A change of range moves each ray from its old place and scale to its new ones.
- The selection of a snapshot shows the date and its three amounts: the net worth, the assets, and the liabilities.
- A light runs along the hem from the oldest snapshot to the newest, one time in each cycle, at a speed that follows the rate of change of the net worth.
- The light behind the Capital root takes its mood from the sign of the net worth.
- The Capital lead falls back as it leaves the top of the screen, as the Overview hero does.
- The hem uses the shared hero kit: the paint, the loop clock, the band of a tilt, and the hand-off.
- The lab pages `hem` and `capital` and the lab hem code are removed. The hem math leaves the DEBUG condition.
- Not in this change: a response to a tilt or to a press on the Capital root in the app. The Capital root has no light optics responses, so the band of a tilt and the ring of a press have no source there. The hem reads the responses when a root has them.

## Capabilities

### New Capabilities

- `net-worth-hem`: the mark of the net worth history, with its geometry, its states, its selection, its motion, and its accessibility.

### Modified Capabilities

None.

## Impact

- `Sources/VeyrandiUI/DesignSystem`: new `LumenHemMath.swift`, `LumenHemScene.swift`, and `LumenHem.swift`; the files `LumenLabHem*.swift` and `LumenLabCapital.swift` are removed; the lab gallery loses two pages.
- `Sources/VeyrandiUI/Overview/NativeNetWorthHistoryChart.swift` and its readout: the plot draws the hem.
- `Sources/VeyrandiUI/Capital/NativeCapitalLead.swift` and `Destinations/CapitalRoot.swift`: no balance bar, the hand-off, and the mood of the root.
- `Sources/VeyrandiApplication/Overview/NativeNetWorthHistory.swift`: each row carries the assets and the liabilities of its snapshot.
- Tests: host tests of the hem math, snapshot images of the hem states, and a UI test of the selection.
- Documents: DESIGN.md section 5, the decision log, the Lumen elements plan, and the hem record.
- No new data access, permission, dependency, or stored format.
