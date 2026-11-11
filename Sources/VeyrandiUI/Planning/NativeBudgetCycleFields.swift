#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The cycle of an expense budget: Repeats with its unit, interval, anchor and horizon, or one cycle of custom
    /// financial days from the start date through the end date.
    struct NativeBudgetCycleFields: View {
        @Binding var repeats: Bool
        @Binding var unit: BudgetCycleUnit
        @Binding var interval: Int
        let anchor: Binding<Date>
        let horizonEnd: Binding<Date>
        let input: NativeBudgetInput

        var body: some View {
            Toggle(isOn: $repeats) { Text.shell("Repeats") }
                .accessibilityIdentifier("native.budget.repeats")
            if repeats {
                Picker(selection: $unit) {
                    ForEach(BudgetCycleUnit.allCases, id: \.self) { unit in
                        Text.shell(LocalizedStringKey(unit.rawValue)).tag(unit)
                    }
                } label: {
                    Text.shell("Cycle unit")
                }
                .accessibilityIdentifier("native.budget.cycle")
                Stepper(value: $interval, in: 1...1000) {
                    LabeledContent {
                        Text(interval, format: .number)
                    } label: {
                        Text.shell("Interval")
                    }
                }
                .accessibilityIdentifier("native.budget.interval")
            }
            NativeBudgetDatePicker(title: repeats ? "Anchor date" : "Start date", selection: anchor, day: input.anchor)
                .accessibilityIdentifier("native.budget.anchor")
            NativeBudgetDatePicker(
                title: repeats ? "Horizon end" : "End date", selection: horizonEnd, day: input.horizonEnd
            )
            .accessibilityIdentifier("native.budget.horizon")
            if repeats {
                Text.shell("Complete cycles may end after the selected horizon.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
        }
    }
#endif
