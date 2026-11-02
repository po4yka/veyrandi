#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The period stepper of the budget detail (DESIGN.md section 5, design defaults for charts): Previous, the
    /// period menu, and Next. Previous and Next stop at the data bounds, and the accessible label of a turned-off
    /// button names the end it has reached. The menu lists every period, so any period stays reachable. Without
    /// bounds, which are known once the financial read arrives, both buttons stay off and the menu still works.
    struct NativeBudgetPeriodStepper: View {
        /// The periods with financial effect, earliest first.
        let periods: [BudgetPeriod]
        @Binding var selection: EntityID<BudgetPeriod>
        let bounds: NativeBudgetPace.Bounds?
        /// The period that contains today, which names the end of Next when the person is on it.
        let currentID: EntityID<BudgetPeriod>?
        @Environment(\.locale) private var locale

        private var index: Int? { periods.firstIndex { $0.id == selection } }

        var body: some View {
            HStack {
                step(-1, symbol: "chevron.backward", identifier: "previous")
                Spacer(minLength: 8)
                menu
                Spacer(minLength: 8)
                step(1, symbol: "chevron.forward", identifier: "next")
            }
            .buttonStyle(.borderless)
        }

        private var menu: some View {
            Menu {
                Picker(selection: $selection) {
                    ForEach(periods, id: \.id) { period in
                        Text(verbatim: text(period)).tag(period.id)
                    }
                } label: {
                    EmptyView()
                }
                .pickerStyle(.inline)
            } label: {
                Text(verbatim: periods.first { $0.id == selection }.map(text) ?? "")
                    .font(.subheadline).monospacedDigit().multilineTextAlignment(.center)
                    .frame(minHeight: 44).contentShape(Rectangle())
            }
            .accessibilityIdentifier("native.chart.budgetPace.period.menu")
        }

        private func text(_ period: BudgetPeriod) -> String {
            OverviewPresentation.period(period.definition.dates, locale: locale)
        }

        private func step(_ offset: Int, symbol: String, identifier: String) -> some View {
            Button {
                if let index, periods.indices.contains(index + offset) { selection = periods[index + offset].id }
            } label: {
                Image(systemName: symbol).frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
            }
            .disabled(isAtEnd(offset))
            .accessibilityLabel(Text.shell(label(offset)))
            .accessibilityIdentifier("native.chart.budgetPace.period." + identifier)
        }

        /// True when a step of `offset` would leave the bounds. Without bounds no step is allowed.
        private func isAtEnd(_ offset: Int) -> Bool {
            guard let index, let bounds,
                let first = periods.firstIndex(where: { $0.id == bounds.first }),
                let last = periods.firstIndex(where: { $0.id == bounds.last })
            else { return true }
            return offset < 0 ? index <= first : index >= last
        }

        /// A button that steps says where it goes. A turned-off one names the end: the earliest period, or the
        /// current period, or else the latest period with a record.
        private func label(_ offset: Int) -> LocalizedStringKey {
            guard bounds != nil, isAtEnd(offset) else { return offset < 0 ? "Previous period" : "Next period" }
            if offset < 0 { return "Earliest period" }
            return selection == currentID ? "Current period" : "Latest period"
        }
    }
#endif
