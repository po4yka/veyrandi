import Foundation
import Testing

@testable import VeyrandiUI

/// The in-app language sets only the environment locale. These strings were resolved against the process language
/// and now go through `Localizer` with that locale, so a Russian interface on an English system shows Russian.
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
}
