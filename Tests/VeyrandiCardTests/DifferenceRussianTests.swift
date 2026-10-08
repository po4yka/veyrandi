import Foundation
import SwiftUI
import Testing
import VeyrandiUI

private let housing = SummaryChip(kind: .category(Fixture.housingID, color: .brown), name: "Жильё", glyph: "house")
private let groceries = SummaryChip(
    kind: .category(Fixture.groceriesID, color: .teal), name: "Продукты", glyph: "shopping-basket"
)

private func russian(_ totals: DifferenceTotals, hidden: Bool = false) throws -> DifferenceCardContent {
    DifferenceCardContent(summary: try Fixture.summary(.loaded(totals), hidden: hidden), locale: Fixture.russian)
}

private func shares(_ chips: [SummaryChip], _ amount: String) throws -> [DifferenceTotals.Share] {
    try chips.map { DifferenceTotals.Share(chip: $0, amount: try Fixture.eur(amount)) }
}

@Suite("Difference card in Russian")
struct DifferenceRussianTests {
    @Test("Values: the chip follows a dash bound to the previous word, and a colon follows the chip")
    func values() throws {
        let totals = DifferenceTotals(
            difference: try Fixture.eur("2031.78"), income: try Fixture.side("3410.00"),
            expense: try Fixture.side("1378.22"), largest: try shares([housing], "752.50")
        )
        let content = try russian(totals)
        #expect(
            content.text
                == "Вы получили 3\u{00A0}410,00\u{00A0}€ и потратили 1\u{00A0}378,22\u{00A0}€. "
                + "Больше всего\u{00A0}— Жильё: 752,50\u{00A0}€."
        )
        #expect(content.chipTrailing == ":")
        #expect(content.caption == "Разница\u{00A0}· \(content.period)\u{00A0}· период продолжается")
        #expect(
            content.menu.map(\.title) == [
                "Открыть движение денег", "Открыть Жильё", "Показать списком", "Скрыть суммы",
            ])
        #expect(
            content.accessibilityLabel.hasPrefix(
                "Разница, +2\u{00A0}031,78\u{00A0}€, \(content.period), период продолжается. "))
    }

    @Test(
        "The income and expense forms",
        arguments: [
            (false, true, "Вы получили 3\u{00A0}410,00\u{00A0}€ и потратили примерно 1\u{00A0}378,22\u{00A0}€."),
            (true, false, "Вы получили примерно 3\u{00A0}410,00\u{00A0}€ и потратили 1\u{00A0}378,22\u{00A0}€."),
            (
                true, true,
                "Вы получили примерно 3\u{00A0}410,00\u{00A0}€ и потратили примерно 1\u{00A0}378,22\u{00A0}€."
            ),
        ]
    )
    func estimated(income: Bool, expense: Bool, expected: String) throws {
        let totals = DifferenceTotals(
            difference: try Fixture.eur("2031.78"), income: try Fixture.side("3410.00", estimated: income),
            expense: try Fixture.side("1378.22", estimated: expense)
        )
        #expect(try russian(totals).text == expected)
    }

    @Test("One side only")
    func oneSide() throws {
        let income = DifferenceTotals(
            difference: try Fixture.eur("3410.00"), income: try Fixture.side("3410.00"), expense: nil)
        #expect(try russian(income).text == "Вы получили 3\u{00A0}410,00\u{00A0}€; расходов не учтено.")
        let expense = DifferenceTotals(
            difference: try Fixture.eur("-800.00"), income: nil, expense: try Fixture.side("800.00"))
        #expect(try russian(expense).text == "Доходов не учтено; вы потратили 800,00\u{00A0}€.")
    }

    @Test("Ties name two categories or count more in the genitive case")
    func ties() throws {
        let two = DifferenceTotals(
            difference: try Fixture.eur("-800.00"), income: nil, expense: try Fixture.side("800.00"),
            largest: try shares([housing, groceries], "400.00")
        )
        #expect(try russian(two).text.hasSuffix(" Жильё и Продукты делят наибольшую сумму: по 400,00\u{00A0}€."))
        for (count, phrase) in [(3, "у 3 категорий"), (5, "у 5 категорий"), (21, "у 21 категории")] {
            let many = DifferenceTotals(
                difference: try Fixture.eur("-600.00"), income: nil, expense: try Fixture.side("600.00"),
                largest: try shares(Array(repeating: housing, count: count), "200.00")
            )
            #expect(try russian(many).text.hasSuffix(" Наибольшая сумма \(phrase): по 200,00\u{00A0}€."))
        }
    }

    @Test("Incomplete uses the genitive plural of the record count")
    func incomplete() throws {
        for (count, phrase) in [(1, "1 операции"), (3, "3 операций"), (5, "5 операций")] {
            let totals = DifferenceTotals(
                difference: try Fixture.eur("2031.78"), income: try Fixture.side("3410.00"), expense: nil,
                missingRates: DifferenceTotals.MissingRates(side: .expense, recordCount: count, currencyCodes: ["GEL"])
            )
            let content = try russian(totals)
            #expect(
                content.text
                    == "Вы получили 3\u{00A0}410,00\u{00A0}€. Расход неполный: нет текущего курса для \(phrase) в GEL.")
            #expect(content.hero == .word("Неполные данные"))
            #expect(content.action?.title == "Добавить курс")
        }
        let several = DifferenceTotals(
            difference: try Fixture.eur("2031.78"), income: nil, expense: nil,
            missingRates: DifferenceTotals.MissingRates(side: .both, recordCount: 4, currencyCodes: ["GEL", "TRY"])
        )
        #expect(try russian(several).text == "Доход и расход неполные: нет текущего курса для 4 операций в 2 валютах.")
    }

    @Test("States without a figure and hidden mode")
    func otherStates() throws {
        let empty = try russian(DifferenceTotals(difference: try Fixture.eur("0.00"), income: nil, expense: nil))
        #expect(empty.text == "За \(empty.period) операций нет. Добавьте операцию или импортируйте выписку.")
        #expect(empty.hero == .word("Нет операций"))
        #expect(empty.action?.title == "Добавить операцию")
        let error = DifferenceCardContent(summary: try Fixture.summary(.failed), locale: Fixture.russian)
        #expect(error.text == "За \(error.period) не удалось загрузить операции. Сохранённые операции не изменились.")
        #expect(error.hero == .word("Недоступно"))
        #expect(error.action?.title == "Повторить")
        let hidden = try russian(Fixture.referenceTotals(), hidden: true)
        #expect(hidden.text == "Движение денег за \(hidden.period): суммы скрыты.")
        #expect(hidden.menu.map(\.title) == ["Открыть движение денег", "Показать суммы"])
        let loading = DifferenceCardContent(summary: try Fixture.summary(.loading), locale: Fixture.russian)
        // The period ends with the abbreviation dot of "сент.", so the label does not add a second dot.
        #expect(loading.accessibilityLabel == "Разница, загрузка, \(loading.period)")
        for content in [empty, error, hidden, loading] {
            #expect(!content.text.contains("..") && !content.accessibilityLabel.contains(".."), "\(content.text)")
        }
        let estimate = try russian(Fixture.referenceTotals(expense: Fixture.side("1378.22", estimated: true)))
        #expect(estimate.caption.hasSuffix("\u{00A0}· Оценка"))
        #expect(estimate.menu.map(\.title).contains("Основа пересчёта"))
    }
}

