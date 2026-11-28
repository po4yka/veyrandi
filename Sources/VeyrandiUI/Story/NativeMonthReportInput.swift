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
            do {
                let period = wholeMonth ? try month.period : try month.coveredPeriod(today: today)
                return .init(
                    read: read, period: period, today: today, currency: reporting, rates: currency.activeRates)
            } catch {
                NativeFailureLog.record("Resolve story report period", error)
                return nil
            }
        }

        func report() async -> FinancialReport? {
            let input = self
            do {
                return try await offMainActor {
                    try NativeFinancialReport.calculate(
                        read: input.read, query: .init(period: input.period), cutoff: input.today,
                        reportingCurrency: input.currency, rates: input.rates)
                }.value
            } catch {
                NativeFailureLog.record("Calculate story report", error)
                return nil
            }
        }
    }
#endif
