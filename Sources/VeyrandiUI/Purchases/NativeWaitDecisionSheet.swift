#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Decide a wait: Buy (confirm a matching record, add a new one, or bought without one), Skip, Remove, or Extend.
    /// Ready to decide stays until the person acts; nothing is decided automatically.
    struct NativeWaitDecisionSheet: View {
        let session: NativePurchaseSession
        let wait: NativePurchaseWait
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var desire = 0
        @State private var reasons: Set<NativeWaitReason> = []
        @State private var adding = false
        @State private var failed = false

        var body: some View {
            NavigationStack {
                Form {
                    Section {
                        LabeledContent {
                            Text(verbatim: text.money(current.price)).monospacedDigit()
                        } label: {
                            Text(verbatim: current.name)
                        }
                        LabeledContent {
                            Text(verbatim: text.instant(current.endsAt))
                        } label: {
                            Text.shell("Wait ends")
                        }
                        if let start = current.desireAtStart {
                            LabeledContent {
                                Text(verbatim: String(start))
                            } label: {
                                Text.shell("Desire at the start")
                            }
                        }
                        outcome
                    }
                    if current.outcome == nil || current.outcome == .skipped || current.outcome == .bought(event: nil) {
                        decisions
                    }
                    if failed { Text.shell("Could not save. Your last change was not kept. Try again.") }
                    if current.outcome == .skipped { NativeMoveToGoalSection(session: session, wait: current) }
                    reopen
                }
                .navigationTitle(Text.shell("Decide"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Done")
                        }
                    }
                }
                .nativeAddSheet(isPresented: $adding, initial: .purchase(seed))
            }
        }

        private var seed: NativePurchaseEntrySeed {
            .init(
                amount: hidden ? nil : current.price, currency: current.price.currency, note: current.name,
                category: current.category)
        }

        /// A decision that left no record and moved no money can be taken back.
        @ViewBuilder private var reopen: some View {
            var open = current
            if current.outcome != nil, (try? open.reopen()) != nil {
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
                    .disabled(session.isSaving)
                    .accessibilityIdentifier("native.purchases.decide.reopen")
                }
            }
        }

        private var text: NativePurchaseText { .init(locale: locale, hidden: hidden) }

        /// The stored wait, which can change while the sheet is open.
        private var current: NativePurchaseWait { session.book.waits.first { $0.id == wait.id } ?? wait }

        private var taken: Set<EntityID<LedgerEvent>> {
            Set(
                session.book.waits.compactMap { other in
                    if case .bought(let event) = other.outcome, other.id != wait.id { return event }
                    return nil
                })
        }

        private var candidates: [NativeWaitCandidate] {
            guard let book = ledger.book else { return [] }
            return (try? NativeWaitDecisions.candidates(for: current, ledger: book, taken: taken)) ?? []
        }

        private var variance: Money? {
            guard case .bought(let event?) = current.outcome,
                let actual = ledger.book?.events.first(where: { $0.id == event })?.components
                    .first(where: { $0.purpose == .expense })?.amount
            else { return nil }
            return try? NativeWaitDecisions.variance(current, actual: actual)
        }

        @ViewBuilder private var outcome: some View {
            if let variance, !hidden {
                LabeledContent {
                    Text(verbatim: text.signed(variance)).monospacedDigit()
                } label: {
                    Text.shell("Difference from the last price")
                }
            }
            if current.outcome != nil, current.decidedEarly { Text.shell("Decided before the wait ended") }
        }

        @ViewBuilder private var decisions: some View {
            Section {
                Picker(selection: $desire) {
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
                            Text(verbatim: text.money(candidate.amount)).monospacedDigit()
                        } label: {
                            Text(verbatim: candidate.payee ?? text.day(candidate.day))
                            Text(verbatim: text.day(candidate.day))
                        }
                    }
                }
                Button {
                    adding = true
                } label: {
                    Text.shell("Add new")
                }
                .accessibilityIdentifier("native.purchases.decide.addNew")
                if current.outcome != .bought(event: nil) {
                    Button {
                        decide(.bought(event: nil))
                    } label: {
                        Text.shell("Bought, no record yet")
                    }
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
                    Button {
                        Task { await session.update { try $0.extend(wait.id, days: 1) } }
                    } label: {
                        Text.shell("Wait 1 more day")
                    }
                    Button(role: .destructive) {
                        decide(.removed)
                    } label: {
                        Text.shell("Remove from the list")
                    }
                }
            }
        }

        private func decide(_ outcome: NativeWaitOutcome) {
            let rating = desire == 0 ? nil : desire
            Task {
                let chosen = reasons
                let saved = await session.change(wait.id, life: life, ledger: ledger, referenceDate: referenceDate) {
                    try $0.decide(outcome, desire: rating, at: Date())
                    $0.decisionReasons = chosen
                }
                failed = !saved
                if saved, outcome != .skipped { dismiss() }
            }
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
