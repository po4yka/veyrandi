#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCommitmentForm: View {
        let session: NativePurchaseSession
        let original: NativeSpendingCommitment?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @CommitmentReadings private var readings
        @State private var draft: NativeCommitmentDraft
        @State private var initial: NativeCommitmentDraft?
        @State private var deleting = false
        @State private var failed = false

        init(
            session: NativePurchaseSession, original: NativeSpendingCommitment?, firstKind: NativeCommitmentKind = .cap
        ) {
            self.session = session
            self.original = original
            _draft = State(initialValue: NativeCommitmentDraft(kind: firstKind, currency: nil))
        }

        private var edited: Bool { initial.map { $0 != draft } ?? false }

        private var changed: Bool {
            guard let initial, let rule else { return false }
            return rule != initial.rule(locale: locale) || draft.paused != initial.paused
        }

        var body: some View {
            NavigationStack {
                LumenForm {
                    if hidden {
                        NativeShowAmountsButton(identifier: "native.purchases.commitment.showAmounts")
                    } else {
                        if original == nil { kindSection }
                        ruleSection
                        if original != nil {
                            Section {
                                NativeCommitmentDelayPreview(
                                    changed: changed, pending: changed ? outcome?.pending : original?.pending,
                                    now: ledger.now())
                            }
                            changeSection
                        }
                        if failed { Text.shell("Check the amount, the currency, and the category.") }
                    }
                }
                .navigationTitle(Text.shell(original == nil ? "Add spending rule" : "Change spending rule"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        NativePurchaseCancel(edited: edited, saving: session.isSaving)
                            .accessibilityIdentifier("native.purchases.commitment.cancel")
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            Task { await save() }
                        } label: {
                            Text.shell("Save")
                        }
                        .disabled(hidden || rule == nil || session.isSaving || (original != nil && !changed))
                        .accessibilityIdentifier("native.purchases.commitment.save")
                    }
                }
                .onAppear(perform: fill)
            }
            .interactiveDismissDisabled(edited || session.isSaving)
        }

        private var kindSection: some View {
            Section {
                NativeCommitmentKindTiles(
                    selection: draft.kind, identifier: "native.purchases.commitment.kind"
                ) { chosen in
                    withAnimation(reduceMotion ? nil : Motion.settle()) { draft.kind = chosen }
                }
            }
        }

        private var ruleSection: some View {
            Section {
                NativeCommitmentFields(draft: $draft, currencies: currencies)
                if let shown {
                    figure(shown)
                } else if draft.kind == .wait {
                    NativeCommitmentWaitTrack(days: draft.days).padding(.vertical, 4)
                }
            } footer: {
                if original == nil { Text.shell("A looser rule, a pause, or a delete applies after 48 hours.") }
            }
        }

        private func figure(_ commitment: NativeSpendingCommitment) -> some View {
            let now = ledger.now()
            let cap = readings.cap(commitment, at: now)
            let waiting = readings.waiting(commitment, in: session.book.waits, at: now)
            return VStack(alignment: .leading, spacing: 8) {
                NativeCommitmentMark(commitment: commitment, cap: cap, waiting: waiting, now: now)
                NativeCommitmentStatus(cap: cap, waiting: waiting, now: now, showsOver: true)
            }
            .padding(.vertical, 4)
        }

        private var changeSection: some View {
            Section {
                Toggle(isOn: $draft.paused) { Text.shell("Paused") }
                    .accessibilityIdentifier("native.purchases.commitment.paused")
                Button(role: .destructive) {
                    deleting = true
                } label: {
                    Text.shell("Delete spending rule")
                }
                .accessibilityIdentifier("native.purchases.commitment.delete")
                .confirmationDialog(Text.shell("Delete spending rule"), isPresented: $deleting) {
                    Button(role: .destructive) {
                        Task { await apply(rule: nil, paused: false) }
                    } label: {
                        Text.shell("Delete spending rule")
                    }
                } message: {
                    Text.shell("This change is less strict, so it applies after 48 hours.")
                }
            }
        }

        private var rule: NativeCommitmentRule? { draft.rule(locale: locale) }

        private var outcome: NativeSpendingCommitment? {
            guard let original, let rule else { return nil }
            var copy = original
            copy.change(to: rule, paused: draft.paused, at: ledger.now())
            return copy
        }

        private var shown: NativeSpendingCommitment? {
            if let original { return changed ? outcome : original }
            return rule.map { NativeSpendingCommitment(rule: $0) }
        }

        private var currencies: [Currency] {
            var seen: Set<String> = []
            return (ledger.book?.units ?? []).filter { $0.metadata.state.isActive }.map(\.currency)
                .filter { seen.insert($0.code).inserted }
        }

        private func fill() {
            guard initial == nil else { return }
            if let original {
                draft = NativeCommitmentDraft(original, locale: locale)
            } else {
                draft.currency = currencies.first
            }
            initial = draft
        }

        private func save() async {
            guard let rule else { failed = true; return }
            await apply(rule: rule, paused: draft.paused)
        }

        private func apply(rule: NativeCommitmentRule?, paused: Bool) async {
            let now = ledger.now()
            let saved = await session.update { book in
                if let original {
                    book.change(original.id, to: rule, paused: paused, at: now)
                } else if let rule {
                    book.commitments.append(.init(rule: rule))
                }
            }
            if saved { dismiss() } else { failed = true }
        }
    }
#endif
