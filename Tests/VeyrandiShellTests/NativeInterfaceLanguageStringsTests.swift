import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiUI

@Suite("Interface language strings")
struct NativeInterfaceLanguageStringsTests {
    @Test(
        "Strings of the environment locale resolve in Russian",
        arguments: [
            ("Account", "Счёт"),
            ("Local space", "Локальное пространство"),
            ("Debt", "Долг"),
            ("Investment holding", "Инвестиционная позиция"),
            ("Amounts are hidden", "Суммы скрыты"),
            ("Unavailable", "Недоступно"),
            ("Unknown", "Неизвестно"),
            ("Planning draft", "Черновик планирования"),
            ("Backup file", "Файл резервной копии"),
            ("Date", "Дата"),
            ("Value", "Значение"),
            ("Edit", "Изменить"),
        ]
    )
    func resolvesInRussian(english: String, russian: String) {
        let key = String.LocalizationValue(english)
        #expect(Localizer(locale: englishLocale)(key) == english)
        #expect(Localizer(locale: russianLocale)(key) == russian)
    }

    @Test(
        "New interface strings have a Russian translation",
        arguments: [
            ("Could not load records", "Не удалось загрузить записи"),
            ("The on-device model is ready.", "Модель на устройстве готова."),
            ("Slate", "Сланец"),
            ("Sage", "Шалфей"),
            ("Stone", "Камень"),
            ("Graphite", "Графит"),
        ]
    )
    func newStringsResolveInRussian(english: String, russian: String) {
        let key = String.LocalizationValue(english)
        #expect(Localizer(locale: englishLocale)(key) == english)
        #expect(Localizer(locale: russianLocale)(key) == russian)
    }

    @Test("Time zone search matches the localized name and the identifier")
    func timeZoneSearch() {
        let name = NativeTimeZoneName.name("Europe/Moscow", locale: russianLocale)
        #expect(name != "Europe/Moscow")
        #expect(NativeTimeZoneName.matches("Europe/Moscow", name: name, query: "Моск"))
        #expect(NativeTimeZoneName.matches("America/New_York", name: "Eastern Time", query: "new york"))
        #expect(!NativeTimeZoneName.matches("Asia/Tbilisi", name: "Georgia Standard Time", query: "Berlin"))
        #expect(NativeTimeZoneName.matches("Asia/Tbilisi", name: "Georgia Standard Time", query: " "))
        #expect(NativeTimeZoneName.identifiers.contains("UTC"))
    }

    private static let languages = [
        "de", "en", "es-419", "fr", "it", "ja", "ko", "pt-BR", "ru", "tr", "zh-Hans", "zh-Hant",
    ]

    @Test("A date before the final period does not double it", arguments: languages)
    func aDateDoesNotDoubleThePeriod(language: String) throws {
        let locale = Locale(identifier: language)
        let date = try #require(
            NativeFinancialDay.display(FinancialDate(year: 2026, month: 10, day: 7)))
        let localizer = Localizer(locale: locale)
        for style: Date.FormatStyle in [
            .dateTime.day().month().year(), .dateTime.day().month(), .dateTime.month().year(),
        ] {
            let day = date.formatted(style.locale(locale))
            for sentence in [
                localizer("The plan renews on \(day)."),
                localizer("The plan renews for \("23,91 €") on \(day)."),
                localizer("The price changes on \(day)."),
                localizer("\(2) records could match: \(day)."),
                localizer("Prices from the model list of \(day)."),
                localizer("Prices from the provider's price page of \(day)."),
                localizer("The plan pays \("23,91 €") in \(3) months, from \(day) to \(day)."),
                localizer("No records for \(day). Add a transaction or import a statement."),
            ] {
                #expect(sentence.contains(day))
                #expect(!sentence.contains(".."))
            }
        }
    }

    @Test func aRussianRenewalEndsWithOnePeriod() {
        let localizer = Localizer(locale: russianLocale)
        #expect(
            localizer("The plan renews for \("23,91 €") on \("7 окт. 2026 г.").")
                == "Подписка продлевается за 23,91 € 7 окт. 2026 г.")
    }

    @Test(
        "A sentence keeps one period after an abbreviation",
        arguments: [
            ("Подписка продлевается 7 окт. 2026 г..", "Подписка продлевается 7 окт. 2026 г."),
            (
                "Keine Einträge für 1.–24. Sept.. Füge eine Buchung hinzu.",
                "Keine Einträge für 1.–24. Sept. Füge eine Buchung hinzu."
            ),
            ("Loading...", "Loading..."),
            ("../ledger..backup", "../ledger..backup"),
            ("The plan renews on Oct 7, 2026.", "The plan renews on Oct 7, 2026."),
        ])
    func singlePeriods(text: String, expected: String) {
        #expect(text.withSinglePeriods == expected)
    }
}
