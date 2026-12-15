import SwiftUI
import VeyrandiApplication
import VeyrandiCore

struct MacCurrencySettings: View {
    let session: NativeCurrencySession
    @State private var pending: NativeRateFeed?

    var body: some View {
        Section {
            if let value = session.value {
                feedPicker(session, current: value.feed)
                if let state = value.feedState { status(state, session: session) }
            } else if session.failed {
                Text("The rates could not be opened.")
            } else {
                ProgressView()
            }
        } header: {
            Text("Currency and rates")
        } footer: {
            Text("Agents use these rates to convert amounts in reports and plans.")
        }
        .confirmationDialog(
            pending.map { Text("Turn on \(Text(name($0))) rates?") } ?? Text(verbatim: ""),
            isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }), presenting: pending
        ) { feed in
            Button("Turn on") { choose(feed) }
        } message: { feed in
            Text(
                """
                Once a day, Veyrandi asks \(feed.host) for its official rates. The bank sees your IP address, \
                the app and system version and the time. No accounts, records or amounts are sent.
                """)
        }
    }

    private func feedPicker(_ session: NativeCurrencySession, current: NativeRateFeed?) -> some View {
        Picker(
            "Rate feed",
            selection: Binding(
                get: { current },
                set: { feed in
                    guard feed != current else { return }
                    if feed == nil { choose(nil) } else { pending = feed }
                })
        ) {
            Text("Off").tag(NativeRateFeed?.none)
            ForEach(NativeRateFeed.allCases, id: \.self) { feed in
                Text("\(Text(name(feed))) (\(feed.currency.code))").tag(Optional(feed))
            }
        }
        .disabled(session.isSaving)
        .accessibilityIdentifier("rateFeed")
    }

    @ViewBuilder private func status(_ state: NativeRateFeedState, session: NativeCurrencySession) -> some View {
        if let updated = state.updatedAt {
            LabeledContent("Updated") { Text(updated, format: .dateTime.day().month().hour().minute()) }
                .accessibilityIdentifier("rateFeedUpdated")
        }
        if session.feedFailed { Text("The bank could not be reached. The last rates stay in use.") }
        if session.failed { Text("The rates could not be saved.") }
        Button("Update now") {
            guard let today else { return }
            Task { await session.refreshFeed(today: today) }
        }
        .disabled(session.isSaving)
        if let url = state.feed.attributionURL { Link("Source: European Central Bank", destination: url) }
    }

    private var today: FinancialDate? {
        SystemSurfaceDisplay.financialDay(session.now(), timeZone: .current)
    }

    private func choose(_ feed: NativeRateFeed?) {
        guard let today else { return }
        Task { await session.chooseFeed(feed, today: today) }
    }

    private func name(_ feed: NativeRateFeed) -> LocalizedStringKey { LocalizedStringKey(feed.provenance) }
}
