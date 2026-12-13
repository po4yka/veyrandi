public import Foundation
public import VeyrandiCore

public struct NativeOverviewQuery: Hashable, Sendable {
    public let period: FinancialDateRange
    public let today: FinancialDate
    public let firstWeekday: Int
    public let reportingCurrency: Currency
    public let rates: [ExchangeRateBasis]
    public let valuationInstant: Date
    public let timeZone: TimeZone
    public let includesImported: Bool

    public init(
        period: FinancialDateRange, today: FinancialDate, firstWeekday: Int = 1,
        reportingCurrency: Currency, rates: [ExchangeRateBasis] = [], valuationInstant: Date, timeZone: TimeZone,
        includesImported: Bool = true
    ) throws {
        guard (1...7).contains(firstWeekday), period.start.days(to: period.end) < 366,
            valuationInstant.timeIntervalSinceReferenceDate.isFinite
        else { throw DomainValidationError.invalidValue("overview query") }
        self.period = period; self.today = today; self.firstWeekday = firstWeekday
        self.reportingCurrency = reportingCurrency; self.rates = rates; self.valuationInstant = valuationInstant
        self.timeZone = timeZone; self.includesImported = includesImported
    }
}
