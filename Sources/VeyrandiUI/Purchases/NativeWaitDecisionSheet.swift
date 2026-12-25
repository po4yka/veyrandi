#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeWaitDecisionSheet: View {
        let session: NativePurchaseSession
        let wait: NativePurchaseWait
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currencySession
        @State private var desire = 0
        @State private var reasons: Set<NativeWaitReason> = []
        @State private var adding = false
        @State private var before: Set<EntityID<LedgerEvent>>?
        @State private var failed = false

        var body: some View {
            NavigationStack {
                LumenForm {
                    summary
                    if current.outcome == nil || current.outcome == .skipped || current.outcome == .bought(event: nil) {
                        decisions
                    }
                    if failed { Text.shell("Could not save. Your last change was not kept. Try again.") }
                    if current.outcome == .skipped { NativeMoveToGoalSection(session: session, wait: current) }
                    reopen
                }
                .lumenSheetTitle("Decide")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Done")
                        }
                    }
                }
                .nativeAddSheet(isPresented: $adding, initial: .purchase(seed), onDismiss: buyAdded)
                .onChange(of: ledger.book?.events.count) { _, _ in
                    if !adding { buyAdded() }
                }
            }
        }

        private var seed: NativePurchaseEntrySeed {
            .init(
                amount: hidden ? nil : current.price, currency: current.price.currency, note: current.name,
                category: current.category)
        }

        @ViewBuilder private var reopen: some View {
            if current.outcome != nil, current.canReopen {
                Section {
                    Button {
                        Task {
                            _ = await session.change(
                                wait.id, life: life, ledger: ledger, referenceDate: referenceDate
                            ) { try $0.reopen() }
                        }
                    } label: {
                        Text.shell("Reopen")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(session.isSaving)
                    .accessibilityIdentifier("native.purchases.decide.reopen")
                }
            }
        }

        @PurchaseText private var text

        private var current: NativePurchaseWait { session.book.waits.first { $0.id == wait.id } ?? wait }

        private func amountText(_ value: (shown: String, spoken: String)) -> some View {
            Text(verbatim: value.shown).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                .accessibilityLabel(Text(verbatim: value.spoken))
        }

        @ViewBuilder private var summary: some View {
            Section {
                LabeledContent {
                    amountText(text.amount(current.price))
                } label: {
                    Text(verbatim: NativeNameMask.name(current.name, hidden: hidden))
                }
                LabeledContent {
                    Text(verbatim: text.instant(current.endsAt)).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Wait ends")
                }
                if let start = current.desireAtStart {
                    LabeledContent {
                        Text(verbatim: String(start)).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Desire at the start")
                    }
                }
                outcome
            }
            if current.outcome == nil, let check {
                Section {
                    NativePurchaseCheckAnswer(check: check)
                } header: {
                    Text.shell("Before you buy")
                }
            }
        }
        @ViewBuilder private var outcome: some View {
            if let variance, !hidden {
                LabeledContent {
                    Text(verbatim: text.signed(variance)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Difference from the last price")
                }
            }
            if current.outcome != nil, current.decidedEarly { Text.shell("Decided before the wait ended") }
        }

        @ViewBuilder private var decisions: some View {
            Section {
                LumenPicker(selection: $desire) {
                    Text.shell("Not rated").tag(0)
                    ForEach(1...5, id: \.self) { Text(verbatim: String($0)).tag($0) }
                } label: {
                    Text.shell("How much do you want it now?")
                }
                NativeWaitReasonChips(selection: $reasons)
            } header: {
                Text.shell("Reasons")
            }
            Section {
                ForEach(candidates) { candidate in
                    Button {
                        decide(.bought(event: candidate.event))
                    } label: {
                        LabeledContent {
                            amountText(text.amount(candidate.amount, on: candidate.day))
                        } label: {
                            Text(
                                verbatim: candidate.payee.map { NativeNameMask.name($0, hidden: hidden) }
                                    ?? text.day(candidate.day))
                            Text(verbatim: text.day(candidate.day))
                        }
                    }
                }
                Button {
                    before = Set(ledger.book?.events.map(\.id) ?? [])
                    adding = true
                } label: {
                    Text.shell("Add the record")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.purchases.decide.addNew")
                if current.outcome != .bought(event: nil) {
                    Button {
                        decide(.bought(event: nil))
                    } label: {
                        Text.shell("Bought, no record yet")
                    }
                    .buttonStyle(.actionCapsule)
                }
            } header: {
                Text.shell("Bought")
            } footer: {
                Text.shell(
                    "Records from the start of the wait, within 10% of the price, with its category, shop, or name.")
            }
            if current.outcome == nil {
                Section {
                    Button {
                        decide(.skipped)
                    } label: {
                        Text.shell("Skip")
                    }
                    .buttonStyle(.actionCapsule)
                    Button {
                        Task { await session.update { try $0.extend(wait.id, days: 1) } }
                    } label: {
                        Text.shell("Wait 1 more day")
                    }
                    .buttonStyle(.actionCapsule)
                    Button(role: .destructive) {
                        decide(.removed)
                    } label: {
                        Text.shell("Remove from the list")
                    }
                    .buttonStyle(.actionCapsule)
                }
            }
        }

        private func decide(_ outcome: NativeWaitOutcome) {
            let rating = desire == 0 ? nil : desire
            Task {
                let chosen = reasons
                let saved = await session.change(wait.id, life: life, ledger: ledger, referenceDate: referenceDate) {
                    try $0.decide(outcome, desire: rating, at: ledger.now())
                    $0.decisionReasons = chosen
                }
                failed = !saved
                if saved, outcome != .skipped { dismiss() }
            }
        }
    }

    extension NativeWaitDecisionSheet {
        fileprivate var taken: Set<EntityID<LedgerEvent>> {
            Set(
                session.book.waits.compactMap { other in
                    if case .bought(let event) = other.outcome, other.id != wait.id { return event }
                    return nil
                })
        }

        fileprivate var candidates: [NativeWaitCandidate] {
            guard let book = ledger.book else { return [] }
            return NativeWaitDecisions.candidatesIfAvailable(for: current, ledger: book, taken: taken)
        }

        fileprivate var variance: Money? {
            guard case .bought(let event?) = current.outcome,
                let actual = ledger.book?.events.first(where: { $0.id == event })?.components
                    .first(where: { $0.purpose == .expense })?.amount
            else { return nil }
            return NativeWaitDecisions.varianceIfAvailable(current, actual: actual)
        }

        fileprivate var check: NativePurchaseCheck? {
            guard let read = ledger.financialRead, let today = ledger.financialDay(referenceDate) else { return nil }
            let payJob = session.book.settings.payJob.flatMap { id in
                life?.book?.jobs.first { $0.id == id && !$0.archived }
            }
            let input = NativePurchaseCheckInput(
                price: current.price, category: current.category,
                payees: NativePurchaseEnvelopes.payees(named: current.name, in: read.ledger),
                reportingCurrency: currencySession?.value?.reportingCurrency, payJob: payJob)
            return NativePurchaseChecks.evaluateIfAvailable(
                input,
                context: .init(
                    read: read, rates: currencySession?.value?.activeRates, book: session.book, today: today,
                    now: ledger.now()))
        }

        fileprivate func buyAdded() {
            guard let before, let events = ledger.book?.events else { return }
            let added = events.filter { event in
                !before.contains(event.id) && event.metadata.state.isActive
                    && event.components.contains { $0.purpose == .expense && $0.amount.isPositive }
            }
            guard added.count == 1, let event = added.first else { return }
            self.before = nil
            decide(.bought(event: event.id))
        }
    }

    extension NativePurchaseBook {
        mutating func extend(_ id: UUID, days: Int) throws {
            guard let index = waits.firstIndex(where: { $0.id == id }) else {
                throw DomainValidationError.missingReference("wait")
            }
            try waits[index].extend(days: days)
        }
    }
#endif
