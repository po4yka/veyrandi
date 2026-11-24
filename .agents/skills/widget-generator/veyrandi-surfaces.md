# Veyrandi system surfaces

Read this file before you add or change a widget, control, or Live Activity in Veyrandi.
`docs/design/spec/16-widgets.md` (DESIGN.md section 16) owns the content rules.
This file maps each surface to its rule and to the code that exists.
All surfaces are registered in `Widgets/VeyrandiWidgetBundle.swift`.
Each surface reads the snapshot that the app wrote. None of them writes financial data.

## Surface map

| Surface | Rule that owns it | Type to extend (file) | Do not |
| --- | --- | --- | --- |
| Home Screen widget (small, medium, large) | Section 16: design defaults table, figure, caption, header, content | `SurfaceWidgetView` (`Widgets/SurfaceChrome.swift`); one widget per block, for example `BudgetWidget.swift`; `SurfaceProvider` (`Widgets/SurfaceTimeline.swift`) | Calculate or invent a value. Add a text link, a second chart, or a summary sentence. |
| Accessory widget (inline, circular, rectangular) | Section 16: Lock Screen | `BudgetAccessoryView` (`Widgets/BudgetAccessories.swift`) | Show an amount, a name, or a share mark when `page.disclosure` is not `.shown`. |
| StandBy | Section 16: StandBy | `SurfaceWidgetView` (`Widgets/SurfaceChrome.swift`): the small layout. The code does not detect StandBy: a small full-color widget with no container background can be in StandBy or in CarPlay, and each surface has the same content rule | Draw a widget background. Skip the privacy mark. |
| Control | Section 16: Add entry row | `AddEntryControl` (`Widgets/AddEntryControl.swift`) | Write data. Add a second interactive surface: the first release has only the Add control. |
| Live Activity (trip) | Sections 12 and 16 for the output boundary. Section 16 has no Live Activity table; [the Live Activity proposal](veyrandi-live-activity.md) records it. | `TripLiveActivity` (`Widgets/TripLiveActivity.swift`), `TripActivityAttributes` (`Widgets/Shared/TripActivityAttributes.swift`), the host code in `App/SystemSurfaces/SystemSurfaceLiveActivity.swift` | Compute or project privacy in the extension: the app projects the content first. Request a push token. |

## Privacy on the Lock Screen and in StandBy

Owner decision (2026-11-22, section 16): a widget shows real amounts and names.
On a locked device and in hidden mode, the system mask covers the values; counts, days, and dates can stay.
This decision covers widgets only. A Live Activity keeps generic content.

Settings has no preference for detailed output.
Hidden mode and the app lock reach a widget at its next render: the system does not confirm a reload (owner decision 2026-11-24).
Hidden mode applies before the snapshot leaves the app.
A locked app shows the widget name with the lock symbol and no figure.
`privacySensitive` alone does not guarantee that content stays hidden.

How the code does it:

- `SystemSurfaceDisplay.disclosure(_:)` (`Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceDisplay.swift`) returns `.locked`, `.hidden`, or `.shown`. The rule is the same on each surface.
- `SurfacePage.isSensitive` is `disclosure == .shown`. `SurfaceWidgetView` marks the whole ready content with it (`Widgets/SurfaceChrome.swift`), so the system covers it on a locked device.
  Views also pass it to `.privacySensitive(_:)`; an inner false value must not cancel the mark of the root. Patterns: `Widgets/SurfaceParts.swift`, `Widgets/BudgetAccessories.swift`.
- Hidden mode is a snapshot fact: views read `page.isHidden` and draw a masked figure, no marks, and no pace words (`Widgets/BudgetWidget.swift`, `Widgets/AccountsWidget.swift`).
- The placeholder uses `.redacted(reason: .placeholder)` (`Widgets/SurfaceChrome.swift`).
- The widget code does not read `redactionReasons` or `isLuminanceReduced`. Both exist in the SDK (SwiftUICore). Add one only for a concrete need, and check the privacy rule first.

## Rendering modes

- Section 16: use the system widget background in both appearances, concentric corners, no gradient, and no glass drawn by the app.
  The tinted and clear looks keep the symbol and the word. The clear look draws no background of its own.
