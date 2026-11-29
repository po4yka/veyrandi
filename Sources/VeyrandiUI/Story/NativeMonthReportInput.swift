#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeMonthReportInput: Hashable, Sendable {
        let read: FinancialEngineRead
        let period: FinancialDateRange
        let today: FinancialDate
        let currency: Currency
        let rates: [ExchangeRateBasis]

        @MainActor
        static func make(
            ledger: NativeLedgerSession, currency: NativeCurrencyPreferences?, reference: Date?,
            month: NativeStoryMonth, wholeMonth: Bool
        ) -> NativeMonthReportInput? {
            guard let read = ledger.financialRead, let currency, let reporting = currency.reportingCurrency,
                let today = NativeFinancialDay.current(reference)
            else { return nil }
            let period = wholeMonth ? month.periodIfAvailable : month.coveredPeriodIfAvailable(today: today)
            guard let period else { return nil }
            return .init(read: read, period: period, today: today, currency: reporting, rates: currency.activeRates)
        }

        func report() async -> FinancialReport? {
            let input = self
            return await offMainActor {
                NativeFinancialReport.calculateIfAvailable(
                    read: input.read, period: input.period, cutoff: input.today,
                    reportingCurrency: input.currency, rates: input.rates)
            }
        }
    }
#endif
