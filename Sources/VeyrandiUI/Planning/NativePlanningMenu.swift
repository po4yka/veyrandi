#if os(iOS)
    import SwiftUI

    /// The Planning items of the More menu. Planning sets them, so each item opens its form on Planning.
    struct NativePlanningMenu {
        let hasBudget: Bool
        let budget: () -> Void
        let subscription: () -> Void
        let purchase: () -> Void
        let expense: () -> Void
    }

    extension EnvironmentValues {
        @Entry var planningMenu: NativePlanningMenu?
    }

    /// The Planning items of the More menu: Set a budget or New budget, then the Plan ahead forms.
    struct NativePlanningMenuItems: View {
        let menu: NativePlanningMenu

        var body: some View {
            Section {
                item(menu.hasBudget ? "New budget" : "Set a budget", symbol: "chart.bar", id: "budget", menu.budget)
                item("Add subscription", symbol: "repeat", id: "subscription", menu.subscription)
                item("New purchase", symbol: "bag", id: "purchase", menu.purchase)
                item("New expense or event", symbol: "calendar", id: "expense", menu.expense)
            }
        }

        private func item(
            _ title: LocalizedStringKey, symbol: String, id: String, _ action: @escaping () -> Void
        ) -> some View {
            Button(action: action) {
                Label {
                    Text.shell(title)
                } icon: {
                    Image(systemName: symbol)
                }
            }
            .accessibilityIdentifier("native.planning.more.\(id)")
            .nativeWriteControl()
        }
    }

    /// The Plan ahead tiles of the Add chooser on Planning: Subscription, New purchase, New expense or event.
    struct NativePlanAheadEntries: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @State private var picker = false
        @State private var start: NativeSubscriptionStart?
        @State private var subscription: SubscriptionEditorRoute?
        @State private var plan: NativePlanFormRoute?

        var body: some View {
            Group {
                tile("Subscription", symbol: "repeat", id: "subscription") { picker = true }
                tile("New purchase", symbol: "bag", id: "purchase") { plan = .init(original: nil, purchase: true) }
                tile("New expense or event", symbol: "calendar", id: "expense") {
                    plan = .init(original: nil, purchase: false)
                }
            }
            .sheet(isPresented: $picker, onDismiss: openChosen) { NativeSubscriptionPicker { start = $0 } }
            .sheet(item: $subscription) { route in
                NativeSubscriptionForm(
                    original: nil, spaceID: route.spaceID, day: route.day, locale: locale, start: route.start)
            }
            .sheet(item: $plan) { NativePlanForm(route: $0, locale: locale) }
        }

        private func openChosen() {
            guard let chosen = start, let day = NativeFinancialDay.current(referenceDate) else { return }
            start = nil
            subscription = .init(original: nil, spaceID: ledger.spaceID, day: day, start: chosen)
        }

        private func tile(
            _ title: LocalizedStringKey, symbol: String, id: String, _ action: @escaping () -> Void
        ) -> some View {
            Button(action: action) {
                Label {
                    Text.shell(title)
                } icon: {
                    Image(systemName: symbol)
                }
            }
            .disabled(ledger.financialRead == nil)
            .accessibilityIdentifier("native.entry.planAhead.\(id)")
            .nativeWriteControl()
        }
    }
#endif
