#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    /// The inputs of one month report. Calendar and story pages share it.
    struct NativeMonthReportInput: Hashable, Sendable {
        let read: FinancialEngineRead
        let period: FinancialDateRange
        let today: FinancialDate
        let currency: Currency
        let rates: [ExchangeRateBasis]

        /// Nil while the book, the reporting currency, or the day is missing.
        @MainActor
        static func make(
            ledger: NativeLedgerSession, currency: NativeCurrencyPreferences?, reference: Date?,
            month: NativeStoryMonth, wholeMonth: Bool
        ) -> NativeMonthReportInput? {
            guard let read = ledger.financialRead, let currency, let reporting = currency.reportingCurrency,
                let today = NativeFinancialDay.current(reference)
            else { return nil }
            let period = wholeMonth ? try? month.period : try? month.coveredPeriod(today: today)
            guard let period else { return nil }
            return .init(read: read, period: period, today: today, currency: reporting, rates: currency.activeRates)
        }

        /// Calculates off the main actor. Returns nil when the task is cancelled or the report fails.
        func report() async -> FinancialReport? {
            let input = self
            let worker = Task.detached(priority: .userInitiated) {
                try NativeFinancialReport.calculate(
                    read: input.read, query: .init(period: input.period), cutoff: input.today,
                    reportingCurrency: input.currency, rates: input.rates)
            }
            return await withTaskCancellationHandler {
                (try? await worker.value)?.value
            } onCancel: {
                worker.cancel()
            }
        }
    }
#endif
