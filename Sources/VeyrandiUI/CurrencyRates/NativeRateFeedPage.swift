#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeRateFeedPage: View {
        @Environment(\.nativeCurrencySession) private var session
        @Environment(\.locale) private var locale
        @State private var pending: NativeRateFeed?

        var body: some View {
            LumenForm {
                if let session, let value = session.value {
                    Section {
                        choice(nil, current: value.feed)
                        ForEach(NativeRateFeed.allCases, id: \.self) { choice($0, current: value.feed) }
                    } footer: {
                        Text.shell("Manual rates stay, and a manual rate wins on its day.")
                    }
                    if let state = value.feedState { status(state, session: session) }
                }
            }
            .navigationTitle(Text.shell("Rate feed"))
            .toolbarTitleDisplayMode(.inline)
            .confirmationDialog(
                Text.shell(pending.map { "Turn on \(bankName($0)) rates?" } ?? ""),
                isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } }),
                titleVisibility: .visible, presenting: pending
            ) { feed in
                Button {
                    turnOn(feed)
                } label: {
                    Text.shell("Turn on")
                }
                .accessibilityIdentifier("native.settings.rateFeed.confirm")
            } message: { feed in
                Text.shell(
                    """
                    Once a day, Veyrandi asks \(feed.host) for its official rates. The bank sees your IP address, \
                    the app and system version and the time. No accounts, records or amounts are sent.
                    """)
            }
        }

        private func choice(_ feed: NativeRateFeed?, current: NativeRateFeed?) -> some View {
            Button {
                if let feed {
                    pending = feed
                } else {
                    guard let today else { return }
                    Task { await session?.chooseFeed(nil, today: today) }
                }
            } label: {
                HStack {
                    VStack(alignment: .leading) {
                        Text.shell(feed.map { LocalizedStringKey($0.provenance) } ?? "Off")
                        if let feed {
                            Text(verbatim: feed.currency.code).font(Font.allo(.footnote)).foregroundStyle(
                                Lumen.secondaryInk)
                        }
                    }
                    Spacer()
                    if feed == current { Image(systemName: "checkmark").accessibilityHidden(true) }
                }
            }
            .foregroundStyle(.primary)
            .disabled(session?.isSaving == true)
            .accessibilityAddTraits(feed == current ? .isSelected : [])
            .accessibilityIdentifier("native.settings.rateFeed.\(feed?.rawValue ?? "off")")
        }

        @ViewBuilder
        private func status(_ state: NativeRateFeedState, session: NativeCurrencySession) -> some View {
            Section {
                if let updated = state.updatedAt {
                    LabeledContent {
                        Text(updated, format: .dateTime.day().month().hour().minute()).foregroundStyle(
                            Lumen.secondaryInk)
                    } label: {
                        Text.shell("Updated")
                    }
                    .accessibilityIdentifier("native.settings.rateFeed.updated")
                }
                LabeledContent {
                    Text(verbatim: String(state.rates.count)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Rates")
                }
                .accessibilityIdentifier("native.settings.rateFeed.count")
                if session.feedFailed {
                    Text.shell("The bank could not be reached. The last rates stay in use.")
                        .accessibilityIdentifier("native.settings.rateFeed.failure")
                }
                Button {
                    guard let today else { return }
                    Task { await session.refreshFeed(today: today) }
                } label: {
                    Text.shell("Update now")
                }
                .disabled(session.isSaving)
                .accessibilityIdentifier("native.settings.rateFeed.refresh")
            } footer: {
                if let url = state.feed.attributionURL {
                    Link(destination: url) { Text.shell("Source: European Central Bank") }
                        .font(Font.allo(.footnote))
                        .accessibilityIdentifier("native.settings.rateFeed.attribution")
                }
            }
        }

        private var today: FinancialDate? { session.flatMap { NativeAnalysisConsent.day($0.now()) } }

        private func bankName(_ feed: NativeRateFeed) -> String {
            String(
                localized: String.LocalizationValue(feed.provenance), bundle: Bundle.veyrandiUI,
                locale: locale)
        }

        private func turnOn(_ feed: NativeRateFeed) {
            pending = nil
            guard let today else { return }
            Task { await session?.chooseFeed(feed, today: today) }
        }
    }
#endif
