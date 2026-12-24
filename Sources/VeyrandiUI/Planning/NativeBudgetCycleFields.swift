#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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
                LumenPicker(selection: $unit) {
                    ForEach(BudgetCycleUnit.allCases, id: \.self) { unit in
                        NativeBudgetCycleLabel(cycle: unit.cycle(interval)).tag(unit)
                    }
                } label: {
                    Text.shell("Repeat every")
                }
                .accessibilityIdentifier("native.budget.cycle")
                Stepper(value: $interval, in: 1...1000) {
                    NativeBudgetCycleLabel(cycle: unit.cycle(interval)).foregroundStyle(Lumen.secondaryInk)
                }
                .accessibilityIdentifier("native.budget.interval")
            }
            NativeBudgetDatePicker(title: "Start date", selection: anchor, day: input.anchor)
                .accessibilityIdentifier("native.budget.anchor")
            NativeBudgetDatePicker(
                title: repeats ? "Repeat until" : "End date", selection: horizonEnd, day: input.horizonEnd
            )
            .accessibilityIdentifier("native.budget.horizon")
            if repeats {
                Text.shell("The last period can end after this date.")
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
            }
        }
    }
#endif
