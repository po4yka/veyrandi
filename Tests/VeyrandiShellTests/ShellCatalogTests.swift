import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiUI

private let shellKeys = [
    "Overview", "Transactions", "Planning", "Capital", "Analytics",
    "Add", "More", "Search", "Ask AI", "Settings",
    "Personal", "Settings · %@", "Space: %@",
    "Privacy", "Hides amounts and the digits in names. The setting stays after the app restarts.",
]

private let existingKeys = ["Hide amounts", "Show amounts"]

private let checkedKeys = shellKeys + existingKeys

private let plainKeys = checkedKeys.filter { !$0.contains("%") }

private typealias Strings = [String: [String: Any]]

private func catalog(_ path: String = "Sources/VeyrandiUI/Resources/Localizable.xcstrings") throws -> Strings {
    let url = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../" + path).standardized
    let root = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
    return try #require(root["strings"] as? Strings)
}

private func value(_ key: String, _ language: String, in strings: Strings) -> String? {
    let localizations = strings[key]?["localizations"] as? [String: [String: Any]]
    return (localizations?[language]?["stringUnit"] as? [String: String])?["value"]
}

private func placeholders(in text: String) -> [String] {
    text.matches(of: /%(?:\d+\$)?(?:ll)?[@df]/).map { String($0.output.replacing(/\d+\$/, with: "")) }.sorted()
}

@Suite("Shell catalog")
struct ShellCatalogTests {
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
            ("Choose the charge currency.", "Выберите валюту списания."),
            ("Price options", "Варианты цены"),
            ("Schedule options", "Настройки расписания"),
            ("Enter a positive quantity.", "Введите количество больше нуля."),
            ("Check again", "Проверить ещё раз"),
            ("Question", "Вопрос"),
            ("Check save status", "Проверить статус сохранения"),
            ("Close", "Закрыть"),
            ("Save file", "Сохранить файл"),
            ("Retry original export", "Повторить исходный экспорт"),
            ("From date", "Начальная дата"),
            ("Choose actual record", "Выбрать фактическую запись"),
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

    @Test("The deposit account has the name that the Mac app uses, not the name of a refundable deposit")
    func depositAccountName() throws {
        let key = AccountType.deposit.titleKey
        let strings = try catalog(), mac = try catalog("Mac/Localizable.xcstrings")
        let languages = try #require(mac["Deposit"]?["localizations"] as? [String: Any]).keys
        #expect(languages.contains("ru"))
        for language in languages {
            #expect(value(key, language, in: strings) == value("Deposit", language, in: mac), "\(language)")
        }
        #expect(Localizer(locale: englishLocale)(String.LocalizationValue(key)) == "Deposit")
        #expect(Localizer(locale: russianLocale)(String.LocalizationValue(key)) == "Вклад")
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

    @Test("The Russian week comparison names the later week first")
    func weekComparison() {
        let (localize, amount) = (Localizer(locale: russianLocale), "5 €")
        let (first, second) = ("1–7 окт.", "8–14 окт.")
        let rose = localize("Spending rose \(amount) from \(first) to \(second).")
        let fell = localize("Spending fell \(amount) from \(first) to \(second).")
        let same = localize("Spending did not change from \(first) to \(second).")
        #expect(Localizer.endingOnce(rose) == "Расходы за 8–14 окт. на 5 € больше, чем за 1–7 окт.")
        #expect(Localizer.endingOnce(fell) == "Расходы за 8–14 окт. на 5 € меньше, чем за 1–7 окт.")
        #expect(Localizer.endingOnce(same) == "Расходы за 8–14 окт. такие же, как за 1–7 окт.")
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