/// Every sentence form, label shape, caption, menu title, and action in Russian; a missing translation falls back
/// to English and shows a Latin word.
@Test("Every Russian string is translated")
func everyRussianStringIsTranslated() throws {
    let chip = SummaryChip(kind: .category(Fixture.housingID, color: .brown), name: "Жильё", glyph: "house")
    let shares = { (count: Int) in
        Array(repeating: DifferenceTotals.Share(chip: chip, amount: try Fixture.eur("200.00")), count: count)
    }
    let incomplete = { (side: DifferenceTotals.IncompleteSide, codes: [String]) in
        DifferenceTotals.MissingRates(side: side, recordCount: 3, currencyCodes: codes)
    }
    let phases: [DifferenceSummary.Phase] = [
        .loading, .failed,
        .loaded(DifferenceTotals(difference: try Fixture.eur("0.00"), income: nil, expense: nil)),
        .loaded(try Fixture.referenceTotals()),
        .loaded(try Fixture.referenceTotals(income: Fixture.side("3410.00", estimated: true))),
        .loaded(
            DifferenceTotals(
                difference: try Fixture.eur("-600.00"), income: nil,
                expense: try Fixture.side("600.00", estimated: true),
                largest: try shares(2))),
        .loaded(
            DifferenceTotals(
                difference: try Fixture.eur("-600.00"), income: nil, expense: try Fixture.side("600.00"),
                largest: try shares(3))),
        .loaded(
            DifferenceTotals(
                difference: try Fixture.eur("0.00"), income: try Fixture.side("3410.00", estimated: true),
                expense: try Fixture.side("1378.22", estimated: true), missingRates: incomplete(.income, ["GEL"]))),
        .loaded(
            DifferenceTotals(
                difference: try Fixture.eur("0.00"), income: nil, expense: nil,
                missingRates: incomplete(.both, ["GEL", "TRY"]))),
    ]
    // Currency codes, and the entered category name of the shared fixture, stay as written.
    let allowed: Set<String> = ["GEL", "TRY", "EUR", "Housing"]
    for phase in phases {
        for hidden in [false, true] {
            for period in [try Fixture.september(), try Fixture.september(.past)] {
                let content = DifferenceCardContent(
                    summary: try Fixture.summary(phase, period: period, hidden: hidden), locale: Fixture.russian)
                let strings =
                    [content.text, content.caption, content.accessibilityLabel, content.action?.title ?? ""]
                    + content.menu.map(\.title)
                for string in strings {
                    let latin = string.split { !$0.isASCII || !$0.isLetter }.map(String.init)
                    #expect(latin.allSatisfy(allowed.contains), "\(string)")
                }
            }
        }
    }
}
