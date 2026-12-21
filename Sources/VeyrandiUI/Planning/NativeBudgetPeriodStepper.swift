#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeBudgetPeriodStepper: View {
        let periods: [BudgetPeriod]
        @Binding var selection: EntityID<BudgetPeriod>
        let bounds: NativeBudgetPace.Bounds?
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
                    .font(Font.allo(.subheadline)).monospacedDigit().multilineTextAlignment(.center)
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

        private func isAtEnd(_ offset: Int) -> Bool {
            guard let index, let bounds,
                let first = periods.firstIndex(where: { $0.id == bounds.first }),
                let last = periods.firstIndex(where: { $0.id == bounds.last })
            else { return true }
            return offset < 0 ? index <= first : index >= last
        }

        private func label(_ offset: Int) -> LocalizedStringKey {
            guard bounds != nil, isAtEnd(offset) else { return offset < 0 ? "Previous period" : "Next period" }
            if offset < 0 { return "Earliest period" }
            return selection == currentID ? "Current period" : "Latest period"
        }
    }
#endif
