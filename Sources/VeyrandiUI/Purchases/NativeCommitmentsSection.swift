#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Commitments (F-265). A stricter change applies at once; a raise, a pause, or a delete waits 48 hours and can be
    /// cancelled. A commitment never blocks an entry.
    struct NativeCommitmentsSection: View {
        let session: NativePurchaseSession
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @State private var editing: NativeCommitmentRoute?

        var body: some View {
            Section {
                Button {
                    editing = .init(commitment: nil)
                } label: {
                    Text.shell("Add commitment")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.purchases.commitment.add")
                ForEach(visible) { commitment in row(commitment) }
            } header: {
                Text.shell("Commitments")
            } footer: {
                Text.shell("Stricter changes apply at once. A raise, a pause, or a delete applies after 48 hours.")
            }
            .sheet(item: $editing) { NativeCommitmentForm(session: session, original: $0.commitment) }
        }

        private var text: NativePurchaseText { .init(locale: locale, hidden: hidden) }

        private var visible: [NativeSpendingCommitment] {
            session.book.commitments.filter { !$0.isDeleted(at: Date()) }
        }

        private func row(_ commitment: NativeSpendingCommitment) -> some View {
            VStack(alignment: .leading, spacing: 4) {
                Button {
                    editing = .init(commitment: commitment)
                } label: {
                    describe(commitment.effectiveRule(at: Date()) ?? commitment.rule)
                }
                if commitment.effectiveRule(at: Date()) == nil { Text.shell("Paused").font(.footnote) }
                capStatus(commitment)
                if let pending = commitment.pending, pending.effectiveAt > Date() {
                    HStack {
                        Text.shell("Change on \(text.instant(pending.effectiveAt))").font(.footnote)
                        Spacer()
                        Button {
                            Task { await session.update { $0.cancelPending(commitment.id) } }
                        } label: {
                            Text.shell("Cancel change")
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }
        }

        func describe(_ rule: NativeCommitmentRule) -> Text {
            switch rule {
            case .waitAtOrAbove(let amount):
                return Text.shell("Wait before purchases from \(text.money(amount))")
            case .cap(let category, let period, let limit):
                let name = NativePurchaseCatalog.categoryName(category, in: ledger.book) ?? ""
                return period == .weekly
                    ? Text.shell("\(name): at most \(text.money(limit)) a week")
                    : Text.shell("\(name): at most \(text.money(limit)) a month")
            }
        }

        private func capProgress(_ commitment: NativeSpendingCommitment) -> NativeCapStatus? {
            guard case .cap(let category, let period, let limit)? = commitment.effectiveRule(at: Date()),
                let book = ledger.book, let today = NativeFinancialDay.current(referenceDate), !hidden
            else { return nil }
            return try? NativeCommitments.status(category, period: period, limit: limit, ledger: book, today: today)
        }

        @ViewBuilder private func capStatus(_ commitment: NativeSpendingCommitment) -> some View {
            if let status = capProgress(commitment) {
                if let over = status.over {
                    Text.shell("Over by \(text.money(over)) (actual)").font(.footnote)
                } else if let left = status.left {
                    Text.shell("\(text.money(left)) left").font(.footnote)
                }
            }
        }
    }

    struct NativeCommitmentRoute: Identifiable {
        let id = UUID()
        let commitment: NativeSpendingCommitment?
    }

    extension NativePurchaseBook {
        mutating func cancelPending(_ id: UUID) {
            guard let index = commitments.firstIndex(where: { $0.id == id }) else { return }
            commitments[index].cancelPending()
        }

        /// Applies a change to a commitment and drops commitments whose delete has taken effect.
        mutating func change(_ id: UUID, to rule: NativeCommitmentRule?, paused: Bool, at now: Date) {
            if let index = commitments.firstIndex(where: { $0.id == id }) {
                commitments[index].change(to: rule, paused: paused, at: now)
            }
            commitments.removeAll { $0.isDeleted(at: now) }
        }
    }
#endif
