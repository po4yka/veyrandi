import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

private func time(_ hours: String) throws -> NativeLifeTimeValue {
    try NativeLifeTimeValue(hours: ExactRational(ExactDecimal(hours)))
}

private func totals(
    income: String?, expense: String?, life: DifferenceTotals.Life, estimatedExpense: Bool = false
) throws -> DifferenceTotals {
    let earned = try Fixture.eur(income ?? "0")
    let spent = try Fixture.eur(expense ?? "0")
    return DifferenceTotals(
        difference: try earned.subtracting(spent),
        income: try income.map { try Fixture.side($0) },
        expense: try expense.map { try Fixture.side($0, estimated: estimatedExpense) },
        largest: [.init(chip: Fixture.housing, amount: spent)], life: life)
}

private func content(_ totals: DifferenceTotals, hidden: Bool = false, locale: Locale = Fixture.english) throws
    -> DifferenceCardContent
{
    DifferenceCardContent(summary: try Fixture.summary(.loaded(totals), hidden: hidden), locale: locale)
}

@Suite("Difference card in the life-time unit")
struct DifferenceLifeTimeTests {
    private func housing() throws -> DifferenceTotals {
        try totals(
            income: "200.00", expense: "100.00",
            life: .init(
                income: time("10"), expense: time("5"), difference: time("5"),
                largest: [.init(chip: Fixture.housing, value: try time("4"))]))
    }

    @Test("Income of 10 hours and expenses of 5 hours give a positive Difference of 5 hours")
    func difference() throws {
        let content = try content(housing())
        #expect(try content.hero == .time(time("5")))
        #expect(content.accessibilityLabel.hasPrefix("Difference, +5 hours, "))
    }

    @Test("The summary gives the income equivalent, the time spent, the largest category and the question")
    func summary() throws {
        let content = try content(housing())
        #expect(
            content.text
                == "You earned the equivalent of 10 hours and spent 5 hours of your life. "
                + "Most of the time went to Housing: 4 hours. Was it worth the time?")
        #expect(content.chip == Fixture.housing)
        #expect(content.menu.map(\.intent).contains(.openCategory(Fixture.housingID)))
        #expect(!content.text.contains("€"))
    }

    @Test("Zero shows zero hours with no sign")
    func zero() throws {
        let life = DifferenceTotals.Life(income: try time("5"), expense: try time("5"), difference: try time("0"))
        let content = try content(totals(income: "100.00", expense: "100.00", life: life))
        #expect(try content.hero == .time(time("0")))
        #expect(content.accessibilityLabel.hasPrefix("Difference, 0 hours, "))
    }

    @Test("A missing expense equivalent preserves the available income time and the complete expense amount")
    func unavailable() throws {
        let life = DifferenceTotals.Life(income: try time("10"), expense: nil, difference: nil)
        let content = try content(totals(income: "200.00", expense: "100.00", life: life))
        #expect(content.hero == .word("Unavailable"))
        #expect(content.text == "You earned the equivalent of 10 hours. You spent €100.00.")
        #expect(!content.text.contains("Was it worth"))
    }

    @Test("An unavailable income equivalent keeps the expense time and its category")
    func knownExpense() throws {
        let life = try DifferenceTotals.Life(
            income: nil, expense: time("5"), difference: nil,
            largest: [.init(chip: Fixture.housing, value: time("4"))])
        let summary = try content(totals(income: "200.00", expense: "100.00", life: life))
        #expect(summary.hero == .word("Unavailable"))
        #expect(summary.text.contains("You spent 5 hours of your life."))
        #expect(summary.chip == Fixture.housing)
    }

    @Test("An estimated expense and a missing side use their forms")
    func forms() throws {
        let estimated = try content(
            totals(
                income: "200.00", expense: "100.00",
                life: .init(income: time("10"), expense: time("5"), difference: time("5")), estimatedExpense: true))
        let form = "You earned the equivalent of 10 hours and spent an estimated 5 hours of your life."
        #expect(estimated.text.hasPrefix(form))
        let incomeOnly = try content(
            totals(
                income: "200.00", expense: nil,
                life: .init(income: time("10"), expense: time("0"), difference: time("10"))))
        #expect(incomeOnly.text == "You earned the equivalent of 10 hours and recorded no expense.")
        let expenseOnly = try content(
            totals(
                income: nil, expense: "1200.00",
                life: .init(income: time("0"), expense: time("60"), difference: time("-60"))))
        #expect(expenseOnly.text.hasPrefix("You recorded no income and spent 2.5 days of your life."))
        #expect(expenseOnly.accessibilityLabel.hasPrefix("Difference, \u{2212}2.5 days, "))
    }

    @Test("Hidden amounts show the money mask and no time value, chip, or question")
    func hidden() throws {
        let content = try content(housing(), hidden: true)
        #expect(content.hero == .hidden(Fixture.euro))
        #expect(content.text == "Amounts are hidden.")
        #expect(content.chip == nil)
        #expect(content.menu.map(\.intent) == [.openDetail, .showAmounts])
        for fragment in ["hours", "days", "Housing", "worth"] {
            #expect(!content.accessibilityLabel.contains(fragment))
        }
    }

    @Test("The Russian summary keeps the value after a dash")
    func russian() throws {
        let content = try content(housing(), locale: Fixture.russian)
        #expect(
            content.text.hasPrefix(
                "Доход в пересчёте на время\u{00A0}— 10\u{00A0}часов, потрачено\u{00A0}— 5\u{00A0}часов вашей жизни."))
        #expect(content.text.hasSuffix("Это стоило потраченного времени?"))
        #expect(!content.text.contains(".."))
    }

    @Test("Russian shows zero with no sign, a negative Difference with a minus, and the hidden form")
    func russianStates() throws {
        let zero = DifferenceTotals.Life(income: try time("5"), expense: try time("5"), difference: try time("0"))
        let even = try content(totals(income: "100.00", expense: "100.00", life: zero), locale: Fixture.russian)
        #expect(even.accessibilityLabel.hasPrefix("Разница, 0\u{00A0}часов, "))
        let spent = try content(
            totals(
                income: nil, expense: "1200.00",
                life: .init(income: time("0"), expense: time("60"), difference: time("-60"))),
            locale: Fixture.russian)
        #expect(spent.accessibilityLabel.hasPrefix("Разница, \u{2212}2,5\u{00A0}дня, "))
        #expect(spent.text.hasPrefix("Доходов не учтено; потрачено\u{00A0}— 2,5\u{00A0}дня вашей жизни."))
        let masked = try content(housing(), hidden: true, locale: Fixture.russian)
        #expect(masked.hero == .hidden(Fixture.euro))
        for fragment in ["час", "дн", "Housing", "стоило"] {
            #expect(!masked.accessibilityLabel.contains(fragment))
        }
    }

    @Test("The period, the status and the menu stay the same in both units")
    func sameRecordsInBothUnits() throws {
        let life = try content(housing())
        var money = try housing()
        money = DifferenceTotals(
            difference: money.difference, income: money.income, expense: money.expense, largest: money.largest)
        let plain = try content(money)
        #expect(life.period == plain.period)
        #expect(life.status == plain.status)
        #expect(life.caption == plain.caption)
        #expect(life.menu.map(\.intent) == plain.menu.map(\.intent))
        #expect(plain.hero == .value(try Fixture.eur("100.00")))
    }
}
