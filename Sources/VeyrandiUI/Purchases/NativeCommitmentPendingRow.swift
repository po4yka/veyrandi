#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeCommitmentPendingRow: View {
        let change: NativeCommitmentChange
        let commitment: NativeSpendingCommitment
        let cancel: () -> Void
        @State private var front = 1.0
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.locale) private var locale
        @CommitmentReadings private var readings

        private static let recent: TimeInterval = 5

        var body: some View {
            TimelineView(.everyMinute) { _ in
                let now = ledger.now()
                VStack(alignment: .leading, spacing: 8) {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline) {
                            outcome.fixedSize()
                            Spacer()
                            remaining(at: now).fixedSize()
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            outcome
                            remaining(at: now)
                        }
                    }
                    .accessibilityElement(children: .combine)
                    NativeCommitmentDelayRuler(front: front, elapsed: change.progress(at: now))
                    ViewThatFits(in: .horizontal) {
                        HStack {
                            moment.fixedSize()
                            Spacer()
                            button.fixedSize()
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            moment
                            button
                        }
                    }
                }
            }
            .onAppear {
                if !reduceMotion, ledger.now().timeIntervalSince(change.scheduledAt) < Self.recent { front = 0 }
            }
            .task {
                guard front == 0 else { return }
                do { try await Task.sleep(for: Motion.long) } catch {}
                withAnimation(Motion.lumen) { front = 1 }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("native.purchases.commitment.pending")
        }

        private var outcome: some View {
            VStack(alignment: .leading, spacing: 4) {
                if let rule = change.rule, rule != commitment.rule || !pauses {
                    readings.describe(rule).accessibilityLabel(readings.describe(rule, spoken: true))
                    if pauses { Text.shell("Paused") }
                } else {
                    Text.shell(change.rule == nil ? "Deleted" : "Paused").accessibilityLabel { state in named(state) }
                }
            }
            .font(Font.allo(.subheadline))
        }

        private var pauses: Bool { change.paused && !commitment.paused }

        @ViewBuilder private func named(_ label: some View) -> some View {
            readings.describe(commitment.rule, spoken: true)
            label
        }

        private func remaining(at now: Date) -> some View {
            Text(verbatim: Self.remaining(change.effectiveAt.timeIntervalSince(now), locale: locale))
                .font(Font.allo(.subheadline, weight: .medium)).monospacedDigit()
        }

        static func remaining(_ seconds: TimeInterval, locale: Locale) -> String {
            let formatter = RelativeDateTimeFormatter()
            formatter.locale = locale
            let minutes = max(Int((seconds / 60).rounded(.up)), 1)
            return formatter.localizedString(
                from: minutes > 60 ? DateComponents(hour: (minutes + 59) / 60) : DateComponents(minute: minutes))
        }

        private var moment: some View {
            Text.shell("Change on \(readings.text.instant(change.effectiveAt))")
                .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
        }

        private var button: some View {
            Button(action: cancel) { Text.shell("Cancel change").font(Font.allo(.subheadline)) }
                .buttonStyle(.actionCapsule)
                .accessibilityLabel { label in
                    label
                    readings.describe(commitment.rule, spoken: true)
                }
                .accessibilityIdentifier("native.purchases.commitment.pending.cancel")
        }
    }
#endif
