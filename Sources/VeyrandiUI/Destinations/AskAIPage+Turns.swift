#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension AskAIPage {
        var failure: some View {
            Section {
                AskAIFailureText(failure: session?.failure)
                if session?.failure == .request(.missingExchangeRate) {
                    Button {
                        shell.present(.settings, from: "native.analysis.addRate")
                    } label: {
                        Text.shell("Currency and rates")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.analysis.addRate")
                }
                if cardScope?.spending.period.workComparison != nil, session?.failure == .request(.staleReview) {
                    Button {
                        shell.setPath([], for: .overview)
                        shell.selection = .overview
                    } label: {
                        Text.shell("Overview")
                    }
                    .buttonStyle(.actionCapsule)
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
                if !hidden, draft.isEmpty, let text = session?.retainedRequest?.conversation.question { draft = text }
                scopeSheet = true
            case .chooseRoute, .replaceKey: routeSettings = true
            case .checkAgain: reload()
            }
        }

        func perform() {
            guard let session, let disclosure else { return }
            let sent = sentQuestion
            if draft.trimmingCharacters(in: .whitespacesAndNewlines) == sent { draft = "" }
            asked = session.prepared.map { .init(run: $0.request.run.id, question: sent, card: askedCard) }
            Task {
                await session.performReviewed(disclosure: disclosure)
                let answered = session.turns.contains {
                    $0.prepared.request.run.id == asked?.run && $0.answer != nil
                }
                if asked?.landed == true || !answered { asked = nil }
                if case .request = session.failure, !hidden, draft.isEmpty { draft = sent }
            }
        }

        func send() {
            guard canSend else { return }
            shell.pendingAIScope = nil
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

        var availableScope: ShellAIScopeRequest? {
            guard session != nil else { return nil }
            return shell.pendingAIScope?.available(busy: busy, ready: ready, read: ledger.financialRead, hidden: hidden)
        }

        func takePendingScope() {
            guard let pending = availableScope, let session else { return }
            shell.pendingAIScope = nil
            session.startNewThread()
            cardScope = pending
            chosenUnits = pending.units
            domains = pending.domains
            period = .month
            chosenStart = nil
            invalid = false
            reviewSheet = false
            draft = ""
            composing = pending.repeatedQuestion == nil
            if let question = pending.repeatedQuestion {
                runsOpen = false
                submit(question, retrying: false)
            }
        }

        func submit(_ text: String, retrying: Bool, review: NativeAIReviewMark? = nil, card: Int? = nil) {
            guard let session, let disclosure else { return }
            askedCard = card
            Task {
                var reviewScope = false
                let reviewed = await session.ask(disclosure: disclosure, retrying: retrying) { thread in
                    let candidate = try request(question: text, thread: thread, review: review)
                    reviewScope = try cardScope?.requiresNewReview(for: disclosure.basis) ?? false
                    if let cardScope, cardScope.spending.rates != candidate.spending.rates { reviewScope = true }
                    return candidate
                }
                sentQuestion = text
                guard reviewed else {
                    if !hidden, draft.isEmpty { draft = text }
                    if session.failure == nil { invalid = true }
                    return
                }
                invalid = false
                if session.needsReview || reviewScope { reviewSheet = true } else { perform() }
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
            let preferences = currencySession?.value
            let choices = NativeAnalysisConsentChoices(
                units: units, cutoff: cutoff, language: language, model: model,
                spending: cardScope?.spendingForReview(rates: preferences?.activeRates ?? [])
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
            let text =
                session?.retainedRequest?.conversation.question
                ?? (draft.isEmpty ? cardScope?.repeatedQuestion : draft)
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
