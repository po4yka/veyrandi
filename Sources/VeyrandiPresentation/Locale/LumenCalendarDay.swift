public import SwiftUI
public import VeyrandiApplication
public import VeyrandiCore

public struct LumenCalendarNumber: View {
    let date: FinancialDate
    let today: Bool
    let selected: Bool
    let enabled: Bool
    let onTint: Color

    public init(_ date: FinancialDate, today: Bool, selected: Bool, enabled: Bool = true, onTint: Color) {
        self.date = date
        self.today = today
        self.selected = selected
        self.enabled = enabled
        self.onTint = onTint
    }

    public var body: some View {
        Text(date.day, format: .number)
            .font(Font.allo(.footnote, weight: enabled ? .medium : .regular).monospacedDigit())
            .foregroundStyle(
                today ? onTint : selected ? Color.primary : Lumen.secondaryInk
            )
            .lineLimit(1)
            .padding(.horizontal, 3)
            .frame(minWidth: 26, minHeight: 19)
            .background { if today { Capsule().fill(.tint) } }
    }
}

public struct LumenCalendarPayments: View {
    let day: NativePlannedDay
    let diameter: CGFloat

    public init(day: NativePlannedDay, diameter: CGFloat) {
        self.day = day
        self.diameter = diameter
    }

    public var body: some View {
        if let first = day.items.first {
            HStack(spacing: 2) {
                NativeEntityMark(
                    identity: first.identity, form: .disc,
                    discSize: day.items.count > 1 ? min(18, diameter) : diameter
                )
                .overlay { Circle().strokeBorder(.primary.opacity(0.16), lineWidth: 0.5) }
                if day.items.count > 1 {
                    Text(verbatim: "+\(day.items.count - 1)")
                        .font(Font.allo(.footnote).monospacedDigit())
                        .foregroundStyle(Lumen.secondaryInk)
                        .fittedFigure()
                }
            }
        }
    }
}
