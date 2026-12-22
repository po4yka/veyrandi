#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCapitalSnapshots: View {
        static let shortCount = 3
        let snapshot: NativeOverviewSnapshot?
        let failed: Bool
        @Environment(NativeLedgerSession.self) private var ledger

        static func saved(in book: LedgerBook?) -> [CapitalSnapshot] {
            guard let book else { return [] }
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
            let saved = Self.saved(in: ledger.book)
            if !saved.isEmpty || failed {
                Section {
                    NativeCapitalSnapshotRows(values: Array(saved.prefix(Self.shortCount)), snapshot: snapshot)
                    if saved.count > Self.shortCount {
                        NavigationLink(value: ShellRoute.capitalSnapshots(spaceID: ledger.spaceID.rawValue)) {
                            Text.shell("Show all")
                        }
                        .accessibilityIdentifier("native.capital.snapshots.all")
                    }
                    if failed {
                        Text.shell("Changes were not saved").accessibilityIdentifier("native.capital.snapshot.failure")
                    }
                } header: {
                    Text.shell("Snapshots").foregroundStyle(Lumen.secondaryInk)
                }
            }
        }
    }

    struct NativeCapitalSnapshotsPage: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @State private var snapshot: NativeOverviewSnapshot?
        @State private var failed = false

        var body: some View {
            LumenList {
                Section {
                    NativeCapitalSnapshotRows(
                        values: NativeCapitalSnapshots.saved(in: ledger.book), snapshot: snapshot)
                }
            }
            .accessibilityIdentifier("native.capital.snapshots.page")
            .navigationTitle(Text.shell("Snapshots")).toolbarTitleDisplayMode(.inline)
            .modifier(NativeCapitalReading(now: ledger.now(), snapshot: $snapshot, failed: $failed))
        }
    }

    private struct NativeCapitalSnapshotRows: View {
        let values: [CapitalSnapshot]
        let snapshot: NativeOverviewSnapshot?

        var body: some View {
            ForEach(values, id: \.id) { NativeCapitalSnapshotRow(snapshot: $0, stale: stale($0)) }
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
#endif
