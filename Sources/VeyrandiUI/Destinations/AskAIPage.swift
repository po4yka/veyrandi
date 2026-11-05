#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The bounded account-summary route. Model output cannot apply a financial command.
    struct AskAIPage: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeAnalysisSession) private var session
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.nativePalette) private var palette
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        /// A choice made on this page; without one, the page keeps the session choice or follows the interface.
        @State private var chosenLanguage: NativeAnalysisLanguage?
        @State private var question = NativeAnalysisQuestion.overview
        @State private var period = NativeSpendingPeriodChoice.month
        @State private var periodStart = Calendar.current.date(byAdding: .day, value: -13, to: Date()) ?? Date()
        @Environment(\.nativeCurrencySession) private var currencySession
        @State private var units: Set<EntityID<AccountUnit>> = []
        @State private var date = Date()
        @State private var consent = false
        @State private var invalid = false
        /// AI analysis settings, opened from this page and read again when they close.
        @State private var routeSettings = false

        private var language: NativeAnalysisLanguage {
            chosenLanguage ?? session?.language
                ?? (locale.language.languageCode == .russian ? .russian : .english)
        }

        private var languageChoice: Binding<NativeAnalysisLanguage> {
            Binding(get: { language }, set: { chosenLanguage = $0 })
        }

        private var busy: Bool { session?.isLoading == true || session?.isRunning == true }
        private var ready: Bool { if case .available = session?.readiness { true } else { false } }

        private var disclosure: NativeAnalysisAccountDisclosure? {
            ledger.financialRead.map { .init(read: $0, hidden: hidden) }
        }

        private var hiddenChoicesNeedReveal: Bool {
            let allUnits = Set(ledger.financialRead?.ledger.units.map(\.id) ?? [])
            return disclosure?.requiresReveal(allUnits) ?? false
        }

        private var selectedNeedsReveal: Bool {
            disclosure?.requiresReveal(session?.prepared?.request.selectedUnits ?? units) ?? true
        }

        var body: some View {
            ScrollViewReader { proxy in
                content
                    .onChange(of: session?.delivery == nil) {
                        if session?.delivery == nil, session?.prepared == nil, session?.isRunning == false {
                            proxy.scrollTo("native.analysis.context", anchor: .top)
                        }
                    }
                    .onChange(of: session?.prepared?.manifestID) {
                        if let fact = session?.prepared?.facts.first {
                            proxy.scrollTo(fact.id, anchor: .top)
                        }
                    }
            }
            .navigationTitle(Text.shell("Ask AI"))
            .toolbarTitleDisplayMode(.inline)
            .task { await session?.load(spaceID: ledger.spaceID, language: language) }
            .onChange(of: chosenLanguage) {
                invalidate(); reload()
            }
            .onChange(of: units) { invalidate() }
            .onChange(of: date) {
                periodStart = NativeSpendingPeriodPicker.clamped(periodStart, cutoff: date)
                invalidate()
            }
            .onChange(of: question) { invalidate() }
            .onChange(of: period) { invalidate() }
            .onChange(of: periodStart) { invalidate() }
            .onChange(of: scenePhase) { _, phase in if phase != .active { session?.cancel() } }
            .onChange(of: shell.path(for: .analytics)) { _, path in
                if !path.contains(.analytics(.askAI)) { session?.cancel() }
            }
            .sheet(isPresented: $routeSettings, onDismiss: routeSettingsClosed) { NativeAIRouteSheet() }
        }

        private var content: some View {
            List {
                if let session {
                    NativeAnalysisReadinessSection(session: session, language: languageChoice, recover: recover)
                    if session.delivery == nil && !session.isRunning {
                        if let prepared = session.prepared {
                            reviewed(prepared, session: session)
                        } else if session.readiness != .unavailable(.analysisOff) {
                            context
                        }
                    }
                    if session.isRunning { running(session) }
                    if let delivery = session.delivery {
                        NativeAnalysisDeliverySection(
                            delivery: delivery, retry: retryHistory, attempt: session.attempt,
                            recovery: session.recovery, recover: recover, isBusy: busy)
                        if session.canBeginNewRequest, !session.recoveryReturnsToContext { newRequest(session) }
                    }
                    if session.failure != nil || invalid { failure }
                    NativeAnalysisHistorySection(session: session)
                } else {
                    Text.shell("Analysis could not be opened.")
                }
            }
        }

        private func newRequest(_ session: NativeAnalysisSession) -> some View {
            Section {
                Button {
                    if session.beginNewRequest() { consent = false; invalid = false }
                } label: {
                    Text.shell("New account summary")
                }
                .accessibilityIdentifier("native.analysis.newRequest")
            }
        }
    }

    extension AskAIPage {
        private func reviewed(
            _ prepared: NativeAnalysisPrepared, session: NativeAnalysisSession
        ) -> some View {
            Section {
                ForEach(prepared.facts, id: \.id) { fact in
                    NativeAnalysisFactRow(fact: fact)
                }
                NativeAnalysisPreparedNotes(prepared: prepared, pricing: session.pricing)
                Button {
                    invalidate()
                } label: {
                    Text.shell("Change account context")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.analysis.changeContext")
                if selectedNeedsReveal { revealAccounts }
                primary(
                    "Generate summary", id: "native.analysis.generate", enabled: !selectedNeedsReveal
                ) {
                    guard let disclosure else { return }
                    Task { await session.performReviewed(disclosure: disclosure) }
                }
            } header: {
                Text.shell("Reviewed account facts").accessibilityIdentifier("native.analysis.prepared")
            }
        }

        private func running(_ session: NativeAnalysisSession) -> some View {
            Section {
                ProgressView()
                if session.attempt > 1 {
                    Text.shell("Attempt \(session.attempt)").accessibilityIdentifier("native.analysis.attempt")
                }
                if session.stopRequested {
                    Text.shell("Stopping…")
                } else if case .available(let info) = session.readiness, let provider = info.provider {
                    Text.shell("Waiting for \(provider.name)")
                } else {
                    Text.shell("Generating on this device")
                }
                Button {
                    session.cancel()
                } label: {
                    Text.shell("Cancel")
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.stopRequested)
                .accessibilityIdentifier("native.analysis.cancel")
            }
        }

        private var context: some View {
            Section {
                if let read = ledger.financialRead {
                    ForEach(read.ledger.units.filter { $0.metadata.state.isActive }, id: \.id) { unit in
                        Toggle(isOn: selection(unit.id)) {
                            VStack(alignment: .leading) {
                                Text(
                                    verbatim: NativeAnalysisAccountPresentation.name(
                                        read.ledger.accounts.first(where: { $0.id == unit.account.id })?.name ?? "",
                                        hidden: hidden, locale: locale))
                                Text(verbatim: unit.currency.code).font(.caption).foregroundStyle(Color.primary)
                            }
                        }
                        .accessibilityIdentifier("native.analysis.unit.\(unit.id.rawValue)")
                        .disabled(disclosure?.requiresReveal([unit.id]) ?? true)
                    }
                }
                if hiddenChoicesNeedReveal { revealAccounts }
                DatePicker(selection: $date, in: ...Date(), displayedComponents: .date) { Text.shell("Balance date") }
                NativeAnalysisQuestionMenu(question: $question)
                if question == .spending {
                    NativeSpendingPeriodPicker(choice: $period, start: $periodStart, cutoff: date)
                }
                Toggle(isOn: $consent) { NativeAnalysisConsentLabel(question: question) }
                    .accessibilityIdentifier("native.analysis.consent")
                primary(
                    "Review account context", id: "native.analysis.review",
                    enabled: consent && !units.isEmpty && ready && !selectedNeedsReveal,
                    action: review)
            } header: {
                Text.shell("Choose account context").accessibilityIdentifier("native.analysis.context")
                    .id("native.analysis.context")
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    if units.isEmpty { Text.shell("Choose at least one account.") }
                    NativeAnalysisConsentFooter(question: question)
                }
            }
            .disabled(busy)
        }

        private var revealAccounts: some View {
            VStack(alignment: .leading, spacing: 8) {
                Text.shell("Multiple accounts use this currency. Show account details to choose the right account.")
                Button {
                    shell.setAmountsHidden(false)
                } label: {
                    Text.shell("Show account details")
                }
                .buttonStyle(.actionCapsule)
                .disabled(busy).accessibilityIdentifier("native.analysis.revealAccounts")
            }
        }
    }

    extension AskAIPage {
        private var failure: some View {
            Section {
                failureText
                if let session, let recovery = session.recovery, case .request(let reason) = session.failure {
                    NativeAnalysisRecoveryButton(recovery: recovery, failure: reason, action: recover).disabled(busy)
                } else if session?.failure != .request(.cancelled), session?.failure != .request(.unsupportedLanguage) {
                    Button(action: reload) { Text.shell("Check again") }.disabled(busy).buttonStyle(.actionCapsule)
                }
            }
        }

        @ViewBuilder private var failureText: some View {
            if case .request(let reason) = session?.failure, NativeAnalysisCloudFailureText.key(reason) != nil {
                NativeAnalysisCloudFailureText(failure: reason)
            } else if case .request(let reason) = session?.failure, reason.isDeviceState || reason == .analysisOff {
                Text.shell(LocalizedStringKey(reason.readinessKey))
            } else if session?.failure == .request(.cancelled) {
                Text.shell("Canceled. Nothing changed.").accessibilityIdentifier("native.analysis.cancelled")
            } else if session?.failure == .request(.mixedCurrencies) {
                Text.shell("Choose accounts in one currency, or set a reporting currency in Settings.")
                    .accessibilityIdentifier("native.analysis.mixedCurrencies")
            } else {
                Text.shell(
                    session?.failure == .historyUnavailable
                        ? "History could not be opened. Try again."
                        : "Account context could not be reviewed. Check accounts and access.")
            }
        }

        private func recover(_ recovery: NativeAnalysisRecovery) {
            switch recovery {
            case .tryAgain: retry()
            case .reviewAgain: reviewAgain()
            case .changeContext: invalidate()
            case .chooseRoute, .replaceKey: routeSettings = true
            case .checkAgain: reload()
            }
        }

        /// A consent for one route does not carry over to a route that the person just chose.
        private func routeSettingsClosed() {
            let before = session?.readiness
            Task {
                await session?.load(spaceID: ledger.spaceID, language: language)
                if session?.readiness != before { consent = false }
            }
        }

        /// The retained context as a new run on the current route. The form can be empty after the page opens again.
        private func repeatedRequest() -> NativeAccountAnalysisRequest? {
            guard let prior = session?.retainedRequest, let read = ledger.financialRead,
                case .available(let model) = session?.readiness
            else { return nil }
            return try? NativeAnalysisConsent.request(
                read: read, units: prior.selectedUnits, cutoff: prior.cutoff, language: prior.language,
                question: prior.question, model: model, spending: prior.spending)
        }

        private func retry() {
            guard let session, let disclosure, let request = repeatedRequest() else { invalid = true; return }
            Task {
                let finished = await session.retry(request, disclosure: disclosure)
                if !finished, session.failure == nil { invalid = true }
            }
        }

        /// Opens the review of the same context on the current route. Nothing is sent until Generate summary.
        private func reviewAgain() {
            Task {
                guard let session else { return }
                await session.load(spaceID: ledger.spaceID, language: language)
                let request = repeatedRequest()
                if let disclosure, let request, await session.review(request, disclosure: disclosure) { return }
                if session.failure == nil || session.retainedRequest != nil { invalidate() }
            }
        }

        /// The chosen period, with the reporting currency and the rates of Settings for accounts in several
        /// currencies. The reviewed request keeps these rates.
        private var spendingRequest: NativeSpendingRequest? {
            guard question == .spending else { return nil }
            let preferences = currencySession?.value
            // A start day that is not a calendar day gives no request, so the review shows a failure.
            guard let chosen = period.period(start: periodStart) else { return nil }
            return .init(
                period: chosen, currency: preferences?.reportingCurrency,
                rates: preferences?.activeRates ?? [])
        }
        private func selection(_ id: EntityID<AccountUnit>) -> Binding<Bool> {
            .init(
                get: { units.contains(id) },
                set: { selected in if selected { units.insert(id) } else { units.remove(id) } })
        }
        private func invalidate() { consent = false; invalid = false; session?.clearReview() }
        private func reload() { Task { await session?.load(spaceID: ledger.spaceID, language: language) } }
        private func retryHistory() { Task { await session?.retryHistory() } }
        private func review() {
            guard let disclosure, let request = chosenRequest() else { return }
            Task { await session?.review(request, disclosure: disclosure) }
        }
        private func chosenRequest() -> NativeAccountAnalysisRequest? {
            guard consent, !selectedNeedsReveal, let read = ledger.financialRead,
                let cutoff = NativeAnalysisConsent.day(date), case .available(let model) = session?.readiness
            else { return nil }
            if question == .spending, spendingRequest == nil { invalid = true; return nil }
            do {
                return try NativeAnalysisConsent.request(
                    read: read, units: units, cutoff: cutoff, language: language, question: question, model: model,
                    spending: spendingRequest)
            } catch {
                invalid = true
                return nil
            }
        }
        private func primary(
            _ key: String, id: String, enabled: Bool = true, action: @escaping () -> Void
        ) -> some View {
            Button(action: action) {
                Text.shell(LocalizedStringKey(key)).font(.headline.weight(.bold)).foregroundStyle(
                    ShellTint.ink(for: palette))
            }
            .buttonStyle(.borderedProminent).disabled(!enabled || busy).accessibilityIdentifier(id)
        }
    }

    /// AI analysis settings over Ask AI, with the Close control of the settings page.
    private struct NativeAIRouteSheet: View {
        @Environment(\.dismiss) private var dismiss
        var body: some View {
            NavigationStack { NativeSettingsPage(kind: .aiAnalysis) }
                .environment(\.settingsSheetDismiss, dismiss)
        }
    }
#endif
