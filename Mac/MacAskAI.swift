import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiPresentation

struct MacAskAI: View {
    let ledger: MacLedger
    let request: MacReport.Request
    @Environment(\.dismiss) private var dismiss
    @Environment(\.amountsHidden) private var hidden
    @AppStorage(VeyrandiMacApp.setting("macBookHidden")) private var locked = false
    @Environment(\.locale) private var locale
    @State private var session: NativeAnalysisSession?
    @State private var failed = false
    @State private var attempt = 0

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Ask AI").font(Font.allo(.body, weight: .medium))
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
            }.padding()
            Divider()
            Group {
                if hidden || locked {
                    Text("Amounts hidden")
                } else if let read = ledger.read, !ledger.bookReadFailed,
                    read.basis == request.basis, ledger.currencies == request.preferences
                {
                    if let session {
                        MacAnalysisWorkspace(
                            session: session, read: read, request: request,
                            initialLanguage: locale.language.languageCode == "ru" ? .russian : .english)
                    } else if failed {
                        VStack {
                            Text("Analysis history could not be opened.")
                            Button("Retry") { attempt += 1 }
                        }
                    } else {
                        ProgressView()
                    }
                } else {
                    Text("The book changed. Open Ask AI again.")
                }
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(minWidth: 720, idealWidth: 850, minHeight: 460, idealHeight: 560)
        .task(id: attempt) {
            guard let store = ledger.store, let repository = ledger.repository,
                let book = ledger.books.first(where: { $0.spaceID == request.basis.spaceID })
            else { failed = true; return }
            failed = false
            do {
                let history = try await Self.history(book: book, root: store.root)
                try Task.checkCancellation()
                session = NativeAnalysisSession(
                    service: NativeAnalysisService(
                        repository: repository, model: FoundationModelsAnalysisModel(),
                        history: history, now: Date.init),
                    now: Date.init)
            } catch { failed = true }
        }
        .onDisappear { session?.cancel() }
    }

    @concurrent private static func history(book: NativeLocalBook, root: URL) async throws
        -> SwiftDataAnalysisHistoryStore
    {
        try SwiftDataAnalysisHistoryStore(storeURL: book.storeURL(.analysisHistory, in: root), spaceID: book.spaceID)
    }
}

private struct MacAnalysisWorkspace: View {
    let session: NativeAnalysisSession
    let read: FinancialEngineRead
    let request: MacReport.Request
    let initialLanguage: NativeAnalysisLanguage
    @State private var scope = MacAnalysisScope()
    @State private var question = ""
    @State private var history = false
    @State private var active = false
    @State private var sending = false
    @State private var loaded = false

    private var locked: Bool { sending || session.isLoading || session.isRunning }
    private var unsaved: Bool {
        if case .historyUnsaved = session.delivery { true } else { false }
    }

    var body: some View {
        HSplitView {
            MacAnalysisOptions(scope: $scope, read: read, session: session)
                .frame(minWidth: 222, idealWidth: 255, maxWidth: 360)
                .disabled(locked || unsaved)
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Picker("View", selection: $history) {
                        Text("Conversation").tag(false)
                        Text("History").tag(true)
                    }.pickerStyle(.segmented).labelsHidden().fixedSize().disabled(locked || unsaved)
                    Spacer()
                    Button("New conversation", systemImage: "square.and.pencil") {
                        session.startNewThread()
                        history = false
                        question = ""
                    }.disabled(locked || unsaved)
                }
                if history {
                    MacAnalysisHistory(session: session, basis: read.basis)
                } else {
                    turns
                    composer
                }
            }.padding().frame(minWidth: 440, maxWidth: .infinity)
        }
        .task {
            active = true
            if !loaded {
                scope.language = initialLanguage
                scope.units = Set(
                    NativeAnalysisAccountDisclosure.eligibleUnits(in: read, includingArchived: false).map(\.id))
                loaded = true
            }
            await session.load(spaceID: read.basis.spaceID, language: scope.language)
        }
        .onDisappear {
            active = false; session.cancel()
        }
    }

    private var turns: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                if session.threadRestarted { Text("The context changed. A new conversation started.") }
                if session.turns.isEmpty && !locked {
                    Text("Ask about balances or spending in the selected accounts.").foregroundStyle(.secondary)
                }
                ForEach(session.turns, id: \.prepared.request.run.id) { record in
                    MacAnalysisAnswer(record: record, basis: read.basis)
                }
                if !session.provisional.isEmpty {
                    Text("Checking the answer…").foregroundStyle(.secondary)
                    ForEach(Array(session.provisional.enumerated()), id: \.offset) { _, text in Text(verbatim: text) }
                }
                if case .withheld = session.delivery { Text("Access changed. The answer is unavailable.") }
                if case .request(let reason) = session.failure { Text(MacAnalysisOptions.message(reason)) }
                if session.failure == .historyUnavailable { Text("Analysis history could not be opened.") }
            }.frame(maxWidth: .infinity, alignment: .leading)
        }.defaultScrollAnchor(.bottom, for: .sizeChanges)
    }

    @ViewBuilder private var composer: some View {
        if unsaved {
            Text("This answer has not been saved to history.")
            Button("Retry saving") { Task { await session.retryHistory() } }.disabled(locked)
        } else if session.isRunning {
            HStack {
                ProgressView().controlSize(.small)
                Button("Stop") { session.cancel() }.disabled(session.stopRequested)
            }
        } else {
            HStack(alignment: .bottom) {
                TextField("Ask a question", text: $question, axis: .vertical).lineLimit(1...5)
                    .textFieldStyle(.roundedBorder).disabled(locked)
                Button("Send", action: send).keyboardShortcut(.return, modifiers: .command)
                    .disabled(!canSend).accessibilityIdentifier("sendAnalysis").id(request)
            }
        }
    }

    private var text: String { question.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var canSend: Bool {
        guard case .available(let model) = session.readiness, model.provider == nil else { return false }
        return active && !locked && !scope.units.isEmpty && !text.isEmpty
            && text.count <= NativeConversationRequest.longestQuestion && session.failure != .historyUnavailable
    }

    private func send() {
        guard canSend, case .available(let model) = session.readiness else { return }
        let questionText = text
        let disclosure = NativeAnalysisAccountDisclosure(read: read, hidden: false)
        let choices = NativeAnalysisConsentChoices(
            units: scope.units, cutoff: request.today, language: scope.language, model: model,
            spending: .init(period: scope.period, currency: request.currency, rates: request.preferences.activeRates),
            instant: Date(), domains: scope.domains)
        sending = true
        Task {
            defer { sending = false }
            guard active,
                await session.ask(
                    disclosure: disclosure,
                    request: { thread in
                        try NativeAnalysisConsent.request(
                            read: read, choices: choices, conversation: .init(question: questionText), thread: thread)
                    }), active, session.prepared?.model == model
            else { return }
            if await session.performReviewed(disclosure: disclosure) { question = "" }
        }
    }
}
