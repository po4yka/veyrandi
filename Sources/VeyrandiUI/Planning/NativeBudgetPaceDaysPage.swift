#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// What a financial read holds for one period of a budget: neither the budget nor the period, a pace that
    /// cannot be calculated, or the pace. The Cumulative spending section and the days page both take their pace from
    /// it, so the chart and its list read the same result.
    enum NativeBudgetPaceOutcome: Sendable {
        /// The read holds no such budget or period; the book can be ahead of it, or the period is gone.
        case absent
        case failed
        case pace(NativeBudgetPace)

        /// The pace of the period in `read`, as of `today`. It scans the records, so call it off the main actor.
        static func load(
            budget: EntityID<Budget>, period: EntityID<BudgetPeriod>, read: FinancialEngineRead, today: FinancialDate,
            rates: [ExchangeRateBasis]
        ) -> NativeBudgetPaceOutcome {
            guard let held = NativeBudgetPace.resolve(budget: budget, period: period, in: read) else { return .absent }
            let made = try? NativeBudgetPace.make(
                plan: held.plan, period: held.period, read: read, today: today, rates: rates)
            return made.map(Self.pace) ?? .failed
        }
    }

    /// The days of a budget pace chart as a pushed page (the page of the route `budgetDays`). The route names the
    /// budget and the period only. The page takes the pace of that period from the current financial read, as the
    /// Cumulative spending section does, off the main actor and keyed on the read basis and today, and discards a
    /// stale result. A budget or period that the read no longer holds, or a pace that cannot be calculated, shows
    /// Unavailable, never another period.
    struct NativeBudgetPaceDaysPage: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        let budgetID: EntityID<Budget>
        let periodID: EntityID<BudgetPeriod>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currency
        @State private var phase = Phase.loading

        private enum Phase {
            case loading
            case loaded(NativeBudgetPace)
            case unavailable
        }

        private struct LoadKey: Equatable {
            let basis: CalculationReadBasis?
            let today: FinancialDate?
            let rates: [ExchangeRateBasis]
        }

        var body: some View {
            Group {
                switch phase {
                case .loaded(let pace): NativeBudgetPaceDaysList(pace: pace)
                case .loading: ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                case .unavailable: List { Text.shell("Unavailable") }
                }
            }
            .navigationTitle(Text.shell("Cumulative spending")).toolbarTitleDisplayMode(.inline)
            .task(
                id: LoadKey(
                    basis: ledger.financialRead?.basis, today: NativeFinancialDay.current(referenceDate),
                    rates: currency?.value?.activeRates ?? [])
            ) {
                await load()
            }
        }

        private func load() async {
            guard let read = ledger.financialRead, let today = NativeFinancialDay.current(referenceDate) else {
                phase = .unavailable
                return
            }
            let budgetID = budgetID
            let periodID = periodID
            let rates = currency?.value?.activeRates ?? []
            let task = Task.detached(priority: .userInitiated) {
                NativeBudgetPaceOutcome.load(
                    budget: budgetID, period: periodID, read: read, today: today, rates: rates)
            }
            let outcome = await withTaskCancellationHandler {
                await task.value
            } onCancel: {
                task.cancel()
            }
            // A newer basis cancels this task; a result of an older basis is never shown.
            guard !Task.isCancelled, ledger.financialRead?.basis == read.basis else { return }
            switch outcome {
            case .pace(let pace): phase = .loaded(pace)
            case .absent, .failed: phase = .unavailable
            }
        }
    }
#endif
