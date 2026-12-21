#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct AskAIPage: View {
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(ShellState.self) var shell
        @Environment(\.nativeAnalysisSession) var session
        @Environment(\.nativeCurrencySession) var currencySession
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.nativeOverviewReferenceDate) var referenceDate
        @Environment(\.amountsHidden) var hidden
        @Environment(\.locale) var locale
        @State private var chosenLanguage: NativeAnalysisLanguage?
        @State var draft = ""
        @State var sentQuestion = ""
        @State var period = NativeSpendingPeriodChoice.month
        @State var cardScope: ShellAIScopeRequest?
        @State var chosenStart: Date?
        @State var chosenUnits: Set<EntityID<AccountUnit>>?
        @State var domains: Set<NativeConversationDomain> = []
        @State var invalid = false
        @State var scopeSheet = false
        @State var reviewSheet = false
        @State private var evidence: NativeConversationEvidenceItem?
        @State private var previewRun: EntityID<AnalysisRun>?
        @State var routeSettings = false
        @State private var voiceSheet = false
        @State var runsOpen = false
        @Environment(\.nativeCaptureServices) private var capture
        @FocusState var composing: Bool
        @Environment(\.nativeRecordUndoBannerHeight) private var undoHeight

        var language: NativeAnalysisLanguage {
            chosenLanguage ?? session?.language ?? (locale.language.languageCode == .russian ? .russian : .english)
        }

        private var languageChoice: Binding<NativeAnalysisLanguage> {
            Binding(get: { language }, set: { chosenLanguage = $0 })
        }

        var busy: Bool { session?.isLoading == true || session?.isRunning == true }
        private var isCloudRoute: Bool {
            if case .available(let info) = session?.readiness { info.provider != nil } else { false }
        }
        var ready: Bool { if case .available = session?.readiness { true } else { false } }

        var disclosure: NativeAnalysisAccountDisclosure? {
            ledger.financialRead.map {
                .init(
                    read: $0, hidden: hidden,
                    includingArchived: cardScope?.spending.period.includesHistoricalAccounts == true)
            }
        }

        private var activeUnits: Set<EntityID<AccountUnit>> {
            guard let read = ledger.financialRead else { return [] }
            return Set(NativeAnalysisAccountDisclosure.eligibleUnits(in: read, includingArchived: false).map(\.id))
        }

        var units: Set<EntityID<AccountUnit>> {
            if let cardScope { return chosenUnits ?? cardScope.units }
            return (chosenUnits ?? activeUnits).intersection(activeUnits)
        }
        private var unitsBinding: Binding<Set<EntityID<AccountUnit>>> {
            Binding(get: { units }, set: { chosenUnits = $0 })
        }
        var periodStart: Date {
            let now = ledger.now()
            return chosenStart ?? Calendar.current.date(byAdding: .day, value: -13, to: now) ?? now
        }
        private var startBinding: Binding<Date> { Binding(get: { periodStart }, set: { chosenStart = $0 }) }
        private var needsReveal: Bool { disclosure?.requiresReveal(units) ?? true }

        var canSend: Bool {
            ready && !busy && (!units.isEmpty || cardScope?.spending.period.requiresAccounts == false) && !needsReveal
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
                takePendingScope()
            }
            .onChange(of: shell.pendingAIReview) { takePendingReview() }
            .onChange(of: availableScope) { takePendingScope() }
            .navigationDestination(isPresented: $runsOpen) { NativeAnalysisRunsPage() }
            .onChange(of: chosenLanguage) {
                invalidate(); reload()
            }
            .onChange(of: scenePhase) { _, phase in if phase != .active { session?.cancel() } }
            .onChange(of: shell.path(for: .analytics)) { _, path in
                if !path.contains(.analytics(.askAI)) {
                    shell.pendingAIScope = nil
                    session?.cancel()
                }
            }
            .sheet(isPresented: $routeSettings, onDismiss: reload) { NativeAIRouteSheet() }
            .sheet(isPresented: $scopeSheet) {
                NativeConversationScopeSheet(
                    units: unitsBinding, period: $period, start: startBinding,
                    domains: $domains, cardScope: $cardScope, disclosure: disclosure)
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
            LumenList {
                if let session {
                    if cardScope != nil { scopeSection }
                    NativeAnalysisReadinessSection(
                        session: session, language: languageChoice, recover: recover, openRuns: { runsOpen = true })
                    if cardScope == nil { scopeSection }
                    if session.threadRestarted {
                        Text.shell("New thread. The records, scope or route changed.")
                            .font(Font.allo(.footnote)).accessibilityIdentifier("native.analysis.threadRestarted")
                    }
                    turns(session)
                    if session.isRunning { AskAIRunningSection(session: session) }
                    if case .withheld = session.delivery, let delivery = session.delivery {
                        NativeAnalysisDeliverySection(delivery: delivery)
                    }
                    if case .historyUnsaved = session.delivery, let delivery = session.delivery {
                        NativeAnalysisDeliverySection(delivery: delivery, retry: retryHistory)
                    }
                    if session.failure != nil || invalid { failure }
                    if cardScope == nil, session.turns.isEmpty, ready, !busy, session.failure == nil {
                        AskAISuggestionsSection(
                            units: units, period: period.period(start: periodStart),
                            enabled: !units.isEmpty && !needsReveal
                        ) { suggestion, question in
                            if let domain = suggestion.domain { domains.insert(domain) }
                            draft = question
                            send()
                        }
                    }
                } else {
                    Text.shell("Analysis could not be opened.").lumenOpenRows()
                }
            }
        }

    }

    extension AskAIPage {
        private var scopeSection: some View {
            Section {
                scopeCapsule
                if needsReveal, !units.isEmpty { revealAccounts }
            }
        }

        private var scopeCapsule: some View {
            Button {
                scopeSheet = true
            } label: {
                HStack(spacing: 6) {
                    if let cardScope {
                        NativeCardScopeLabel(
                            period: cardScope.spending.period, current: cardScope.current, previous: cardScope.previous,
                            accounts: units.count)
                    } else {
                        Text.shell(period.title)
                        Text(verbatim: "·").accessibilityHidden(true)
                        Text.shell("Accounts: \(units.count)")
                    }
                    Image(systemName: "chevron.forward").font(Font.allo(.footnote, weight: .medium))
                        .foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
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

        private var previewBinding: Binding<AskAIPreviewItem?> {
            Binding(
                get: {
                    previewRun.flatMap { id in
                        session?.turns.first { $0.prepared.request.run.id == id }.map(AskAIPreviewItem.init)
                    }
                },
                set: { previewRun = $0?.id })
        }
    }

    extension AskAIPage {
        private func turns(_ session: NativeAnalysisSession) -> some View {
            ForEach(session.turns, id: \.prepared.request.run.id) { record in
                Section {
                    let last = record.prepared.request.run.id == session.turns.last?.prepared.request.run.id
                    NativeConversationTurn(
                        record: record, openEvidence: { evidence = $0 },
                        openPreview: { previewRun = record.prepared.request.run.id }, scope: turnScope,
                        askAgain: last && !busy ? { shell.askAbout(.init(restoring: record.prepared)) } : nil)
                    if record.prepared.request.run.id == session.turns.last?.prepared.request.run.id,
                        let recovery = session.recovery, let failure = record.failure
                    {
                        NativeAnalysisRecoveryButton(recovery: recovery, failure: failure, action: recover)
                            .disabled(busy)
                    }
                }
                .lumenSectionID(record.prepared.request.run.id)
            }
        }

        private var turnScope: AskAITurnScope? {
            (cardScope?.spending.period ?? period.period(start: periodStart)).map {
                .init(units: units, period: $0, domains: domains)
            }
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
        private var composer: some View {
            HStack(alignment: .bottom, spacing: 8) {
                TextField(text: $draft, axis: .vertical) {
                    Text.shell("Ask about your money").foregroundStyle(Lumen.secondaryInk)
                }
                .lineLimit(1...5).focused($composing).textFieldStyle(.plain)
                .padding(.leading, 16).padding(.vertical, 12)
                .disabled(session == nil || !ready)
                .accessibilityIdentifier("native.analysis.composer")
                if capture?.transcriber != nil {
                    Button {
                        composing = false; voiceSheet = true
                    } label: {
                        Image(systemName: "mic").font(.title3).foregroundStyle(Lumen.secondaryInk)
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
            .padding(.trailing, 4).padding(.vertical, 4).lumenFloating(.block)
            .padding(.horizontal, 16).padding(.bottom, 8 + undoHeight)
        }

    }
#endif
