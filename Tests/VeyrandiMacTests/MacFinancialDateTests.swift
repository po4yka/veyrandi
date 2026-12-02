import Foundation
import Testing
import VeyrandiCore

struct MacFinancialDateTests {
    @Test func aSkippedCivilDayKeepsItsFinancialDate() throws {
        let day = try FinancialDate(year: 2011, month: 12, day: 30)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Pacific/Apia"))
        #expect(
            MacFinancialDateText.label(day, locale: Locale(identifier: "en_US"), calendar: calendar) == "Dec 30, 2011")
    }
}
