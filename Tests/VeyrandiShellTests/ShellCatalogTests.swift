import Foundation
import Testing

@testable import VeyrandiUI

/// The 24 new keys of design decision 12.
private let shellKeys = [
    "Overview", "Transactions", "Planning", "Capital", "Analytics",
    "Add", "More", "Search", "Ask AI", "Settings",
    "Personal", "Settings · %@", "Space: %@",
    "Overview is not available yet", "Transactions are not available yet", "Planning is not available yet",
    "Capital is not available yet", "Analytics is not available yet",
    "Nothing is stored or shown here yet.",
    "Adding records is not available yet", "Analysis is not available yet", "No transactions to search yet",
    "Privacy", "Hides amounts across the app. The setting resets when the app restarts.",
]

/// Keys that earlier changes added and the shell reuses.
private let existingKeys = ["Hide amounts", "Show amounts"]

private let checkedKeys = shellKeys + existingKeys

/// The keys that resolve without a format argument.
private let plainKeys = checkedKeys.filter { !$0.contains("%") }

private typealias Strings = [String: [String: Any]]

/// The compiled catalog omits English values that equal their key, so the tests read the source catalog.
private func catalog() throws -> Strings {
    let url = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "../../Sources/VeyrandiUI/Resources/Localizable.xcstrings").standardized
    let root = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
    return try #require(root["strings"] as? Strings)
}

/// The plain string unit of one language, or nil when the entry or the value is missing.
private func value(_ key: String, _ language: String, in strings: Strings) -> String? {
    let localizations = strings[key]?["localizations"] as? [String: [String: Any]]
    return (localizations?[language]?["stringUnit"] as? [String: String])?["value"]
}

/// The format specifiers of a value without their position, in sorted order.
private func placeholders(in text: String) -> [String] {
    text.matches(of: /%(?:\d+\$)?(?:ll)?[@df]/).map { String($0.output.replacing(/\d+\$/, with: "")) }.sorted()
}

@Suite("Shell catalog")
struct ShellCatalogTests {
    @Test("The Settings data section resolves in both supported languages")
    func settingsDataSectionResolvesInBothLanguages() {
        #expect(Localizer(locale: englishLocale)("Data") == "Data")
        #expect(Localizer(locale: russianLocale)("Data") == "Данные")
    }

    @Test("The Transactions selection commands resolve in both supported languages")
    func transactionSelectionActionsResolveInBothLanguages() {
        #expect(Localizer(locale: englishLocale)("Select") == "Select")
        #expect(Localizer(locale: englishLocale)("Done") == "Done")
        #expect(Localizer(locale: russianLocale)("Select") == "Выбрать")
        #expect(Localizer(locale: russianLocale)("Done") == "Готово")
    }

    @Test(
        "Native command labels resolve in both supported languages",
        arguments: [
            ("English", "Английский"),
            ("Russian", "Русский"),
            ("Check again", "Проверить ещё раз"),
            ("Question", "Вопрос"),
            ("Check save status", "Проверить статус сохранения"),
            ("Close", "Закрыть"),
            ("Save file", "Сохранить файл"),
            ("Retry original export", "Повторить исходный экспорт"),
            ("From date", "Начальная дата"),
            ("Choose actual record", "Выбрать фактическую операцию"),
        ]
    )
    func nativeCommandsResolveInBothLanguages(english: String, russian: String) {
        let key = String.LocalizationValue(english)
        #expect(Localizer(locale: englishLocale)(key) == english)
        #expect(Localizer(locale: russianLocale)(key) == russian)
    }

    @Test("Each key has an English value equal to the key and a Russian value", arguments: checkedKeys)
    func bothLanguages(key: String) throws {
        let strings = try catalog()
        #expect(value(key, "en", in: strings) == key)
        let russian = try #require(value(key, "ru", in: strings))
        #expect(russian.isEmpty == false)
    }

    @Test("Each new shell entry has the manual extraction state", arguments: shellKeys)
    func manualExtraction(key: String) throws {
        #expect(try catalog()[key]?["extractionState"] as? String == "manual")
    }

    @Test("The English and Russian values have the same placeholders", arguments: checkedKeys)
    func samePlaceholders(key: String) throws {
        let strings = try catalog()
        let english = try #require(value(key, "en", in: strings))
        let russian = try #require(value(key, "ru", in: strings))
        #expect(placeholders(in: english) == placeholders(in: russian))
    }

    @Test("No value has an emoji or an exclamation mark", arguments: checkedKeys)
    func plainText(key: String) throws {
        let strings = try catalog()
        for language in ["en", "ru"] {
            let text = try #require(value(key, language, in: strings))
            #expect(text.contains("!") == false && text.contains("\u{FF01}") == false, "\(language) value of \(key)")
            #expect(text.unicodeScalars.contains { $0.properties.isEmoji && $0.value > 0xFF } == false)
        }
    }

    @Test("A key resolves to its Russian catalog value", arguments: plainKeys)
    func russianResolves(key: String) throws {
        let expected = try #require(value(key, "ru", in: try catalog()))
        #expect(Localizer(locale: russianLocale)(String.LocalizationValue(key)) == expected)
    }

    @Test(
        "Each destination title resolves to the title of the spec",
        arguments: [
            (RootDestination.overview, "Overview", "Обзор"),
            (.transactions, "Transactions", "Операции"),
            (.planning, "Planning", "Планирование"),
            (.capital, "Capital", "Капитал"),
            (.analytics, "Analytics", "Аналитика"),
        ]
    )
    func destinationTitle(destination: RootDestination, english: String, russian: String) {
        let key = String.LocalizationValue(destination.titleKey)
        #expect(Localizer(locale: englishLocale)(key) == english)
        #expect(Localizer(locale: russianLocale)(key) == russian)
    }

    @Test(
        "Each empty-state title key is a shell key that resolves in both languages", arguments: RootDestination.allCases
    )
    func emptyTitle(destination: RootDestination) throws {
        let key = destination.emptyTitleKey
        #expect(shellKeys.contains(key))
        let russian = try #require(value(key, "ru", in: try catalog()))
        #expect(Localizer(locale: englishLocale)(String.LocalizationValue(key)) == key)
        #expect(Localizer(locale: russianLocale)(String.LocalizationValue(key)) == russian)
    }

    @Test(
        "Each command title resolves to the title of the spec",
        arguments: [
            (ContextCommand.amounts, false, "Hide amounts", "Скрыть суммы"),
            (.amounts, true, "Show amounts", "Показать суммы"),
            (.search, false, "Search", "Поиск"),
            (.askAI, false, "Ask AI", "Спросить ИИ"),
        ]
    )
    func commandTitle(command: ContextCommand, hidden: Bool, english: String, russian: String) {
        let key = String.LocalizationValue(command.titleKey(amountsHidden: hidden))
        #expect(Localizer(locale: englishLocale)(key) == english)
        #expect(Localizer(locale: russianLocale)(key) == russian)
    }

    @Test(
        "The avatar and space menu labels resolve with the space name",
        arguments: [
            (englishLocale, "Settings · Personal", "Space: Personal"),
            (russianLocale, "Настройки · Личное", "Пространство: Личное"),
        ]
    )
    func formatKeys(locale: Locale, avatar: String, menu: String) {
        let localize = Localizer(locale: locale)
        let name = ShellSpace.personal(locale: locale).name
        #expect(localize("Settings · \(name)") == avatar)
        #expect(localize("Space: \(name)") == menu)
    }
}
