#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    enum NativeBudgetPaceOutcome: Sendable {
        case absent
        case failed
        case pace(NativeBudgetPace)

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
                case .unavailable:
                    List {
                        Group { Text.shell("Unavailable") }
                            .lumenOpenRows()
                    }
                }
            }
            .lumenPage()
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
            guard !Task.isCancelled, ledger.financialRead?.basis == read.basis else { return }
            switch outcome {
            case .pace(let pace): phase = .loaded(pace)
            case .absent, .failed: phase = .unavailable
            }
        }
    }
#endif
