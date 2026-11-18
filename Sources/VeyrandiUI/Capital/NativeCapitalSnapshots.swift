#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The retained Capital snapshots: the month ends that Veyrandi saves and the ones the person saves. The block
    /// is absent without a snapshot or a failed save.
    struct NativeCapitalSnapshots: View {
        let snapshot: NativeOverviewSnapshot?
        let failed: Bool
        @Environment(NativeLedgerSession.self) private var ledger

        private var saved: [CapitalSnapshot] {
            (ledger.book?.capital.snapshots ?? []).sorted {
                $0.date == $1.date ? $0.metadata.createdAt > $1.metadata.createdAt : $0.date > $1.date
            }
        }

        var body: some View {
            if !saved.isEmpty || failed {
                Section {
                    ForEach(saved, id: \.id) { value in
                        NativeCapitalSnapshotRow(snapshot: value, stale: stale(value))
                    }
                    if failed {
                        Text.shell("Changes were not saved").accessibilityIdentifier("native.capital.snapshot.failure")
                    }
                } header: {
                    Text.shell("Snapshots").foregroundStyle(Lumen.secondaryInk)
                }
            }
        }

        /// True when the projection has a current figure for the snapshot's day and it differs.
        private func stale(_ value: CapitalSnapshot) -> Bool {
            guard let snapshot, value.currency == snapshot.query.reportingCurrency else { return false }
            if value.date == snapshot.query.today {
                return NativeCapitalSnapshotPreparation.isStale(value, current: snapshot.capital.netWorth)
            }
            guard let point = snapshot.capital.monthly.first(where: { $0.date == value.date }) else { return false }
            return NativeCapitalSnapshotPreparation.isStale(value, current: point.netWorth)
        }
    }

    /// Saves the Capital snapshots. Opening Capital saves every month end that is due, so none is lost while the
    /// app is closed; a new `saveRequest` saves a snapshot of today. Capital applies it to its list, which is always
    /// on screen, because an empty block would not run a task.
    struct NativeCapitalSnapshotSaving: ViewModifier {
        let snapshot: NativeOverviewSnapshot?
        let saveRequest: Int
        @Binding var failed: Bool
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger

        private struct MonthEndKey: Hashable {
            let basis: CalculationReadBasis?
            let today: FinancialDate?
        }

        func body(content: Content) -> some View {
            content
                // The day is part of the key: a new day with no new record can make a month end due.
                .task(id: MonthEndKey(basis: snapshot?.basis, today: snapshot?.query.today)) {
                    await saveMonthEnds()
                }
                .onChange(of: saveRequest) { _, _ in Task { await save() } }
        }

        private func save() async {
            // A second request while the first save runs does nothing; it is not a failed save.
            guard !ledger.isSaving else { return }
            // The figures and the basis come from one read; a snapshot of an older read is not saved as the new one.
            guard let snapshot, let read = ledger.financialRead, read.basis == snapshot.basis else {
                failed = true
                return
            }
            let instant = NativeFinancialDay.instant(referenceDate)
            do {
                let prepared = try NativeCapitalSnapshotPreparation.save(
                    capital: snapshot.capital, today: snapshot.query.today,
                    currency: snapshot.query.reportingCurrency, read: read, deviceID: ledger.deviceID,
                    operationID: UUID(), at: instant)
                failed = await !ledger.commitOnce(prepared.command, expectedBasis: prepared.expectedBasis, at: instant)
            } catch {
                failed = true
            }
        }

        private func saveMonthEnds() async {
            guard let snapshot, let read = ledger.financialRead, read.basis == snapshot.basis,
                let prepared = try? NativeCapitalSnapshotPreparation.monthEnds(
                    capital: snapshot.capital, today: snapshot.query.today,
                    currency: snapshot.query.reportingCurrency, read: read, deviceID: ledger.deviceID,
                    at: NativeFinancialDay.instant(referenceDate))
            else { return }
            _ = await ledger.commitOnce(
                prepared.command, expectedBasis: prepared.expectedBasis, at: NativeFinancialDay.instant(referenceDate))
        }
    }

    /// One retained snapshot: its day, its origin and its net worth, and a stale mark when the current figure of
    /// that day differs.
    struct NativeCapitalSnapshotRow: View {
        let snapshot: CapitalSnapshot
        /// True when later records changed the figure of the day.
        let stale: Bool

        var body: some View {
            VStack(alignment: .leading, spacing: 2) {
                LabeledContent {
                    OverviewAmount(money: snapshot.netWorth)
                } label: {
                    if let date = NativeFinancialDay.display(snapshot.date) {
                        Text(date, format: .dateTime.day().month().year())
                    }
                }
                Text.shell(snapshot.origin == .monthEnd ? "Month end" : "Saved")
                    .font(.footnote).foregroundStyle(.secondary)
                if stale {
                    Text.shell("Later records changed this figure.").font(.footnote)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.capital.snapshot.\(snapshot.origin.rawValue)")
        }
    }
#endif
