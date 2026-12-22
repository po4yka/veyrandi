---
name: ios-charts
description: Implement and review Veyrandi charts in SwiftUI with Swift Charts and custom shapes, following the chart language of DESIGN.md sections 4 and 5. Use when a change adds or changes a chart, a compact chart tile, a share strip, a budget bar, a ring, or a chart selection or readout.
---

# Veyrandi charts

DESIGN.md section 5 owns the chart language, and section 4 owns the dashboard
blocks and the compact tiles. Feature documents, for example
`docs/features/planning/f-048-charts-heatmaps-money-flow.md`, own the scope of
each report. This skill turns those decisions into native code and checks. It
does not make chart decisions. When a chart needs a form, color, or behavior that
DESIGN.md does not state, stop and ask the owner.

## Current state

List the chart types with
`rg --files Sources/VeyrandiUI Widgets | rg -i 'chart|plot|stream|radial'`.
`Sources/VeyrandiUI/Charts/` holds the shared kit: `NativeChartGeometry` (axis steps,
line runs), `NativeShareTrack` with `NativePlannedStripes`, and `NativeTrendLineChart` (the
trend-line rule). `NativeChartStyle` is in `Sources/VeyrandiPresentation/Charts/` and
`NativeChartReadout` in `Sources/VeyrandiUI/Amounts/`. `Colors.xcassets`
holds the chart ink and neutral per palette, the status colors, and the category colors.
Reuse the kit and `OverviewColors` before you add a helper. The native views that already
draw each decided form are listed in
[chart forms](references/chart-forms.md#native-references).
Add a chart, a color set, or a helper only in the change that uses it.

## Choose the native form

| Form in DESIGN.md | Native form | Details |
| --- | --- | --- |
| Over time: daily expense columns, average rule, income dots, future stubs, clipped largest day, readout | Swift Charts `BarMark`, `RuleMark`, `PointMark` | [Over time](references/chart-forms.md#over-time) |
| Columns of a neutral measure on tracks (Week tile, Net worth months) | Two `BarMark`s per period: track, then value | [Tracks](references/chart-forms.md#columns-on-tracks) |
| Trend line: earlier periods neutral, current period tint | `LineMark` with two series that share the boundary point | [Trend line](references/chart-forms.md#trend-and-step-lines) |
| Budget pace chart, price history | Step `LineMark`, `RuleMark` for the limit and today, dashed planned steps | [Step lines](references/chart-forms.md#trend-and-step-lines) |
| Period comparison | Cumulative `LineMark` series on one day-of-month axis | [Step lines](references/chart-forms.md#trend-and-step-lines) |
| Top spending ring | `SectorMark` with an inner radius | [Rings](references/chart-forms.md#rings) |
| Progress ring (goal, single measure) | SwiftUI `Circle().trim` with round caps and the gap rule | [Rings](references/chart-forms.md#rings) |
| Category share strip, neutral share strip, envelope and budget bars | SwiftUI shapes in one row; no axis, no Swift Charts | [Strips and bars](references/chart-forms.md#strips-and-bars) |
| Flow (pooled income to categories and Difference) | Custom SwiftUI view (`Path` bands) with its own accessible node order | [Custom charts](references/chart-forms.md#custom-charts) |
| 12-month subscription plan (radial plot) | Custom SwiftUI view; Swift Charts has no polar scale | [Custom charts](references/chart-forms.md#custom-charts) |
| Subscription cost views: charge stream, months by type, renewal calendar, what-if | `BarMark` ranges and stacks, `PointMark`, a `Grid` for the calendar | [Cost views](references/chart-forms.md#subscription-cost-views) |

Use Swift Charts when the chart has a scale, an axis, or a selection. Use plain
SwiftUI shapes for a one-row strip or bar, and a custom view for a form that
Swift Charts cannot draw.

A chart stays on the veil. A gap between marks is transparent; do not fill it with
a surface color. Calculate the category tile mix and the track contrast from the
opaque card color, not from the translucent veil. The day-tile disc has an ordinary
rim, a thin line in the tint or the neutral color, and no glass (owner decisions
2026-11-22; [DESIGN.md section 9](../../../docs/design/spec/09-visual-system.md#surfaces-glass-and-light),
section 5).

Native types that exist for a form: the daily columns (`NativeOverviewDailyChart`), flow
(`NativeOverviewFlowChart`), the trend line (`NativeTrendLineChart`), the net worth
history (`NativeNetWorthHistoryChart`), the budget pace chart (`NativeBudgetPaceChart`), the
12-month radial plan (`NativeRadialPlanChart`), and the charge stream (`NativeChargeStream`). For any
other form in the table, no type is confirmed: run the command above before you add one.

## Rules for every chart

- **Exact values stay in the domain.** A projection turns domain values
  (`Money`, `ExactDecimal`) into chart rows: the plotted value as `Decimal`
  (`ExactDecimal.decimalValue`), the selection key, the color role, and the shown
  and spoken text. `Decimal` is `Plottable`; Swift Charts converts it to `Double`
  for geometry only. When a shape or share needs a `Double`, get it from
  `NativeChartValue`, the one UI adapter that converts. Never format a chart
  label from a `Double`.
- **Text comes from the amount formatter.** Readouts, annotations, axis amounts,
  and accessibility values use the formatter of
  [ios-amount-display](../ios-amount-display/SKILL.md). Axis labels, count phrases,
  and readout copy follow [ios-localization](../ios-localization/SKILL.md). Percents follow the
  precision decision in DESIGN.md section 4; the projection computes shares that
  add up to 100% with the largest remainder.
- **Colors are roles.** Ink, neutral, track, positive, negative, warning, and category
  colors are asset colors. Their values come from the token source,
  `docs/design/color-tokens.json` (light, dark, and both Increase Contrast columns);
  never copy a hex value into a view. Ink and neutral are palette-tinted, and the
  track is ink at low alpha (8 % light, 14 % dark). Add each color
  set with a `SOURCES` row in `tools/tests/test_color_asset_parity.py`. Do not use
  `.primary`, `.secondary`, or a system fill as a stand-in for a token. The palette
  tint (`.tint`) marks only what DESIGN.md sections 1, 5, and 9 allow in charts: the
  current period of a trend line, the current period of a period comparison, and the
  controls. The price-change mark of the charge stream is chart ink with an arrow
  symbol and the new price as text, not the tint (owner decision 2026-10-14). Tint alone is a weak cue
  in a muted palette: the current period of a trend line also gets a heavier stroke
  and an end dot. `currentLineWidth`, `earlierLineWidth`, and `endDotDiameter` in
  `NativeChartStyle` own the widths.
- **Surface.** A chart sits on the veil (`lumenCard`) or on the open page, with no
  plot background, material, or glass of its own
  ([DESIGN.md section 9](../../../docs/design/spec/09-visual-system.md#surfaces-glass-and-light);
  the [surface modifiers](../ios-build-test/references/native-ui-quality.md#controls-and-materials)).
  The veil is translucent, so check the ink, the neutral, and most of all the
  low-alpha track on it in the Simulator, in light and dark appearance. The chart
  fills and the tile wash of the
  [Lumen foundation](../../../docs/design/overview-visual-foundation.md) belong to
  the design system only.
- **Hidden amounts.** Read the `amountsHidden` environment value. Tracks stay;
  marks, rules, guides, annotations, readout values, and spoken values hide, as
  DESIGN.md sections 4 and 5 state for each form. Section 12 also hides direction
  words, the sign of a difference, and a chart part that shows for one sign only,
  such as a Difference node that shows only when positive.
- **States.** Empty, insufficient data, partial, and unavailable are different
  states with their own text. A valid zero draws the track only; a missing value
  draws a dashed empty track (DESIGN.md section 5). A ring or round-capped bar hides
  a part that is shorter than its cap.
- **Accessibility.** Each chart has a title, a text summary, and a list or table
  equivalent. Use the chart descriptor and mark labels in
  [ios-accessibility](../ios-accessibility/references/swiftui-patterns.md#charts).
  Decorative tracks are hidden from VoiceOver.
- **Motion.** Plan chart entry, mode changes, and selection with
  [ios-motion-design](../ios-motion-design/SKILL.md) and the DESIGN.md section 10
  table. Reduce Motion shows the final chart at once.
- **Adaptive width.** Charts fill the available width; do not fix a column width.
  Check the affected width at the normal and one larger text size; add the iPad regular
  width when the chart shows there ([ipados-adaptive](../ipados-adaptive/SKILL.md)). At larger text sizes, the
  readout and the list equivalent wrap; the plot does not shrink below legibility.

Interaction, axes, performance, and tests are in
[interaction and checks](references/interaction-and-checks.md).

## Procedure

1. Read the DESIGN.md text for the form, the feature document, and the spec
   requirement. List the states, the selection behavior, and the hidden mode.
2. Write the projection. Select its coverage under
   [docs/testing.md](../../../docs/testing.md#test-value): plotted values, the scale
   cap, averages, shares, selection parts, and the text of each row. Check the
   expected values by hand, not from a preview fixture.
3. Build the view from the projection. Keep the domain out of the view body.
4. Add accessibility, hidden mode, and motion. Inspect the chart in a preview at
   the states of step 1, then in the Simulator.
5. Run the checks that [docs/testing.md](../../../docs/testing.md) selects for the
   boundary. Record snapshot candidates only for stable charts, and inspect them.

## Sources

DESIGN.md sections 4, 5, 9, 10, and 11, [chart recipes](../../../docs/design/chart-recipes.md), and the
Swift Charts interface of the iOS 27.0 SDK in Xcode 27.0. The snippets in the
references typecheck for iOS Simulator targets with the project Swift settings. The
iOS floor is 27.0, so the touch-only scrub needs no `#available`.
