#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension AskAIPage {
        var failure: some View {
            Section {
                AskAIFailureText(failure: session?.failure)
                if cardScope?.spending.period.workComparison != nil, session?.failure == .request(.staleReview) {
                    Button {
                        shell.setPath([], for: .overview)
                        shell.selection = .overview
                    } label: {
                        Text.shell("Overview")
                    }
                    .disabled(busy)
                } else if let session, let recovery = session.recovery, case .request(let reason) = session.failure {
                    NativeAnalysisRecoveryButton(recovery: recovery, failure: reason, action: recover).disabled(busy)
                } else if session?.failure != .request(.cancelled), session?.failure != .request(.unsupportedLanguage) {
                    Button(action: reload) { Text.shell("Check again") }.disabled(busy).buttonStyle(.actionCapsule)
                }
            }
        }

        func recover(_ recovery: NativeAnalysisRecovery) {
            switch recovery {
            case .tryAgain: retry(retrying: true)
            case .reviewAgain: reviewAgain()
            case .changeContext:
                if draft.isEmpty, let text = session?.retainedRequest?.conversation.question { draft = text }
                scopeSheet = true
            case .chooseRoute, .replaceKey: routeSettings = true
            case .checkAgain: reload()
            }
        }

        func perform() {
            guard let session, let disclosure else { return }
            let sent = sentQuestion
            if draft.trimmingCharacters(in: .whitespacesAndNewlines) == sent { draft = "" }
            Task {
                await session.performReviewed(disclosure: disclosure)
                if case .request = session.failure, draft.isEmpty { draft = sent }
            }
        }

        func send() {
            guard canSend else { return }
            composing = false
            submit(draft.trimmingCharacters(in: .whitespacesAndNewlines), retrying: false)
        }

        func takePendingReview() {
            guard let pending = shell.pendingAIReview, let session, ready else { return }
            guard !busy else { shell.pendingAIReview = nil; return }
            shell.pendingAIReview = nil
            let mark = NativeAIReviewMark(policy: pending.policy, period: pending.period)
            if let done = session.history.first(where: {
                $0.prepared.request.review == mark && $0.state == .validated
            }) {
                shell.open(.analytics(.historyRun(runID: done.prepared.request.run.id.rawValue)))
                return
            }
            session.startNewThread()
            cardScope = nil
            chosenUnits = nil
            domains = []
            period = .since
            chosenStart = NativeFinancialDay.display(pending.period) ?? ledger.now()
            let question = Localizer(locale: locale)(
                pending.monthly ? "Review my finances for this month." : "Review my finances for this week.")
            submit(question, retrying: false, review: mark)
        }

        func takePendingQuestion() {
            guard let question = shell.pendingAIQuestion else { return }
            takePendingScope()
            runsOpen = false
            guard session != nil, ready, !busy else {
                if busy { shell.pendingAIQuestion = nil }
                return
            }
            shell.pendingAIQuestion = nil
            session?.startNewThread()
            submit(question, retrying: false)
        }

        func askAgain(_ record: NativeAnalysisRecord) {
            submit(record.prepared.request.conversation.question, retrying: false)
        }

        func takePendingScope() {
            guard let pending = shell.pendingAIScope, !busy else { return }
            shell.pendingAIScope = nil
            session?.startNewThread()
            cardScope = pending
            chosenUnits = pending.units
            domains = pending.spending.period.isForecast ? [.subscriptions] : []
            period = .month
            chosenStart = nil
            invalid = false
            reviewSheet = false
            draft = ""
            composing = true
        }

        func submit(_ text: String, retrying: Bool, review: NativeAIReviewMark? = nil) {
            guard let session, let disclosure else { return }
            Task {
                let reviewed = await session.ask(disclosure: disclosure, retrying: retrying) { thread in
                    try request(question: text, thread: thread, review: review)
                }
                sentQuestion = text
                guard reviewed else {
                    if draft.isEmpty { draft = text }
                    if session.failure == nil { invalid = true }
                    return
                }
                invalid = false
                let changed = cardScope.map { $0.basis != disclosure.basis } ?? false
                if session.needsReview || changed { reviewSheet = true } else { perform() }
            }
        }

        func request(
            question: String, thread: EntityID<AIConversation>?, review: NativeAIReviewMark?
        ) throws -> NativeAccountAnalysisRequest {
            guard let read = ledger.financialRead,
                let cutoff = cardScope?.cutoff ?? NativeAnalysisConsent.day(ledger.instant(referenceDate)),
                let chosen = cardScope?.spending.period ?? period.period(start: periodStart),
                case .available(let model) = session?.readiness
            else { throw NativeAnalysisFailure.invalidScope }
            _ = try cardScope?.requiresNewReview(for: read.basis)
            let preferences = currencySession?.value
            let choices = NativeAnalysisConsentChoices(
                units: units, cutoff: cutoff, language: language, model: model,
                spending: cardScope?.spending
                    ?? .init(
                        period: chosen, currency: preferences?.reportingCurrency,
                        rates: preferences?.activeRates ?? []),
                instant: ledger.now(), domains: domains)
            return try NativeAnalysisConsent.request(
                read: read, choices: choices, conversation: .init(question: question), thread: thread,
                review: review)
        }

        func retry(retrying: Bool) {
            guard
                let text = session?.retainedRequest?.conversation.question
                    ?? session?.turns.last?.prepared.request.conversation.question
            else { invalid = true; return }
            submit(text, retrying: retrying, review: session?.retainedRequest?.review)
        }

        func reviewAgain() {
            let text = session?.retainedRequest?.conversation.question ?? (draft.isEmpty ? nil : draft)
            Task {
                await ledger.load()
                guard ledger.failure == nil else { return }
                await session?.load(spaceID: ledger.spaceID, language: language)
                if let text {
                    submit(text, retrying: false, review: session?.retainedRequest?.review)
                } else {
                    retry(retrying: false)
                }
            }
        }

        func invalidate() { invalid = false; session?.clearReview() }
        func reload() { Task { await session?.load(spaceID: ledger.spaceID, language: language) } }
        func retryHistory() { Task { await session?.retryHistory() } }
    }
#endif
