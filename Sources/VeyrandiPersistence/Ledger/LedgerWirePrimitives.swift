import Foundation
import VeyrandiCore

struct LedgerWireReference: Codable {
    let space: UUID
    let id: UUID
    init<T>(_ value: ScopedReference<T>) { space = value.spaceID.rawValue; id = value.id.rawValue }
    func value<T>() -> ScopedReference<T> { .init(spaceID: .init(space), id: .init(id)) }
}

struct LedgerWireMoney: Codable {
    let amount: String
    let currency: String
    init(_ value: Money) { amount = value.amount.canonicalString; currency = value.currency.code }
    func value() throws -> Money { try Money(ExactDecimal(amount), currency: Currency(code: currency)) }
}

struct LedgerWireDay: Codable {
    let year: Int
    let month: Int
    let day: Int
    init(_ value: FinancialDate) { year = value.year; month = value.month; day = value.day }
    func value() throws -> FinancialDate { try .init(year: year, month: month, day: day) }
}

struct LedgerWireMetadata: Codable {
    enum State: Codable { case active, archived, trashed(Date) }
    let space: UUID
    let revision: UInt64
    let created: Date
    let updated: Date
    let state: State
    init(_ value: RecordMetadata) {
        space = value.spaceID.rawValue; revision = value.revision.rawValue
        created = value.createdAt; updated = value.updatedAt
        switch value.state {
        case .active: state = .active
        case .archived: state = .archived
        case .trashed(let removed): state = .trashed(removed)
        }
    }
    func value() throws -> RecordMetadata {
        let lifecycle: LifecycleState
        switch state {
        case .active: lifecycle = .active
        case .archived: lifecycle = .archived
        case .trashed(let removed): lifecycle = .trashed(removedAt: removed)
        }
        return try .init(
            spaceID: .init(space), revision: .init(revision), createdAt: created,
            updatedAt: updated, state: lifecycle)
    }
}

struct LedgerWireDates: Codable {
    struct Time: Codable {
        let hour: Int
        let minute: Int
        let second: Int
        let nanosecond: Int
        init(_ value: LocalTime) {
            hour = value.hour; minute = value.minute; second = value.second; nanosecond = value.nanosecond
        }
        func value() throws -> LocalTime {
            try .init(hour: hour, minute: minute, second: second, nanosecond: nanosecond)
        }
    }
    struct Event: Codable {
        let day: LedgerWireDay
        let time: Time?
        let zone: String
        let instant: Date?
        init(_ value: CapturedLocalEvent) {
            day = .init(value.date); time = value.time.map(Time.init)
            zone = value.timeZoneIdentifier; instant = value.instant
        }
        func value() throws -> CapturedLocalEvent {
            try .init(date: day.value(), time: time?.value(), timeZoneIdentifier: zone, instant: instant)
        }
    }
    let financial: LedgerWireDay
    let event: Event?
    let booking: LedgerWireDay?
    let bankValue: LedgerWireDay?
    let recorded: Date
    init(_ value: DateRoles) {
        financial = .init(value.financialDate); event = value.event.map(Event.init)
        booking = value.bank.booking.map(LedgerWireDay.init); bankValue = value.bank.value.map(LedgerWireDay.init)
        recorded = value.recordedAt
    }
    func value() throws -> DateRoles {
        try .init(
            financialDate: financial.value(), event: event?.value(),
            bank: .init(booking: booking?.value(), value: bankValue?.value()), recordedAt: recorded)
    }
}

struct LedgerWireRate: Codable {
    let id: UUID
    let sourceCurrency: String
    let destinationCurrency: String
    let rate: String
    let source: String
    let day: LedgerWireDay
    let observed: Date?
    let manual: Bool
    init(_ value: ExchangeRateBasis) {
        id = value.id.rawValue; sourceCurrency = value.pair.source.code
        destinationCurrency = value.pair.destination.code
        rate = value.rate.canonicalString; source = value.provenance.source; day = .init(value.provenance.date)
        observed = value.provenance.observedAt; manual = value.provenance.manualOverride
    }
    func value() throws -> ExchangeRateBasis {
        try .init(
            id: .init(id),
            pair: .init(source: Currency(code: sourceCurrency), destination: Currency(code: destinationCurrency)),
            rate: ExactDecimal(rate),
            provenance: .init(
                source: source, date: day.value(),
                observedAt: observed, manualOverride: manual))
    }
}
