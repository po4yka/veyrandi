import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeImportUkrainianTests {
    @Test func ukrainianBankHeadingsMapToColumns() {
        let columns = NativeImportSettings.guessColumns(
            [
                "Дата і час операції", "Сума в валюті картки (UAH)", "Валюта", "Рахунок", "Категорія", "Отримувач",
                "Призначення платежу",
            ])
        #expect(columns[.date] == "Дата і час операції")
        #expect(columns[.amount] == "Сума в валюті картки (UAH)")
        #expect(columns[.currency] == "Валюта")
        #expect(columns[.account] == "Рахунок")
        #expect(columns[.category] == "Категорія")
        #expect(columns[.payee] == "Отримувач")
        #expect(columns[.note] == "Призначення платежу")
    }

    @Test func ukrainianValuesReadAsAmountsDatesAndRepeats() throws {
        let amount = try NativeImportValues.amount("-1\u{00A0}250,50 грн", decimalSeparator: ",")
        #expect(amount == (try ExactDecimal("-1250.50")))
        #expect(NativeImportValues.dateFormats(for: ["24.09.2026 10:15:00"]).first == "dd.MM.yyyy HH:mm:ss")
        #expect(NativeImportRepeat(word: "Щомісяця") == .monthly)
        #expect(NativeImportAccountTypes.type("Готівка") == .cash)
    }

    @Test func windows1251UkrainianFileIsReadAsCyrillic() throws {
        let data = try #require(
            "Дата;Сума;Опис\n24.09.2026;-50,00;Їжа і напої, рік\n".data(using: .windowsCP1251))
        #expect(NativeTextEncoding.choices(for: data).first == .windows1251)
    }
}
