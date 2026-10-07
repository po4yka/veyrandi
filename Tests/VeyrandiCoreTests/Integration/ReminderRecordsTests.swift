import Foundation
import Testing
import VeyrandiCore

@Suite("Reminder records")
struct ReminderRecordsTests {
    @Test("A day schedule accepts canonical time zones and rejects legacy abbreviations")
    func scheduleTimeZone() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let space = SpaceID()
        for zone in ["America/New_York", "Europe/Berlin", "UTC"] {
            try ReminderSchedule.day(day, timeZoneID: zone).require(spaceID: space)
        }
        for zone in ["EST", "PST", "IST", ""] {
            #expect(throws: DomainValidationError.invalidValue("reminder time zone"), "\(zone)") {
                try ReminderSchedule.day(day, timeZoneID: zone).require(spaceID: space)
            }
        }
    }
}
