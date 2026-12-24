#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    extension AskAIPage {
        var records: [NativeAnalysisRecord] {
            guard let session else { return [] }
            guard session.isRunning, let asked else { return session.turns }
            let unfinished: Set<AnalysisRunState> = [.preparing, .authorized, .generating, .provisional]
            return session.turns.filter {
                $0.prepared.request.run.id != asked.run || !unfinished.contains($0.state)
            }
        }

        var pending: AskAIAsked? {
            guard let asked, session?.isRunning == true,
                !records.contains(where: { $0.prepared.request.run.id == asked.run })
            else { return nil }
            return asked
        }

        static var openingID: String { "native.analysis.opening" }
        static var progressID: String { "native.analysis.progress" }

        private var say: Localizer { NativeAskAISuggestionText.localizer(said ?? language, interface: locale) }

        func opening(_ session: NativeAnalysisSession) -> some View {
            Section {
                AskAIOpening(
                    session: session, content: openingContent(session), conversing: !records.isEmpty,
                    moves: known, asked: pending,
                    language: said ?? language, say: say,
                    actions: .init(recover: recover, tryEnglish: { chosenLanguage = .english }),
                    choose: ask, arrive: provisionalArrival
                ) {
                    VStack(alignment: .leading, spacing: 4) {
                        scopeButton
                        if textSize.isAccessibilitySize { pathLine }
                    }
                } reveal: {
                    if needsReveal, !units.isEmpty { revealAccounts }
                }
                .listRowInsets(EdgeInsets())
                .lumenOpenRows()
            }
            .lumenSectionID(Self.openingID)
        }

        private func openingContent(_ session: NativeAnalysisSession) -> AskAIOpeningContent {
            guard cardScope == nil, records.isEmpty, session.failure == nil,
                let read = ledger.financialRead
            else { return .scopeOnly }
            if activeUnits.isEmpty || !read.ledger.events.contains(where: \.metadata.state.isActive) {
                return .noRecords
            }
            if units.isEmpty { return .noAccounts }
            guard let chosen = period.period(start: periodStart),
                let cutoff = NativeAnalysisConsent.day(ledger.instant(referenceDate))
            else { return .scopeOnly }
            let preferences = currencySession?.value
            let spending = NativeSpendingRequest(
                period: chosen, currency: preferences?.reportingCurrency, rates: preferences?.activeRates ?? [])
            return .questions(
                NativeAskAISuggestions.compute(read: read, units: units, cutoff: cutoff, spending: spending),
                enabled: ready && !busy && !needsReveal, awake: ready && !needsReveal)
        }

        private func ask(_ index: Int, _ suggestion: NativeAskAISuggestion) {
            if let domain = suggestion.domain { domains.insert(domain) }
            shell.pendingAIScope = nil
            composing = false
            submit(NativeAskAISuggestionText.sent(suggestion, say: say), retrying: false, card: index)
        }

        private var provisionalArrival: (() -> Void)? {
            asked?.landed == false ? { asked?.landed = true } : nil
        }

        func arrival(of run: EntityID<AnalysisRun>) -> (() -> Void)? {
            asked?.run == run && asked?.landed == false ? { asked = nil } : nil
        }

        func followUp(_ pending: AskAIAsked, session: NativeAnalysisSession) -> some View {
            Section {
                NativeConversationQuestionBubble(question: pending.question)
                    .accessibilityIdentifier("native.analysis.asked").lumenOpenRows()
                AskAIThinking(session: session, arrive: provisionalArrival) {
                    ThinkingOrb(state: .weaving, isActive: !session.stopRequested)
                }
            }
            .lumenSectionID(Self.progressID)
        }

        @ViewBuilder var pathLine: some View {
            if session != nil, session?.readiness != .unavailable(.analysisOff) {
                AskAIPathLine(
                    path: AskAIPath(session?.readiness), language: language, brief: pending != nil || !records.isEmpty
                ) { routeDetails = true }
            }
        }

        private var scopeButton: some View {
            Button {
                scopeSheet = true
            } label: {
                HStack(spacing: 8) {
                    if let cardScope {
                        NativeCardScopeLabel(
                            period: cardScope.spending.period, current: cardScope.current, previous: cardScope.previous,
                            accounts: units.count)
                    } else {
                        VStack(alignment: .leading, spacing: 4) {
                            Text.shell(period.title).font(Font.allo(.body, weight: .medium))
                            Text.shell("Accounts: \(units.count)").font(Font.allo(.footnote))
                                .foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                    Image(systemName: "chevron.forward").font(Font.allo(.footnote, weight: .medium))
                        .foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
                }
                .foregroundStyle(Color.primary)
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(.lumenPress)
            .disabled(busy)
            .accessibilityIdentifier("native.analysis.scope")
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

        @ToolbarContentBuilder var actions: some ToolbarContent {
            if let session, session.runCount > 0 {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        runsOpen = true
                    } label: {
                        Label {
                            Text.shell("Analysis runs · \(session.runCount)")
                        } icon: {
                            Image(systemName: "clock.arrow.circlepath")
                        }
                    }
                    .tint(Color.primary)
                    .accessibilityIdentifier("native.analysis.runs")
                }
            }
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
                    .tint(Color.primary)
                    .disabled(busy)
                    .accessibilityIdentifier("native.analysis.newThread")
                }
            }
        }
    }
#endif
