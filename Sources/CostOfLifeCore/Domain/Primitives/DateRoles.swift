import Foundation

public struct LocalTime: Hashable, Sendable {
    public let hour: Int
    public let minute: Int
    public let second: Int
    public let nanosecond: Int

    public init(hour: Int, minute: Int, second: Int = 0, nanosecond: Int = 0) throws {
        guard (0...23).contains(hour), (0...59).contains(minute), (0...59).contains(second),
            (0..<1_000_000_000).contains(nanosecond)
        else {
            throw DomainValidationError.invalidValue("local time")
        }
        self.hour = hour
        self.minute = minute
        self.second = second
        self.nanosecond = nanosecond
    }
}

public struct CapturedLocalEvent: Hashable, Sendable {
    public let date: FinancialDate
    public let time: LocalTime?
    public let timeZoneIdentifier: String
    public let instant: Date?

    public init(
        date: FinancialDate, time: LocalTime? = nil, timeZoneIdentifier: String = TimeZone.current.identifier,
        instant: Date? = nil
    ) throws {
        guard TimeZone(identifier: timeZoneIdentifier) != nil,
            instant?.timeIntervalSinceReferenceDate.isFinite ?? true
        else { throw DomainValidationError.invalidValue("captured event time") }
        self.date = date
        self.time = time
        self.timeZoneIdentifier = timeZoneIdentifier
        self.instant = instant
    }
}

public struct BankDateRoles: Hashable, Sendable {
    public let booking: FinancialDate?
    public let value: FinancialDate?

    public init(booking: FinancialDate? = nil, value: FinancialDate? = nil) {
        self.booking = booking
        self.value = value
    }
}

public struct DateRoles: Hashable, Sendable {
    public let financialDate: FinancialDate
    public let event: CapturedLocalEvent?
    public let bank: BankDateRoles
    public let recordedAt: Date

    public init(
        financialDate: FinancialDate, event: CapturedLocalEvent? = nil,
        bank: BankDateRoles = .init(), recordedAt: Date = Date()
    ) throws {
        guard recordedAt.timeIntervalSinceReferenceDate.isFinite else {
            throw DomainValidationError.invalidValue("recorded instant")
        }
        self.financialDate = financialDate
        self.event = event
        self.bank = bank
        self.recordedAt = recordedAt
    }
}
