#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeCapitalSnapshots: View {
        let snapshot: NativeOverviewSnapshot?
        let failed: Bool
        @Environment(NativeLedgerSession.self) private var ledger

        private var saved: [CapitalSnapshot] {
            guard let book = ledger.book else { return [] }
            let capital = book.capital
            let accountsOnly = capital.debts.isEmpty && capital.holdings.isEmpty && capital.noncash.isEmpty
            let firstOpening = book.openings.filter { $0.metadata.state.hasFinancialEffect }.map(\.date).min()
            return capital.snapshots.filter { value in
                guard accountsOnly, value.origin == .monthEnd, value.netWorth == nil, let firstOpening else {
                    return true
                }
                return value.date >= firstOpening
            }.sorted {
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

        private func stale(_ value: CapitalSnapshot) -> Bool {
            guard let snapshot, value.currency == snapshot.query.reportingCurrency else { return false }
            if value.date == snapshot.query.today {
                return NativeCapitalSnapshotPreparation.isStale(value, current: snapshot.capital.netWorth)
            }
            guard let point = snapshot.capital.monthly.first(where: { $0.date == value.date }) else { return false }
            return NativeCapitalSnapshotPreparation.isStale(value, current: point.netWorth)
        }
    }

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
                .task(id: MonthEndKey(basis: snapshot?.basis, today: snapshot?.query.today)) {
                    await saveMonthEnds()
                }
                .onChange(of: saveRequest) { _, _ in Task { await save() } }
        }

        private func save() async {
            guard !ledger.isSaving else { return }
            guard let snapshot, let read = ledger.financialRead, read.basis == snapshot.basis else {
                failed = true
                return
            }
            let instant = ledger.instant(referenceDate)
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
            guard let snapshot, let read = ledger.financialRead, read.basis == snapshot.basis else { return }
            let instant = ledger.instant(referenceDate)
            guard
                let prepared = NativeCapitalSnapshotPreparation.monthEndsIfPreparable(
                    query: snapshot.query, read: read, deviceID: ledger.deviceID, at: instant)
            else { return }
            _ = await ledger.commitOnce(prepared.command, expectedBasis: prepared.expectedBasis, at: instant)
        }
    }

    struct NativeCapitalSnapshotRow: View {
        let snapshot: CapitalSnapshot
        let stale: Bool

        private var origin: Text {
            switch snapshot.origin {
            case .monthEnd: Text.shell("Month end")
            case .saved: Text.shell("Saved")
            case .imported: Text.shell("Imported")
            }
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 2) {
                LabeledContent {
                    OverviewAmount(money: snapshot.netWorth, estimated: snapshot.estimates.netWorth)
                } label: {
                    if let date = NativeFinancialDay.display(snapshot.date) {
                        Text(date, format: .dateTime.day().month().year())
                    }
                }
                origin
                    .font(.footnote).foregroundStyle(Lumen.secondaryInk)
                if stale {
                    Text.shell("Later records changed this figure.").font(.footnote)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.capital.snapshot.\(snapshot.origin.rawValue)")
        }
    }
#endif
