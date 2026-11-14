#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The retained Capital snapshots: the month ends that Veyrandi saves and the ones the person saves. Opening
    /// Capital saves every month end that is due, so none is lost while the app is closed.
    struct NativeCapitalSnapshots: View {
        let snapshot: NativeOverviewSnapshot?
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @State private var failed = false

        private var saved: [CapitalSnapshot] {
            (ledger.book?.capital.snapshots ?? []).sorted {
                $0.date == $1.date ? $0.metadata.createdAt > $1.metadata.createdAt : $0.date > $1.date
            }
        }

        var body: some View {
            Section {
                Button {
                    Task { await save() }
                } label: {
                    Text.shell("Save snapshot")
                }
                .disabled(snapshot == nil || ledger.isSaving || ledger.isLoading)
                .accessibilityIdentifier("native.capital.snapshot.save").nativeWriteControl()
                ForEach(saved, id: \.id) { value in
                    NativeCapitalSnapshotRow(snapshot: value, stale: stale(value))
                }
                if failed {
                    Text.shell("Changes were not saved").accessibilityIdentifier("native.capital.snapshot.failure")
                }
            } header: {
                Text.shell("Snapshots")
            }
            .task(id: snapshot?.basis) { await saveMonthEnds() }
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

        private func save() async {
            // A second tap while the first save runs does nothing; it is not a failed save.
            guard !ledger.isSaving else { return }
            guard let snapshot, let read = ledger.financialRead else { failed = true; return }
            let instant = NativeFinancialDay.instant(referenceDate)
            do {
                let prepared = try NativeCapitalSnapshotPreparation.save(
                    capital: snapshot.capital, today: snapshot.query.today,
                    currency: snapshot.query.reportingCurrency, read: read, deviceID: ledger.deviceID,
                    operationID: UUID(), at: instant)
                failed = await !ledger.commit(prepared.command, expectedBasis: prepared.expectedBasis, at: instant)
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
            _ = await ledger.commit(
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
