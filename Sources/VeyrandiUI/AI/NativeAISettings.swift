#if os(iOS)
    import AuthenticationServices
    public import SwiftUI
    public import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    extension EnvironmentValues {
        @Entry public var nativeAISettingsSession: NativeAISettingsSession?
    }

    extension View {
        public func nativeAISettings(_ session: NativeAISettingsSession?) -> some View {
            environment(\.nativeAISettingsSession, session)
        }
    }

    struct NativeAISettings: View {
        @Environment(\.nativeAISettingsSession) var session
        @Environment(\.nativeAnalysisSession) private var analysis
        @Environment(NativeLedgerSession.self) private var ledger: NativeLedgerSession?
        @Environment(\.locale) private var locale
        @State private var loaded = false

        var body: some View {
            if let session {
                content(session)
            } else {
                Text.shell("AI settings could not be opened.").lumenOpenRows()
            }
        }

        @ViewBuilder private func content(_ session: NativeAISettingsSession) -> some View {
            let failure = deviceFailure(session)
            Section {
                NativeAIRouteMap(
                    target: NativeAIDataRoute(session.preferences, deviceReady: failure == nil), ready: loaded)
                NativeAIReviewSwitch(session: session)
                if session.storeUnavailable {
                    Text.shell("AI settings could not be saved. Try again.").foregroundStyle(Lumen.secondaryInk)
                }
            }
            .task {
                await session.load()
                await checkDevice(session)
                loaded = true
            }
            .onChange(of: session.preferences.route) { Task { await checkDevice(session) } }
            Section {
                NativeAILocalRouteRow(session: session, route: .off, title: "Off")
                NativeAILocalRouteRow(
                    session: session, route: .onDevice, title: "On this device", failure: failure)
            } header: {
                Text.shell("Analysis route")
            }
            NativeAIRecipientRows(session: session)
            NativeAIPlanSection(session: session)
        }

        private func deviceFailure(_ session: NativeAISettingsSession) -> NativeAnalysisFailure? {
            guard session.preferences.route == .onDevice, case .unavailable(let reason) = analysis?.readiness,
                reason.isDeviceState
            else { return nil }
            return reason
        }

        private func checkDevice(_ session: NativeAISettingsSession) async {
            guard session.preferences.route == .onDevice, let analysis, let ledger else { return }
            await analysis.load(
                spaceID: ledger.spaceID, language: analysis.language ?? AppLanguage(matching: locale))
        }
    }

    private struct NativeAIReviewSwitch: View {
        let session: NativeAISettingsSession
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .footnote) private var column: CGFloat = 132
        @ScaledMetric(relativeTo: .footnote) private var icon: CGFloat = 16

        private static let each: LocalizedStringKey = "Before each cloud request from Ask AI and AI-assisted entry."
        private static let changed: LocalizedStringKey =
            "AI-assisted entry sends without a review. Ask AI shows the data the first time, then after a change of:"

        private var reviews: Bool { session.preferences.reviewsBeforeSending }

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                if textSize.isAccessibilitySize {
                    title.accessibilityHidden(true)
                    toggle.labelsHidden()
                    detail.accessibilityHidden(true)
                } else {
                    toggle
                }
                if !reviews {
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: column), alignment: .leading)], alignment: .leading,
                        spacing: 8
                    ) {
                        cause("Route", symbol: "point.topleft.down.to.point.bottomright.curvepath")
                        cause("Model", symbol: "cpu")
                        cause("Key", symbol: "key")
                        cause("Data scope", symbol: "doc.text")
                        cause("Prices", symbol: "tag")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.ai.review.causes")
                    .transition(.opacity)
                }
            }
            .animation(reduceMotion ? nil : Motion.settle(), value: reviews)
        }

        private var title: Text { Text.shell("Review the data to send") }

        private var detail: some View {
            Text.shell(reviews ? Self.each : Self.changed)
                .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
        }

        private var toggle: some View {
            Toggle(
                isOn: Binding(
                    get: { reviews }, set: { value in Task { await session.setReviewsBeforeSending(value) } })
            ) {
                VStack(alignment: .leading, spacing: 4) {
                    title
                    detail
                }
            }
            .accessibilityIdentifier("native.ai.review")
        }

        private func cause(_ title: LocalizedStringKey, symbol: String) -> some View {
            HStack(spacing: 8) {
                Image(systemName: symbol).foregroundStyle(Lumen.secondaryInk).frame(width: icon)
                    .accessibilityHidden(true)
                Text.shell(title)
            }
            .font(Font.allo(.footnote))
        }
    }

    private struct NativeAILocalRouteRow: View {
        let session: NativeAISettingsSession
        let route: NativeAIRoute
        let title: LocalizedStringKey
        var failure: NativeAnalysisFailure?

        private var active: Bool { session.preferences.route == route }

        var body: some View {
            Button {
                Task { await session.use(route) }
            } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text.shell(title).foregroundStyle(Color.primary)
                        if let failure {
                            Text.shell(LocalizedStringKey(failure.readinessKey)).font(Font.allo(.footnote))
                                .foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                    Spacer()
                    if active { NativeAIActiveMark() }
                }
            }
            .accessibilityAddTraits(active ? .isSelected : [])
            .accessibilityIdentifier(route == .off ? "native.ai.route.off" : "native.ai.route.device")
        }
    }

    private struct NativeAIActiveMark: View {
        var body: some View {
            Image(systemName: "checkmark").foregroundStyle(.tint).accessibilityHidden(true)
        }
    }

    private struct NativeAIRecipientRows: View {
        let session: NativeAISettingsSession
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            Section {
                ForEach(NativeAIProvider.allCases, id: \.self) { provider in
                    NavigationLink {
                        if provider == .chatGPTPlan {
                            ChatGPTPlanPage(session: session)
                        } else {
                            NativeAIRoutePage(session: session, provider: provider)
                        }
                    } label: {
                        NativeAIRouteLabel(provider: provider, active: session.preferences.route == .cloud(provider))
                    }
                    .accessibilityIdentifier("native.ai.route.\(provider.rawValue)")
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("Apple Private Cloud Compute")
                    Text.shell("Apple has not enabled this service for Veyrandi.").font(Font.allo(.footnote))
                }
                .foregroundStyle(Lumen.secondaryInk)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.ai.unavailable.pcc")
            } header: {
                if textSize.isAccessibilitySize {
                    Text.shell("Data recipient")
                } else {
                    HStack {
                        Text.shell("Data recipient")
                        Spacer()
                        Text.shell("Paid by")
                    }
                }
            } footer: {
                Text.shell("Veyrandi never switches routes by itself. A change applies to the next request.")
            }
        }
    }

    struct NativeAIRouteLabel: View {
        let provider: NativeAIProvider
        let active: Bool
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: textSize.isAccessibilitySize ? provider.name : provider.recipientName)
                    if textSize.isAccessibilitySize {
                        Text.shell(provider.facts).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        if active { NativeAIActiveMark() }
                    } else if provider == .openRouter {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.turn.down.right").flipsForRightToLeftLayoutDirection(true)
                            Text.shell("Model provider")
                        }
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    }
                }
                Spacer()
                if !textSize.isAccessibilitySize {
                    Text.shell(provider.payer).foregroundStyle(Lumen.secondaryInk).multilineTextAlignment(.trailing)
                    if active { NativeAIActiveMark() }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel { _ in
                Text(verbatim: provider.name)
                Text.shell(provider.facts)
            }
            .accessibilityAddTraits(active ? .isSelected : [])
        }
    }

    struct NativeAIPlanSection: View {
        let session: NativeAISettingsSession
        @Environment(\.amountsHidden) var hidden
        @Environment(\.locale) var locale

        var body: some View {
            Section {
                NavigationLink {
                    NativeAIReviewsPage(session: session)
                } label: {
                    Text.shell("Periodic reviews")
                }
                .accessibilityIdentifier("native.ai.reviews")
                NavigationLink {
                    NativeAILimitPage(session: session)
                } label: {
                    LabeledContent {
                        if let limit = session.preferences.monthlyLimitUSD {
                            Text(verbatim: NativeAIDollars(hidden: hidden, locale: locale)(limit))
                        } else {
                            Text.shell("No limit")
                        }
                    } label: {
                        Text.shell("Monthly limit")
                    }
                }
                .accessibilityIdentifier("native.ai.limit")
                NavigationLink(destination: NativeAnalysisRunsPage()) { Text.shell("Analysis runs") }
                    .accessibilityIdentifier("native.ai.runs")
            }
        }
    }
#endif
