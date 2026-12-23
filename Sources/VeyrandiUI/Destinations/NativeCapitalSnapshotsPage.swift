#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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

    struct NativeCapitalReading: ViewModifier {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeOverviewValuationInstant) private var valuationInstant
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.scenePhase) private var scenePhase
        @State private var now: Date
        @Binding var snapshot: NativeOverviewSnapshot?
        @Binding var failed: Bool

        init(now: Date, snapshot: Binding<NativeOverviewSnapshot?>, failed: Binding<Bool>) {
            _now = State(initialValue: now)
            _snapshot = snapshot
            _failed = failed
        }

        private var input: NativeOverviewInput? {
            let day = referenceDate ?? now
            guard let read = ledger.financialRead, let currency = currency?.value?.reportingCurrency,
                let period = OverviewPresentation.month(containing: day),
                let today = NativeFinancialDay.from(day)
            else { return nil }
            do {
                let query = try NativeOverviewQuery(
                    period: period, today: today,
                    firstWeekday: referenceDate == nil ? (locale.calendar.firstWeekday + 5) % 7 + 1 : 1,
                    reportingCurrency: currency, rates: self.currency?.value?.activeRates ?? [],
                    valuationInstant: valuationInstant ?? now, timeZone: .current)
                return .init(read: read, query: query)
            } catch {
                return nil
            }
        }

        func body(content: Content) -> some View {
            content
                .task(id: input) { await reload() }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { now = ledger.now() }
                }
                .onChange(of: ledger.financialRead?.basis) { _, _ in now = ledger.now() }
        }

        private func reload() async {
            guard let input else { snapshot = nil; return }
            do {
                let result = try await offMainActor {
                    try NativeOverviewProjection.calculate(read: input.read, query: input.query)
                }
                try Task.checkCancellation()
                snapshot = result; failed = false
            } catch {
                if !Task.isCancelled { snapshot = nil; failed = true }
            }
        }
    }
#endif
