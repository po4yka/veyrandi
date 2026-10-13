# SwiftUI accessibility patterns

Use these patterns for the checks in the [validation matrix](../SKILL.md#validation-matrix).
Each snippet typechecks for iOS 26.0 and iOS 27.0 Simulator targets with the Xcode 27.0 SDK and
the project Swift settings (Swift 6 mode, warnings as errors, upcoming features). Native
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
