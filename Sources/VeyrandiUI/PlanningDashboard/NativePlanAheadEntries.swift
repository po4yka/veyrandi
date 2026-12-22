#if os(iOS)
    import SwiftUI

    struct NativePlanAheadEntries: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @State private var picker = false
        @State private var start: NativeSubscriptionStart?
        @State private var subscription: SubscriptionEditorRoute?
        @State private var plan: NativePlanFormRoute?
        @State private var trip = false

        var body: some View {
            Group {
                tile("Subscription", symbol: "repeat", id: "subscription") { picker = true }
                tile("New purchase", symbol: "bag", id: "purchase") { plan = .init(original: nil, purchase: true) }
                tile("New planned expense", symbol: "calendar", id: "expense") {
                    plan = .init(original: nil, purchase: false)
                }
                tile("New trip or event", symbol: "suitcase", id: "trip") { trip = true }
            }
            .sheet(isPresented: $picker, onDismiss: openChosen) { NativeSubscriptionPicker { start = $0 } }
            .sheet(item: $subscription) { route in
                NativeSubscriptionForm(
                    original: nil, spaceID: route.spaceID, day: route.day, locale: locale, start: route.start)
            }
            .sheet(item: $plan) { NativePlanForm(route: $0, locale: locale) }
            .sheet(isPresented: $trip) { NativeOverviewTripEditor(original: nil, now: ledger.now()) }
        }

        private func openChosen() {
            guard let chosen = start, let day = ledger.financialDay(referenceDate) else { return }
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
