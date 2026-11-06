import Foundation
import Testing
import VeyrandiApplication

struct NativeInterfacePreferencesTests {
    @Test func explicitLanguageAndRegionPreserveCalendarAndTimezone() throws {
        var components = Locale.Components(languageCode: "en", languageRegion: "US")
        components.calendar = .buddhist
        components.timeZone = TimeZone(identifier: "Asia/Tbilisi")
        let original = Locale(components: components)
        let choices = try NativeInterfacePreferences(language: .russian, regionCode: "ru")
        let changed = choices.displayLocale(overriding: original)
        #expect(choices.regionCode == "RU")
        #expect(changed.language.languageCode?.identifier == "ru")
        #expect(changed.region?.identifier == "RU")
        #expect(changed.calendar.identifier == original.calendar.identifier)
        #expect(changed.timeZone == original.timeZone)
    }

    @Test func systemAndIndependentLanguageRegionSelections() throws {
        let original = Locale(identifier: "ru_GE")
        #expect(try NativeInterfacePreferences().displayLocale(overriding: original) == original)
        let english = try NativeInterfacePreferences(language: .english).displayLocale(overriding: original)
        #expect(english.language.languageCode?.identifier == "en")
        #expect(english.region?.identifier == "GE")
        let region = try NativeInterfacePreferences(regionCode: "US").displayLocale(overriding: original)
        #expect(region.language.languageCode?.identifier == "ru")
        #expect(region.region?.identifier == "US")
    }

    @Test(arguments: [(NativeWeekStart.monday, 2), (.sunday, 1)])
    func weekStartOverridesTheRegionDefault(start: NativeWeekStart, weekday: Int) throws {
        for system in ["en_US", "ru_RU"] {
            let choice = try NativeInterfacePreferences(weekStart: start)
            #expect(choice.displayLocale(overriding: Locale(identifier: system)).calendar.firstWeekday == weekday)
        }
    }

    @Test func systemWeekStartKeepsTheRegionDefault() throws {
        let original = Locale(identifier: "en_US")
        #expect(try NativeInterfacePreferences().weekStart == .system)
        #expect(try NativeInterfacePreferences().displayLocale(overriding: original).calendar.firstWeekday == 1)
    }

    @Test(arguments: ["", "EU", "ZZ", "RUS", "ıe", "123"])
    func invalidRegionsAreRejected(_ code: String) {
        #expect(throws: (any Error).self) { try NativeInterfacePreferences(regionCode: code) }
    }
}
