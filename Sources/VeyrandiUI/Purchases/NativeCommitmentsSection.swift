#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCommitmentsSection: View {
        let session: NativePurchaseSession
        let present: (NativePurchaseSheet) -> Void
        var titled = true
        @State private var adding: NativeCommitmentKind?
        @State private var settledAt = Date.distantPast
        @Environment(NativeLedgerSession.self) private var ledger
        @CommitmentReadings private var readings

        var body: some View {
            let now = max(ledger.now(), settledAt)
            let visible = session.book.commitments.filter { !$0.isDeleted(at: now) }
            Section {
                ForEach(visible) { commitment in row(commitment, at: now) }
                add(first: visible.isEmpty)
                    .sheet(item: $adding) { kind in
                        NativeCommitmentForm(session: session, original: nil, firstKind: kind)
                    }
            } header: {
                if titled { Text.shell("Spending rules") }
            }
        }

        private func add(first: Bool) -> some View {
            VStack(alignment: .leading, spacing: 8) {
                if first {
                    Text.shell("Add spending rule").font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                    NativeCommitmentKindTiles(identifier: "native.purchases.commitment.add") { adding = $0 }
                } else {
                    Button {
                        adding = .cap
                    } label: {
                        Text.shell("Add spending rule")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.purchases.commitment.add")
                }
            }
            .nativeWriteControl()
        }

        @ViewBuilder private func row(_ commitment: NativeSpendingCommitment, at now: Date) -> some View {
            let cap = readings.cap(commitment, at: now)
            let waiting = readings.waiting(commitment, in: session.book.waits, at: now)
            rule(settled(commitment, at: now), cap: cap, waiting: waiting, at: now)
                .task(id: waiting.first?.endsAt) { await wake(at: waiting.first?.endsAt) }
            if let cap, let over = cap.over { overRecords(commitment, over: over, status: cap, at: now) }
            if let pending = commitment.pending, pending.effectiveAt > now {
                NativeCommitmentPendingRow(change: pending, commitment: commitment) {
                    guard pending.effectiveAt > ledger.now() else { settledAt = pending.effectiveAt; return }
                    Task { await session.update { $0.cancelPending(commitment.id) } }
                }
                .id(pending.effectiveAt)
                .task { await wake(at: pending.effectiveAt) }
                .listRowSeparator(.hidden, edges: .top)
            }
        }

        private func rule(
            _ commitment: NativeSpendingCommitment, cap: NativeCapStatus?, waiting: [NativePurchaseWait], at now: Date
        ) -> some View {
            let active = commitment.effectiveRule(at: now)
            return VStack(alignment: .leading, spacing: 8) {
                Button {
                    present(.commitment(commitment))
                } label: {
                    VStack(alignment: .leading, spacing: 8) {
                        readings.describe(active ?? commitment.rule)
                        NativeCommitmentMark(
                            commitment: commitment, cap: cap, waiting: waiting, now: now
                        )
                        .opacity(active == nil ? NativeChartStyle.dimOpacity : 1)
                    }
                    .contentShape(.rect)
                }
                .accessibilityLabel(readings.describe(active ?? commitment.rule, spoken: true))
                if active == nil { Text.shell("Paused").font(Font.allo(.footnote)) }
                NativeCommitmentStatus(cap: cap, waiting: waiting, now: now)
            }
        }

        private func settled(_ commitment: NativeSpendingCommitment, at now: Date) -> NativeSpendingCommitment {
            var copy = commitment
            copy.settle(at: now)
            return copy
        }

        @ViewBuilder private func overRecords(
            _ commitment: NativeSpendingCommitment, over: Money, status: NativeCapStatus, at now: Date
        ) -> some View {
            if case .cap(let category, _, let limit)? = commitment.effectiveRule(at: now), let book = ledger.book {
                NavigationLink {
                    NativeOverviewSourceRecords(
                        eventIDs: Set(
                            NativePurchaseChecks.records(
                                NativePurchaseCheckInput(price: limit, category: category), ledger: book,
                                in: status.period)),
                        title: "Source records")
                } label: {
                    NativeCommitmentOver(over: over, status: status)
                }
                .accessibilityIdentifier("native.purchases.commitment.records")
                .listRowSeparator(.hidden, edges: .top)
            }
        }

        private func wake(at moment: Date?) async {
            guard let moment else { return }
            do { try await Task.sleep(for: .seconds(moment.timeIntervalSince(ledger.now()))) } catch { return }
            settledAt = max(settledAt, moment)
        }
    }
#endif
