import Foundation
import Testing
import VeyrandiCore

struct DateRolesTests {
    @Test("The local day of an instant uses only canonical zones")
    func localDayOfAnInstant() throws {
        let instant = Date(timeIntervalSince1970: 1_793_656_800)
        #expect(try DomainTimeZone.day(of: instant, in: "UTC") == FinancialDate(year: 2026, month: 11, day: 2))
        #expect(try DomainTimeZone.day(of: instant, in: "Asia/Tbilisi") == FinancialDate(year: 2026, month: 11, day: 3))
        for zone in ["EST", "IST", "Mars/Olympus"] { #expect(try DomainTimeZone.day(of: instant, in: zone) == nil) }
        #expect(try DomainTimeZone.day(of: Date(timeIntervalSinceReferenceDate: .infinity), in: "UTC") == nil)
    }

    @Test(arguments: [("Etc/UTC", "UTC"), ("US/Pacific", "America/Los_Angeles")])
    func systemTimeZoneAliasesUseTheSameFinancialDay(alias: String, canonical: String) throws {
        let instant = Date(timeIntervalSince1970: 1_793_664_000)
        let zone = try #require(TimeZone(identifier: alias))
        let canonicalDay = try DomainTimeZone.day(of: instant, in: canonical)
        let expected = try #require(canonicalDay)
        #expect(try DomainTimeZone.day(of: instant, in: zone) == expected)
    }

    @Test("Record dates reject nonfinite instants")
    func rejectsInvalidRecordedAt() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        #expect(throws: DomainValidationError.self) {
            try DateRoles(financialDate: day, recordedAt: Date(timeIntervalSinceReferenceDate: .nan))
        }
    }
    @Test("Captured event preserves fractional seconds and the device zone by default")
    func capturesDeviceDefaults() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let time = try LocalTime(hour: 9, minute: 15, second: 30, nanosecond: 123)
        let capture = try CapturedLocalEvent(date: day, time: time)
        #expect(capture.timeZoneIdentifier == TimeZone.current.identifier)
        #expect(capture.time?.nanosecond == 123)
        #expect(throws: DomainValidationError.self) { try LocalTime(hour: 0, minute: 0, nanosecond: -1) }
        #expect(throws: DomainValidationError.self) { try LocalTime(hour: 0, minute: 0, nanosecond: 1_000_000_000) }
        #expect(throws: DomainValidationError.self) { try CapturedLocalEvent(date: day, timeZoneIdentifier: "invalid") }
    }

    @Test("Captured event rejects legacy zone abbreviations and accepts canonical zones")
    func capturedEventZoneIdentifiers() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        for zone in ["EST", "PST", "IST"] {
            #expect(throws: DomainValidationError.invalidValue("captured event time"), "\(zone)") {
                try CapturedLocalEvent(date: day, timeZoneIdentifier: zone)
            }
        }
        for zone in ["America/Los_Angeles", "UTC"] {
            #expect(try CapturedLocalEvent(date: day, timeZoneIdentifier: zone).timeZoneIdentifier == zone)
        }
    }

    private func instant(_ iso: String) throws -> Date { try Date(iso, strategy: .iso8601) }

    @Test("Captured event accepts an instant that matches the local date and time in its zone")
    func instantMatchesLocalTime() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let time = try LocalTime(hour: 23, minute: 30, nanosecond: 500)
        let event = try CapturedLocalEvent(
            date: day, time: time, timeZoneIdentifier: "Asia/Tokyo", instant: instant("2026-10-03T14:30:00Z"))
        #expect(event.instant == (try instant("2026-10-03T14:30:00Z")))
        _ = try CapturedLocalEvent(
            date: day, time: time, timeZoneIdentifier: "Asia/Tokyo", instant: instant("2026-10-03T14:30:00.9Z"))
    }

    @Test("Captured event rejects an instant on another local day or at another local time")
    func instantContradictsLocalTime() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let time = try LocalTime(hour: 23, minute: 30)
        for iso in ["2026-10-03T15:30:00Z", "2026-10-03T14:31:00Z", "2026-10-03T14:30:01Z", "2026-10-02T14:30:00Z"] {
            #expect(throws: DomainValidationError.invalidValue("captured event time")) {
                try CapturedLocalEvent(
                    date: day, time: time, timeZoneIdentifier: "Asia/Tokyo", instant: self.instant(iso))
            }
        }
    }

    @Test("Without a local time the instant must still fall on the captured local date")
    func dateOnlyInstantCheck() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        _ = try CapturedLocalEvent(
            date: day, timeZoneIdentifier: "Asia/Tokyo", instant: instant("2026-10-03T14:30:00Z"))
        #expect(throws: DomainValidationError.invalidValue("captured event time")) {
            try CapturedLocalEvent(
                date: day, timeZoneIdentifier: "Asia/Tokyo", instant: self.instant("2026-10-03T15:30:00Z"))
        }
        _ = try CapturedLocalEvent(date: day, time: LocalTime(hour: 23, minute: 30), timeZoneIdentifier: "Asia/Tokyo")
    }
}
