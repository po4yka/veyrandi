#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The free conversation. A reply shows only after the app checks it, and it changes no record until Apply.
    struct AskAIPage: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeAnalysisSession) private var session
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        /// A choice made on this page; without one, the page keeps the session choice or follows the interface.
        @State private var chosenLanguage: NativeAnalysisLanguage?
        @State private var draft = ""
        @State private var period = NativeSpendingPeriodChoice.month
        @State private var periodStart = Calendar.current.date(byAdding: .day, value: -13, to: Date()) ?? Date()
        /// Nil keeps every active account in scope.
        @State private var chosenUnits: Set<EntityID<AccountUnit>>?
        @State private var invalid = false
        @State private var scopeSheet = false
        @State private var reviewSheet = false
        @State private var evidence: NativeConversationEvidenceItem?
        @State private var previewRun: EntityID<AnalysisRun>?
        @State private var routeSettings = false
        @State private var voiceSheet = false
        @Environment(\.nativeCaptureServices) private var capture
        @FocusState private var composing: Bool

        private var language: NativeAnalysisLanguage {
            chosenLanguage ?? session?.language ?? (locale.language.languageCode == .russian ? .russian : .english)
        }

        private var languageChoice: Binding<NativeAnalysisLanguage> {
            Binding(get: { language }, set: { chosenLanguage = $0 })
        }

        private var busy: Bool { session?.isLoading == true || session?.isRunning == true }
        private var isCloudRoute: Bool {
            if case .available(let info) = session?.readiness { info.provider != nil } else { false }
        }
        private var ready: Bool { if case .available = session?.readiness { true } else { false } }

        private var disclosure: NativeAnalysisAccountDisclosure? {
            ledger.financialRead.map { .init(read: $0, hidden: hidden) }
        }

        private var activeUnits: Set<EntityID<AccountUnit>> {
            Set(ledger.financialRead?.ledger.units.filter { $0.metadata.state.isActive }.map(\.id) ?? [])
        }

        private var units: Set<EntityID<AccountUnit>> { (chosenUnits ?? activeUnits).intersection(activeUnits) }
        private var unitsBinding: Binding<Set<EntityID<AccountUnit>>> {
            Binding(get: { units }, set: { chosenUnits = $0 })
        }
        private var needsReveal: Bool { disclosure?.requiresReveal(units) ?? true }

        private var canSend: Bool {
            ready && !busy && !units.isEmpty && !needsReveal
                && !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }

        var body: some View {
            ScrollViewReader { proxy in
                content
                    .onChange(of: session?.turns.count) {
                        if let last = session?.turns.last { proxy.scrollTo(last.prepared.request.run.id, anchor: .top) }
                    }
                    .onChange(of: session?.isRunning) {
                        if session?.isRunning == true { proxy.scrollTo("native.analysis.progress", anchor: .bottom) }
                    }
            }
            .navigationTitle(Text.shell("Ask AI"))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                if session?.thread != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            session?.startNewThread()
                        } label: {
                            Label {
                                Text.shell("New thread")
                            } icon: {
                                Image(systemName: "square.and.pencil")
                            }
                        }
                        .disabled(busy)
                        .accessibilityIdentifier("native.analysis.newThread")
                    }
                }
            }
            .safeAreaInset(edge: .bottom) { if session?.readiness != .unavailable(.analysisOff) { composer } }
            .task {
                await session?.load(spaceID: ledger.spaceID, language: language)
                takePendingReview()
            }
            .onChange(of: shell.pendingAIReview) { takePendingReview() }
            .onChange(of: chosenLanguage) {
                invalidate(); reload()
            }
            .onChange(of: scenePhase) { _, phase in if phase != .active { session?.cancel() } }
            .onChange(of: shell.path(for: .analytics)) { _, path in
                if !path.contains(.analytics(.askAI)) { session?.cancel() }
            }
            .sheet(isPresented: $routeSettings, onDismiss: reload) { NativeAIRouteSheet() }
            .sheet(isPresented: $scopeSheet) {
                NativeConversationScopeSheet(
                    units: unitsBinding, period: $period, start: $periodStart, disclosure: disclosure)
            }
            .sheet(isPresented: $reviewSheet) { reviewContent }
            .sheet(isPresented: $voiceSheet) {
                NativeAskByVoiceSheet(
                    onDevice: !isCloudRoute,
                    ask: { text in
                        draft = text
                        if canSend { send() }
                    },
                    type: { composing = true })
            }
            .sheet(item: $evidence) { NativeConversationEvidenceSheet(item: $0) }
            .sheet(item: previewBinding) { item in
                NativeChangePreviewSheet(record: item.record, changes: item.record.answer?.changes ?? [])
            }
        }

        private var content: some View {
            List {
                if let session {
                    NativeAnalysisReadinessSection(session: session, language: languageChoice, recover: recover)
                    Section {
                        scopeCapsule; if needsReveal, !units.isEmpty { revealAccounts }
                    }
                    if session.threadRestarted {
                        Text.shell("New thread. The records, scope or route changed.")
                            .font(.footnote).accessibilityIdentifier("native.analysis.threadRestarted")
                    }
                    ForEach(session.turns, id: \.prepared.request.run.id) { record in
                        Section {
                            NativeConversationTurn(
                                record: record, openEvidence: { evidence = $0 },
                                openPreview: { previewRun = record.prepared.request.run.id })
                            if record.prepared.request.run.id == session.turns.last?.prepared.request.run.id,
                                let recovery = session.recovery, let failure = record.failure
                            {
                                NativeAnalysisRecoveryButton(recovery: recovery, failure: failure, action: recover)
                                    .disabled(busy)
                            }
                        }
                        .id(record.prepared.request.run.id)
                    }
                    if session.isRunning { running(session) }
                    if case .withheld = session.delivery, let delivery = session.delivery {
                        NativeAnalysisDeliverySection(delivery: delivery)
                    }
                    if case .historyUnsaved = session.delivery, let delivery = session.delivery {
                        NativeAnalysisDeliverySection(delivery: delivery, retry: retryHistory)
                    }
                    if session.failure != nil || invalid { failure }
                    NativeAnalysisHistorySection(session: session)
                } else {
                    Text.shell("Analysis could not be opened.")
                }
            }
        }

        private var scopeCapsule: some View {
            Button {
                scopeSheet = true
            } label: {
                HStack(spacing: 6) {
                    Text.shell(period.title)
                    Text(verbatim: "·").accessibilityHidden(true)
                    Text.shell("Accounts: \(units.count)")
                    Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
            }
            .disabled(busy)
            .accessibilityIdentifier("native.analysis.scope")
        }

        @ViewBuilder private var reviewContent: some View {
            if let session, let prepared = session.prepared {
                NativeConversationRequestReview(
                    prepared: prepared, pricing: session.pricing,
                    send: {
                        reviewSheet = false
                        perform()
                    },
                    cancel: {
                        reviewSheet = false
                        session.clearReview()
                    })
            }
        }

        private struct PreviewItem: Identifiable {
            let record: NativeAnalysisRecord
            var id: EntityID<AnalysisRun> { record.prepared.request.run.id }
        }

        private var previewBinding: Binding<PreviewItem?> {
            Binding(
                get: {
                    previewRun.flatMap { id in
                        session?.turns.first { $0.prepared.request.run.id == id }.map(PreviewItem.init)
                    }
                },
                set: { previewRun = $0?.id })
        }
    }

    extension AskAIPage {
        private var composer: some View {
            HStack(alignment: .bottom, spacing: 8) {
                TextField(text: $draft, axis: .vertical) { Text.shell("Ask about your money") }
                    .lineLimit(1...5)
                    .focused($composing)
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 14).padding(.vertical, 10)
                    .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .disabled(session == nil || !ready)
                    .accessibilityIdentifier("native.analysis.composer")
                if capture?.transcriber != nil {
                    Button {
                        composing = false
                        voiceSheet = true
                    } label: {
                        Image(systemName: "mic").font(.title3).foregroundStyle(.secondary)
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .disabled(session == nil || !ready || busy)
                    .accessibilityLabel(Text.shell("Ask by voice"))
                    .accessibilityIdentifier("native.analysis.voice.open")
                }
                Button(action: send) {
                    Image(systemName: "arrow.up.circle.fill").font(.largeTitle).symbolRenderingMode(.hierarchical)
                }
                .disabled(!canSend)
                .accessibilityLabel(Text.shell("Send"))
                .accessibilityIdentifier("native.analysis.send")
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
            .background(.bar)
        }

        private func running(_ session: NativeAnalysisSession) -> some View {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    ThinkingOrbStatusRow(
                        state: .weaving, label: runningLabel(session),
                        isActive: !session.stopRequested,
                        onCancel: session.stopRequested ? nil : { session.cancel() }
                    )
                    .accessibilityIdentifier("native.analysis.progress")
                    if session.attempt > 1 {
                        Text.shell("Attempt \(session.attempt)").font(.footnote)
                            .accessibilityIdentifier("native.analysis.attempt")
                    }
                }
                .id("native.analysis.progress")
            }
        }

        private func runningLabel(_ session: NativeAnalysisSession) -> LocalizedStringResource {
            let bundle = LocalizedStringResource.BundleDescription.atURL(
                VeyrandiTypography.localizationBundle.bundleURL)
            if session.stopRequested { return LocalizedStringResource("Stopping…", bundle: bundle) }
            if case .available(let info) = session.readiness, let provider = info.provider {
                return LocalizedStringResource("Waiting for \(provider.name)", bundle: bundle)
            }
            return LocalizedStringResource("Generating on this device", bundle: bundle)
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
                        : "The question could not be sent. Check the accounts and access.")
            }
        }

        private func recover(_ recovery: NativeAnalysisRecovery) {
            switch recovery {
            case .tryAgain: retry(retrying: true)
            case .reviewAgain: reviewAgain()
            case .changeContext:
                if let text = session?.retainedRequest?.conversation.question { draft = text }
                scopeSheet = true
            case .chooseRoute, .replaceKey: routeSettings = true
            case .checkAgain: reload()
            }
        }

        /// The draft leaves the composer only when the run starts. A failure before the run saved returns it.
        private func perform() {
            guard let session, let disclosure else { return }
            let sent = draft
            draft = ""
            Task {
                await session.performReviewed(disclosure: disclosure)
                if case .request = session.failure, draft.isEmpty { draft = sent }
            }
        }

        private func send() {
            guard canSend else { return }
            composing = false
            submit(draft.trimmingCharacters(in: .whitespacesAndNewlines), retrying: false)
        }

        /// A periodic review from Settings starts its own thread over its period. The period's completed run opens
        /// instead, so one period never sends twice.
        private func takePendingReview() {
            guard let pending = shell.pendingAIReview, let session, ready, !busy else { return }
            shell.pendingAIReview = nil
            let mark = NativeAIReviewMark(policy: pending.policy, period: pending.period)
            if let done = session.history.first(where: {
                $0.prepared.request.review == mark && $0.state == .validated
            }) {
                shell.open(.analytics(.historyRun(runID: done.prepared.request.run.id.rawValue)))
                return
            }
            session.startNewThread()
            period = .since
            periodStart = NativeFinancialDay.display(pending.period) ?? Date()
            let question = Localizer(locale: locale)(
                pending.monthly ? "Review my finances for this month." : "Review my finances for this week.")
            submit(question, retrying: false, review: mark)
        }

        /// Each question, also a retry, is a new run: the device route runs it and a cloud route reviews it first.
        private func submit(_ text: String, retrying: Bool, review: NativeAIReviewMark? = nil) {
            guard let session, let disclosure else { return }
            Task {
                let reviewed = await session.ask(disclosure: disclosure, retrying: retrying) { thread in
                    try request(question: text, thread: thread, review: review)
                }
                guard reviewed else {
                    draft = text
                    if session.failure == nil { invalid = true }
                    return
                }
                draft = text
                invalid = false
                if session.prepared?.model.provider == nil { perform() } else { reviewSheet = true }
            }
        }

        /// The chosen period, with the reporting currency and the rates of Settings for accounts in several
        /// currencies. The reviewed request keeps these rates.
        private func request(
            question: String, thread: EntityID<AIConversation>?, review: NativeAIReviewMark?
        ) throws -> NativeAccountAnalysisRequest {
            guard let read = ledger.financialRead, let cutoff = NativeAnalysisConsent.day(Date()),
                let chosen = period.period(start: periodStart), case .available(let model) = session?.readiness
            else { throw NativeAnalysisFailure.invalidScope }
            let preferences = currencySession?.value
            return try NativeAnalysisConsent.request(
                read: read, units: units, cutoff: cutoff, language: language, model: model,
                spending: .init(
                    period: chosen, currency: preferences?.reportingCurrency, rates: preferences?.activeRates ?? []),
                conversation: .init(question: question), thread: thread, review: review)
        }

        /// The question of the failure on screen. A retry reads the current records and has its own review.
        private func retry(retrying: Bool) {
            guard
                let text = session?.retainedRequest?.conversation.question
                    ?? session?.turns.last?.prepared.request.conversation.question
            else { invalid = true; return }
            submit(text, retrying: retrying, review: session?.retainedRequest?.review)
        }

        /// The route can have changed, so the page reads it again first. Nothing is sent until Send.
        private func reviewAgain() {
            let text = session?.retainedRequest?.conversation.question
            Task {
                await session?.load(spaceID: ledger.spaceID, language: language)
                if let text {
                    submit(text, retrying: false, review: session?.retainedRequest?.review)
                } else {
                    retry(retrying: false)
                }
            }
        }

        private func invalidate() { invalid = false; session?.clearReview() }
        private func reload() { Task { await session?.load(spaceID: ledger.spaceID, language: language) } }
        private func retryHistory() { Task { await session?.retryHistory() } }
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
