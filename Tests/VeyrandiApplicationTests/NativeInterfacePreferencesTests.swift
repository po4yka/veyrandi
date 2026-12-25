import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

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

    @Test(arguments: AppLanguage.allCases)
    func eachLanguageSelectsItsTranslationInAnotherRegion(_ language: AppLanguage) throws {
        let locale = try NativeInterfacePreferences(language: language, regionCode: "GE")
            .displayLocale(overriding: Locale(identifier: "en_US"))
        let translation = Bundle.preferredLocalizations(
            from: AppLanguage.allCases.map(\.rawValue), forPreferences: [locale.identifier(.bcp47)])
        #expect(translation.first == language.rawValue)
        #expect(AppLanguage(matching: locale) == language)
        #expect(locale.region?.identifier == "GE")
        #expect(!language.nativeName.isEmpty)
    }

    @Test(arguments: [
        ("es_ES", AppLanguage.latinAmericanSpanish), ("es_MX", .latinAmericanSpanish), ("pt_PT", .brazilianPortuguese),
        ("zh_CN", .simplifiedChinese), ("zh_TW", .traditionalChinese), ("zh_HK", .traditionalChinese),
        ("zh_SG", .simplifiedChinese), ("fr_CA", .french), ("uk_UA", .ukrainian), ("cs_CZ", .english),
        ("ar_EG", .arabic), ("hi_IN", .hindi), ("nl_BE", .dutch), ("sv_FI", .swedish),
        ("da_DK", .danish), ("nb_NO", .norwegian), ("no_NO", .norwegian), ("nn_NO", .norwegian), ("fi_FI", .finnish),
        ("he_IL", .hebrew), ("iw_IL", .hebrew),
    ])
    func aRegionalLocaleUsesTheNearestLanguage(identifier: String, language: AppLanguage) {
        #expect(AppLanguage(matching: Locale(identifier: identifier)) == language)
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

    @Test(arguments: [
        ("ar_SA@calendar=islamic-umalqura", Calendar.Identifier.gregorian), ("he_IL@calendar=hebrew", .gregorian),
        ("fa_IR@calendar=persian", .gregorian), ("th_TH@calendar=buddhist", .buddhist),
        ("ja_JP@calendar=japanese", .japanese), ("en_US", .gregorian),
    ])
    func otherMonthsGiveWayToFinancialMonths(identifier: String, calendar: Calendar.Identifier) throws {
        let system = Locale(identifier: identifier)
        let shown = try NativeInterfacePreferences().displayLocale(overriding: system)
        #expect(shown.calendar.identifier == calendar)
        #expect(shown.region == system.region)
        #expect(shown.language.languageCode == system.language.languageCode)
        #expect(shown.calendar.firstWeekday == system.calendar.firstWeekday)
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
