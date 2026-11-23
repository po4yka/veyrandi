# SwiftUI accessibility patterns

Use these patterns for the checks in the [validation matrix](../SKILL.md#validation-matrix).
Each snippet typechecks for iOS 26.0 and iOS 27.0 Simulator targets with the Xcode 27.0 SDK and
the project Swift settings (Swift 6 mode, warnings as errors, upcoming features); the
"System settings" snippets were typechecked for iOS 26.0 with the Xcode 27.2 SDK. Native
controls already do most of this; use a pattern only for a custom view.

## Hit region

A small glyph keeps a 44 × 44 pt hit region. Put the frame and the content shape inside the
button label, so that the whole region is the button.

```swift
Button(action: clear) {
    Image(systemName: "xmark.circle.fill")
        .imageScale(.small)
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(.rect)
}
.accessibilityLabel(Text("Remove filter"))
```

Do not enlarge the region with padding outside the button: the padding is not tappable. When
two regions would overlap, move the controls apart; do not shrink a region below the rule.

## Rows and actions

A list row is one VoiceOver element. Its label reads the title, then the amount. Each swipe
action and each context menu command is also a named accessibility action, so VoiceOver,
Voice Control, and Full Keyboard Access reach it.

```swift
HStack {
    Text(payee)
    Spacer()
    Text(shown).monospacedDigit()
}
.accessibilityElement(children: .combine)
.accessibilityValue(Text(spoken))
.accessibilityAction(named: Text("Edit"), edit)
.accessibilityAction(named: Text("Delete"), delete)
.swipeActions {
    Button("Delete", role: .destructive, action: delete)
}
```

## Amounts

The shown amount and the spoken amount are different texts. The spoken text names the currency
in full and states the sign. Build both texts from the exact `Money` value with the app
formatter (`Localizer.money(_:signed:)`); DESIGN.md owns its rules (sign, U+2212 minus,
separators, fraction length, hero figures). The formatter has no spoken form yet: add one beside
`money(_:signed:)` that applies `.presentation(.fullName)` to the same style.

```swift
Text(verbatim: text.money(amount))
    .accessibilityLabel(Text(verbatim: text.spokenMoney(amount)))
```

When amounts are hidden, the spoken text is hidden too: speak "Amount hidden", never the value
([ios-privacy](../../ios-privacy/SKILL.md)). Listen to a negative amount with VoiceOver; a
screenshot or a test of the label string does not prove what VoiceOver speaks. On iOS 27, the
VoiceOver service in a UI test can read the spoken text ([automated audit](#automated-audit)).

## Custom controls

Give a custom control the behavior of the native control that it replaces.

```swift
HStack {
    Button("Previous") { index -= 1 }
    Text(title)
    Button("Next") { index += 1 }
}
.accessibilityRepresentation {
    Stepper(title, value: $index)
}
```

For a single value that a swipe up or down changes, use `accessibilityAdjustableAction` with
`accessibilityLabel` and `accessibilityValue` on one element.

## Charts

A chart has a short label and a route to the full values (matrix row "Exact values"). Swift
Charts marks are accessible by default. A chart that summarizes the data needs a descriptor, so
that VoiceOver users can explore the series and play it as an audio graph.

```swift
Chart(days, id: \.day) { day in
    BarMark(x: .value("Day", day.day), y: .value("Expense", day.total))
}
.accessibilityChartDescriptor(SpendingDescriptor(days: days))

struct SpendingDescriptor: AXChartDescriptorRepresentable {
    // `total` drives audio and navigation; `shown` is the app formatter text of the exact amount.
    let days: [(day: Int, total: Double, shown: String)]
    func makeChartDescriptor() -> AXChartDescriptor {
        let x = AXNumericDataAxisDescriptor(title: "Day", range: 1...31, gridlinePositions: []) { "Day \(Int($0))" }
        let shownTexts = days
        let y = AXNumericDataAxisDescriptor(title: "Expense", range: 0...(days.map(\.total).max() ?? 0),
                                            gridlinePositions: []) { value in
            shownTexts.min { abs($0.total - value) < abs($1.total - value) }?.shown ?? ""
        }
        let series = AXDataSeriesDescriptor(name: "Expense", isContinuous: false,
                                            dataPoints: days.map { AXDataPoint(x: Double($0.day), y: $0.total, label: $0.shown) })
        return AXChartDescriptor(title: "Daily expense", summary: nil, xAxis: x, yAxis: y,
                                 additionalAxes: [], series: [series])
    }
}
```

The descriptor uses `Double` for audio and navigation only. Every value that VoiceOver speaks
comes from the formatter text of the exact amount, never from the `Double`
([ios-charts](../../ios-charts/SKILL.md)).

## Navigation in long content

Mark section titles with `.accessibilityAddTraits(.isHeader)`, so the headings rotor moves
between blocks. Add a custom rotor for a filter that a person needs often, for example overdue
items in an agenda.

```swift
.accessibilityRotor("Overdue") {
    ForEach(items.filter(\.overdue), id: \.id) { item in
        AccessibilityRotorEntry(item.title, id: item.id)
    }
}
```

## Focus, larger text, and input

- Move VoiceOver focus with `@AccessibilityFocusState` and `.accessibilityFocused(_:)` after a
  change that removes the focused element. Return focus to the control that opened a sheet; the
  shell does this with `ShellSheetFocusReturn` and `SheetFocusReturnModifier`.
- At an accessibility text size, change a row from horizontal to vertical with `AnyLayout`
  and `dynamicTypeSize.isAccessibilitySize`. Do not truncate an amount.
- Add `.accessibilityInputLabels` when the visible label is long or has a synonym that a person
  says to Voice Control.

## System settings

Native controls follow these settings without code. Read a setting only in a custom view.
Each environment value below exists in the iOS 27 SDK; iOS 26.0 has all of them except one that
the table marks. Find the views that read a setting with
`rg -n 'accessibilityReduceMotion|accessibilityReduceTransparency|colorSchemeContrast' Sources App Widgets`.
The design system reads Reduce Transparency and Increase Contrast for the veil and the light; a
screen does not read them for a surface. Add a read of another setting when a custom view needs it.

| Setting | How to read or support it | What the view does |
| --- | --- | --- |
| Reduce Motion | `@Environment(\.accessibilityReduceMotion)` | Shows the final state with no decorative movement ([ios-motion-design](../../ios-motion-design/SKILL.md); its `references/native-crosswalk.md` maps the motion to native APIs) |
| Prefer Cross-Fade Transitions | `@Environment(\.accessibilityPrefersCrossFadeTransitions)`; iOS 26.4, so gate it with `#available(iOS 26.4, *)` | A custom transition that moves or zooms becomes a cross-fade |
| Dim Flashing Lights | `@Environment(\.accessibilityDimFlashingLights)` | A flash or a strobe becomes a steady state |
| Reduce Transparency | `@Environment(\.accessibilityReduceTransparency)` | The design system makes the veil opaque and the aurora weaker; system glass follows the system (rule below) |
| Increase Contrast | `@Environment(\.colorSchemeContrast)`, value `.increased` | Uses the Increase Contrast token value ([color contrast](../SKILL.md#color-contrast)) |
| Differentiate Without Color | `@Environment(\.accessibilityDifferentiateWithoutColor)` | Adds a symbol, a word, or a shape to each color-only state |
| Button Shapes | `@Environment(\.accessibilityShowBorders)` (back-deployed; the earlier name `accessibilityShowButtonShapes` is marked for deprecation) | A text action keeps its capsule or underline |
| Bold Text | `@Environment(\.legibilityWeight)`, value `.bold` | Uses a heavier weight in a custom font; the layout still fits |
| Smart Invert | `.accessibilityIgnoresInvertColors()`; `@Environment(\.accessibilityInvertColors)` reads the state | A photo, a receipt, a cover, or a merchant mark keeps its colors (snippet below) |
| Large Content Viewer | `.accessibilityShowsLargeContentViewer()` or the closure form | A bar item that cannot grow shows a large copy on a long press (snippet below) |
| Switch Control, Full Keyboard Access | `@Environment(\.accessibilitySwitchControlEnabled)` reads Switch Control; use `.accessibilityAction(named:)` for the action | Each action works without a gesture; no required control times out |
| Voice Control | `.accessibilityInputLabels` | The spoken name matches the visible label |
| VoiceOver | `@Environment(\.accessibilityVoiceOverEnabled)` | Do not branch layout or content on it; fix the semantics instead |

A screen builds no surface and writes no branch for these two settings. Put content on the
[design-system surfaces](../../ios-build-test/references/native-ui-quality.md#controls-and-materials).
With Reduce Transparency or Increase Contrast, the veil is the opaque card color and the aurora is
weaker. With Increase Contrast the aurora weakens as much as the 7:1 floor needs, down to off
(owner decision 2026-11-22, not built) ([DESIGN.md section 9](../../../../docs/design/spec/09-visual-system.md#surfaces-glass-and-light),
[Lumen foundation](../../../../docs/design/overview-visual-foundation.md)). Text on the veil keeps
the [contrast floors](../SKILL.md#color-contrast);
`Tests/VeyrandiShellTests/LumenAuroraContrastTests.swift` checks the pairs.

A photo keeps its colors under Smart Invert:

```swift
image.resizable().scaledToFit().accessibilityIgnoresInvertColors()
```

A custom bar item shows a large copy of itself on a long press:

```swift
Button(action: add) { Image(systemName: "plus").frame(minWidth: 44, minHeight: 44) }
    .accessibilityLabel(Text("Add"))
    .accessibilityShowsLargeContentViewer { Label("Add", systemImage: "plus") }
```

## Automated audit

`UITests/ShellAccessibilityTests.swift` runs `performAccessibilityAudit` on each root, sheet, and
menu at the default and the largest text size, and on the sheets and menus in Russian at the
largest text size. It enforces element
detection, hit region, element description, and trait. It does not enforce contrast, Dynamic
Type, and clipped text, because on the shell those report only text that the system draws; the
file states the reason.

When a change adds a screen, sheet, or menu, add its states to that audit with the same
enforced types. To leave out an audit type for a new surface, state the reason in a comment, as
the shell does. The audit does not speak.

On an iOS 27 Simulator, a UI test can turn on VoiceOver with
`XCUIDevice.shared.voiceOverService` (Xcode 27), move through the elements, and
read the spoken text. Use it to check the VoiceOver order and the spoken labels:

```swift
@available(iOS 27, *)
@MainActor
func spokenOrder(steps: Int) throws -> [String] {
    let voiceOver = XCUIDevice.shared.voiceOverService
    try voiceOver.enable()
    defer { try? voiceOver.disable() }
    return try (0..<steps).map { _ in try voiceOver.moveForward().utterance }
}
```

Call it inside `if #available(iOS 27, *)` and keep an explicit assertion path for iOS 26,
such as the label checks. Do not use `XCTSkip`: the lanes run without skips.

The service also has `moveBackward()`, `moveIn()`, `moveOut()`, and
`currentSpeech()`. A person still checks speech quality, gestures, and iOS 26.

XCUITest has no API that sets Reduce Motion, Increase Contrast, or another system setting;
the XCUIAutomation headers only list audit types. On the dedicated Simulator, set two states
before a test or a manual check: `xcrun simctl ui <device> increase_contrast enabled` (or
`disabled`) and `xcrun simctl ui <device> content_size <size>` (for example
`accessibility-extra-extra-extra-large`). `simctl ui` also has `appearance light|dark`. It has
no option for Reduce Motion, Reduce Transparency, Bold Text, Smart Invert, Button Shapes, or
Differentiate Without Color. A person checks those in Settings, Accessibility.
