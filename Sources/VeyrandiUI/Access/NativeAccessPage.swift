#if os(iOS)
    import StoreKit
    public import SwiftUI
    public import VeyrandiApplication
    import VeyrandiPresentation

    private struct NativeAccessSessionKey: EnvironmentKey {
        static let defaultValue: NativeAccessSession? = nil
    }

    public extension EnvironmentValues {
        var nativeAccessSession: NativeAccessSession? {
            get { self[NativeAccessSessionKey.self] }
            set { self[NativeAccessSessionKey.self] = newValue }
        }
    }

    public extension View {
        @MainActor
        func nativeAccess(_ session: NativeAccessSession?) -> some View {
            environment(\.nativeAccessSession, session)
                .task(id: session.map(ObjectIdentifier.init)) { await session?.run() }
        }
    }

    struct NativeAccessLink: View {
        @Environment(\.nativeAccessSession) private var session

        var body: some View {
            if let session, session.isOffered || !session.access.isEmpty {
                NavigationLink {
                    NativeAccessPage(session: session).settingsSheetClose()
                } label: {
                    Text.shell("Purchases and access")
                }
                .accessibilityIdentifier("native.settings.access")
            }
        }
    }

    struct NativeAccessPage: View {
        let session: NativeAccessSession
        @State private var managesSubscriptions = false

        var body: some View {
            ScrollViewReader { proxy in
                LumenForm {
                    if !session.access.isEmpty { statusSection }
                    offersSection
                    if session.isOffered { actionsSection }
                }
                .onChange(of: session.outcome) { _, outcome in
                    if outcome != nil { withAnimation(Motion.settle()) { proxy.scrollTo(lastActionID, anchor: .top) } }
                }
            }
            .accessibilityIdentifier("native.access.page")
            .navigationTitle(Text.shell("Purchases and access"))
            .toolbarTitleDisplayMode(.inline)
            .task { await session.reload() }
            .refreshable { await session.reload() }
            .manageSubscriptionsSheet(isPresented: $managesSubscriptions)
        }

        private var statusSection: some View {
            Section {
                ForEach(session.access) { access in
                    LabeledContent {
                        NativeAccessStatusText(status: access.status)
                    } label: {
                        VStack(alignment: .leading) {
                            if let offer = session.offer(for: access) {
                                Text(verbatim: offer.name)
                            } else {
                                Text.shell("Purchase")
                            }
                            if access.ownership == .familyShared {
                                Text.shell("Shared by your family").font(Font.allo(.footnote)).foregroundStyle(
                                    Lumen.secondaryInk)
                            }
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.access.status.\(access.id)")
                }
            } footer: {
                if session.hasLapsedAccess { Text.shell("Your records, entries and exports stay available.") }
            }
        }

        @ViewBuilder private var offersSection: some View {
            Section {
                switch session.phase {
                case .unavailable:
                    Text.shell("The App Store is not available.")
                        .accessibilityIdentifier("native.access.unavailable")
                    Button {
                        Task { await session.reload() }
                    } label: {
                        Text.shell("Retry")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.access.retry")
                case .loading where session.isOffered:
                    LumenWaitRows()
                case .loading, .ready:
                    if session.offers.isEmpty {
                        Text.shell("Nothing is for sale yet.").foregroundStyle(Lumen.secondaryInk)
                            .accessibilityIdentifier("native.access.empty")
                    }
                    ForEach(session.offers) { offer in
                        NavigationLink {
                            NativeAccessOfferPage(session: session, offer: offer)
                        } label: {
                            LabeledContent {
                                NativeAccessPrice(offer: offer)
                            } label: {
                                Text(verbatim: offer.name)
                            }
                        }
                        .accessibilityIdentifier("native.access.offer.\(offer.id)")
                    }
                }
            }
        }

        private var actionsSection: some View {
            Section {
                Button {
                    Task { await session.restore() }
                } label: {
                    Text.shell("Restore purchases")
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.isBusy)
                .accessibilityIdentifier("native.access.restore")
                .id(Self.restoreID)
                if managesAccess {
                    Button {
                        managesSubscriptions = true
                    } label: {
                        Text.shell("Manage subscriptions")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.access.manage")
                    .id(Self.manageID)
                }
            } footer: {
                NativeAccessOutcomeText(outcome: session.outcome)
            }
        }

        private static let restoreID = "native.access.restore"
        private static let manageID = "native.access.manage"

        private var managesAccess: Bool { session.hasSubscription }
        private var lastActionID: String { managesAccess ? Self.manageID : Self.restoreID }
    }

    private struct NativeAccessOfferPage: View {
        @Environment(\.locale) private var locale
        let session: NativeAccessSession
        let offer: NativeAccessOffer

        var body: some View {
            LumenForm {
                detailsSection
                Section {
                    Button {
                        Task { await session.purchase(offer) }
                    } label: {
                        Text(verbatim: Localizer(locale: locale)(key: "access.buy", "Buy"))
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(session.isBusy || session.isGranted(productID: offer.id))
                    .accessibilityIdentifier("native.access.buy")
                } footer: {
                    NativeAccessOutcomeText(outcome: session.outcome)
                }
            }
            .accessibilityIdentifier("native.access.offer")
            .navigationTitle(Text(verbatim: offer.name))
            .toolbarTitleDisplayMode(.inline)
            .settingsSheetClose()
        }

        private var detailsSection: some View {
            Section {
                LabeledContent {
                    NativeAccessPrice(offer: offer)
                } label: {
                    Text.shell("Price")
                }
                if let period = offer.period {
                    LabeledContent {
                        Text(verbatim: period).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Period")
                    }
                }
                LabeledContent {
                    Text.shell(offer.renews ? "Renews automatically" : "Does not renew").foregroundStyle(
                        Lumen.secondaryInk)
                } label: {
                    Text.shell("Renewal")
                }
                if let trial = offer.trial {
                    LabeledContent {
                        Text(verbatim: trial).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Free trial")
                    }
                }
                LabeledContent {
                    Text.shell(offer.isFamilyShareable ? "Included" : "Not included").foregroundStyle(
                        Lumen.secondaryInk)
                } label: {
                    Text.shell("Family Sharing")
                }
            } footer: {
                if offer.isFamilyShareable { Text.shell("Family Sharing shares access, not your spaces.") }
            }
        }
    }

    private struct NativeAccessPrice: View {
        let offer: NativeAccessOffer
        @Environment(\.amountsHidden) private var amountsHidden

        var body: some View {
            if amountsHidden { Text.shell("Amount hidden") } else { Text(verbatim: offer.displayPrice) }
        }
    }

    private struct NativeAccessStatusText: View {
        let status: NativeAccessStatus
        @Environment(\.locale) private var locale

        private func day(_ date: Date) -> String {
            date.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted).shown(in: locale))
        }

        var body: some View {
            switch status {
            case .active(until: nil): Text.shell("Active")
            case .active(until: let end?): Text.shell("Active until \(day(end))")
            case .grace(until: let end): Text.shell("Payment problem. Active until \(day(end))")
            case .billingRetry: Text.shell("Payment problem")
            case .expired: Text.shell("Expired")
            case .refunded: Text.shell("Refunded")
            case .familyEnded: Text.shell("No longer shared")
            case .unverified: Text.shell("Not verified")
            }
        }
    }

    private struct NativeAccessOutcomeText: View {
        let outcome: NativeAccessSession.Outcome?

        var body: some View {
            Group {
                switch outcome {
                case .purchased: Text.shell("Purchase verified.")
                case .pending: Text.shell("Waiting for approval. Access has not changed.")
                case .notVerified: Text.shell("The App Store could not verify this purchase. Access has not changed.")
                case .notConfirmed: Text.shell("The App Store did not confirm this purchase. Access has not changed.")
                case .restored: Text.shell("Purchases restored.")
                case .nothingToRestore: Text.shell("No purchases found.")
                case .restoreFailed: Text.shell("Could not reach the App Store. Access has not changed.")
                case nil: EmptyView()
                }
            }
            .accessibilityIdentifier("native.access.outcome")
        }
    }
#endif
