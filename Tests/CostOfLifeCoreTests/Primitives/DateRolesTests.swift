import CostOfLifeCore
import Foundation
import Testing

struct DateRolesTests {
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
}