- `SurfaceWidgetView` sets `.containerBackground(for: .widget)` to `Rectangle().fill(.background)`, and to nothing for accessory families (`Widgets/SurfaceChrome.swift`).
- The hero figure and the chart ink call `.widgetAccentable()` (`Widgets/SurfaceParts.swift`, `Widgets/SurfaceCharts.swift`, `Widgets/BudgetAccessories.swift`).
- The widget code does not read `widgetRenderingMode` (`fullColor`, `accented`, `vibrant`) or `showsWidgetContainerBackground`. Section 16 asks that category colors become opacity steps in the tinted look. Before you add a branch, read the mode with `@Environment(\.widgetRenderingMode)`, and keep the symbol and the word.

## Controls

`AddEntryControl` is a `ControlWidget` with a `StaticControlConfiguration`.
Its `ControlWidgetButton` runs `OpenURLIntent(SystemSurfaceLink.add(spaceID: nil).url)`.
The label text comes from `SystemSurfaceText.current`. `.displayName` and `.description` use `LocalizedStringResource(..., table: "SystemSurfaces")`.
That table is `Widgets/Shared/SystemSurfaces.xcstrings`. Extension bundle values are in `Widgets/InfoPlist.xcstrings`.
`../ios-localization/SKILL.md` lists all catalogs.

## Live Activity

- `ActivityConfiguration(for: TripActivityAttributes.self)` has the Lock Screen banner (`TripActivityBanner`) and a `DynamicIsland`.
- The island fills `DynamicIslandExpandedRegion` `.leading` (cover), `.center` (name), `.trailing` (day of days), and `.bottom` (figure and track), plus `compactLeading`, `compactTrailing`, and `minimal`.
- Data: `SystemSurfaceTripActivityContent` has the name, day, day count, spent, planned, and `disclosure`. `TripActivityModel` shows `.shown` amounts, "Amounts are hidden", or "Open to view".
  Without the Lock Screen permission, or in hidden mode, the app projects generic content.
- At accessibility text sizes the figure and caption stay and the track drops.
- Life cycle: the app starts the activity only in the foreground, updates it with `staleDate` at the next midnight, and ends it with `.end(nil, dismissalPolicy: .immediate)` when activities are off, no trip is current, or the trip or the space changes (`App/SystemSurfaces/SystemSurfaceLiveActivity.swift`).

## Charts in widgets

- `Widgets/SurfaceCharts.swift` draws with `Shape` and `Path` (`SurfaceWeekColumns`, `SurfaceShareStrip`, `SurfaceLine`). It does not import Swift Charts.
- A widget has no gesture and no selection API. Do not add one.
- Section 16 chart rules: no axis, no rule, and no label inside the plot; round caps on lines; a fill under a line at 8 percent of the ink; the status line carries the amount ahead of or behind the pace.
- `plotted` converts an amount to a chart coordinate only. Text uses the exact amount.
- Chart technique: `../ios-charts/SKILL.md`.

## Motion

Section 16: the system transitions only. A widget re-renders with its snapshot and has no digit roll.
`Widgets/` has no `animation` or `transition` call.
`SurfaceProvider` adds an entry at each of the next two local midnights, so the system changes the day count between entries.
Do not add a custom animation. For the app motion rules see DESIGN.md section 10 and `../ios-motion-design/SKILL.md`.

## Relevance (option, not a requirement)

SDK 27.2, `WidgetKit.swiftinterface`:

- `relevance() async -> WidgetRelevance<...>` on timeline providers: iOS 18.0. `WidgetRelevance`, `WidgetRelevanceGroup`, and `WidgetRelevanceAttribute`: iOS 18.0.
- `levelOfDetail` (`LevelOfDetail.default`, `.simplified`) in `EnvironmentValues`: iOS 26.0.
- `RelevanceConfiguration`: watchOS 26.0 only. It is unavailable on iOS. Do not use it.

A Veyrandi widget could use `relevance()` to rank the Upcoming or Trip widget in a Smart Stack near a due date or trip day.
Section 16 lists Smart Stack suggestions as not in the first release, so each use needs its own specification.

## Find the current state

Run these commands when a table row looks stale. The third command finds no match today: that means the widget code does not use those names.

```sh
rg -n "ActivityConfiguration|ControlWidget|AppIntentTimelineProvider|: Widget " Widgets
rg -n "privacySensitive|widgetAccentable|containerBackground|showsWidgetContainerBackground" Widgets
rg -n "widgetRenderingMode|redactionReasons|isLuminanceReduced|levelOfDetail|relevance\(" Widgets
rg -n "Activity\.request|\.end\(nil|staleDate" App/SystemSurfaces
rg -n "table: \"SystemSurfaces\"" Widgets
rg -n "^- Lock Screen|^- StandBy|^- Privacy|^- Motion" docs/design/spec/16-widgets.md
```
