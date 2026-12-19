import Foundation
import SwiftUI
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiUI

private func time(
    _ hours: String, _ meaning: NativeFigure.Meaning = .level, estimated: Bool = false,
    locale: Locale = Fixture.english
) throws -> FigureTime {
    let basis = try #require(NativeLifeTime(settings: .init(payPerHour: Fixture.eur("20")), jobs: [], rates: nil))
    let value = try ExactRational(ExactDecimal(hours))
    let figures = FigureRenderer(selected: true, lifeTime: basis, hidden: false, locale: locale)
    let entry = FigureEntry(hours: value, money: value, as: meaning, estimated: estimated)
    return try #require(figures.times([entry])?.first)
}

private func totals(
    income: String?, expense: String?, life: DifferenceTotals.Life, estimatedIncome: Bool = false,
    estimatedExpense: Bool = false
) throws -> DifferenceTotals {
    let earned = try Fixture.eur(income ?? "0")
    let spent = try Fixture.eur(expense ?? "0")
    return DifferenceTotals(
        difference: try earned.subtracting(spent),
        income: try income.map { try Fixture.side($0, estimated: estimatedIncome) },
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
    private func housing(locale: Locale = Fixture.english) throws -> DifferenceTotals {
        try totals(
            income: "200.00", expense: "100.00",
            life: .init(
                income: time("10", locale: locale), expense: time("5", locale: locale),
                difference: time("5", .change, locale: locale),
                largest: [.init(chip: Fixture.housing, value: try time("4", locale: locale))]))
    }

    @Test("Income of 10 hours and expenses of 5 hours give a positive Difference of 5 hours")
    func difference() throws {
        let content = try content(housing())
        #expect(try content.hero == .time(time("5", .change)))
        #expect(content.accessibilityLabel.hasPrefix("Difference, +5 hours, "))
    }

    @Test("A converted largest category shows its time with the estimate mark and speaks it with about")
    func estimatedLargest() throws {
        let largest = try time("4", estimated: true)
        let totals = try totals(
            income: "200.00", expense: "100.00",
            life: .init(
                income: time("10"), expense: time("5"), difference: time("5"),
                largest: [.init(chip: Fixture.housing, value: largest)]))
        #expect(largest.phrase.shown == "\u{2248}\u{00A0}4 hours")
        #expect(try content(totals).text.contains("Most of the time went to Housing: about 4 hours."))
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

    @Test("The period chip keeps the category chip, adds no action and speaks the period total once")
    func periodChip() throws {
        let content = try content(housing())
        #expect(content.chip == Fixture.housing)
        #expect(content.menu.map(\.intent).contains(.openCategory(Fixture.housingID)))
        #expect(!content.menu.contains { "\($0.intent)".lowercased().contains("period") })
        #expect(content.accessibilityLabel.components(separatedBy: "5 hours of your life").count == 2)
        #expect(content.text.components(separatedBy: "5 hours").count == 2)
    }

    @Test("Hidden amounts leave no period chip, no time and no category chip")
    func hiddenPeriodChip() throws {
        let content = try content(housing(), hidden: true)
        #expect(content.chip == nil)
        #expect(!content.text.contains("hours"))
        #expect(!content.accessibilityLabel.contains("hours"))
        #expect(content.sentences.allSatisfy { $0.form != "lifeFlow-true-true" })
    }

    @Test("Zero shows zero hours with no sign")
    func zero() throws {
        let life = DifferenceTotals.Life(
            income: try time("5"), expense: try time("5"), difference: try time("0", .change))
        let content = try content(totals(income: "100.00", expense: "100.00", life: life))
        #expect(try content.hero == .time(time("0", .change)))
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
                life: .init(
                    income: time("10"), expense: time("5", estimated: true),
                    difference: time("5", .change, estimated: true)),
                estimatedExpense: true))
        let form = "You earned the equivalent of 10 hours and spent about 5 hours of your life."
        #expect(estimated.text.hasPrefix(form))
        let incomeOnly = try content(
            totals(
                income: "200.00", expense: nil,
                life: .init(income: time("10"), expense: time("0"), difference: time("10", .change))))
        #expect(incomeOnly.text == "You earned the equivalent of 10 hours and recorded no expense.")
        let expenseOnly = try content(
            totals(
                income: nil, expense: "1200.00",
                life: .init(income: time("0"), expense: time("60"), difference: time("-60", .change))))
        #expect(expenseOnly.text.hasPrefix("You recorded no income and spent 7.5 work days of your life."))
        #expect(expenseOnly.accessibilityLabel.hasPrefix("Difference, \u{2212}7.5 work days, "))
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
        let content = try content(housing(locale: Fixture.russian), locale: Fixture.russian)
        #expect(
            content.text.hasPrefix(
                "Доход в пересчёте на время\u{00A0}— 10\u{00A0}часов, потрачено\u{00A0}— 5\u{00A0}часов вашей жизни."))
        #expect(content.text.hasSuffix("Это стоило потраченного времени?"))
        #expect(!content.text.contains(".."))
    }

    @Test("Russian shows zero with no sign, a negative Difference with a minus, and the hidden form")
    func russianStates() throws {
        let russian = Fixture.russian
        let zero = DifferenceTotals.Life(
            income: try time("5", locale: russian), expense: try time("5", locale: russian),
            difference: try time("0", .change, locale: russian))
        let even = try content(totals(income: "100.00", expense: "100.00", life: zero), locale: Fixture.russian)
        #expect(even.accessibilityLabel.hasPrefix("Разница, 0\u{00A0}часов, "))
        let spent = try content(
            totals(
                income: nil, expense: "1200.00",
                life: .init(
                    income: time("0", locale: russian), expense: time("60", locale: russian),
                    difference: time("-60", .change, locale: russian))),
            locale: Fixture.russian)
        #expect(spent.accessibilityLabel.hasPrefix("Разница, \u{2212}7,5\u{00A0}рабочего дня, "))
        #expect(spent.text.hasPrefix("Доходов не учтено; потрачено\u{00A0}— 7,5\u{00A0}рабочего дня вашей жизни."))
        let masked = try content(housing(locale: russian), hidden: true, locale: Fixture.russian)
        #expect(masked.hero == .hidden(Fixture.euro))
        for fragment in ["час", "дн", "Housing", "стоило"] {
            #expect(!masked.accessibilityLabel.contains(fragment))
        }
    }

    @Test("Income, expenses and credits have the correct unit and sign on screen and in VoiceOver")
    func rowUnits() throws {
        let income = try time("0.75", .income)
        #expect(income.shown == "equivalent of +45 min")
        #expect(income.spoken == "equivalent of +45 minutes")
        let cost = try time("-30.5", .cost)
        #expect(cost.shown == "30.5 h")
        #expect(cost.spoken == "30.5 hours")
        let credit = try time("60", .change)
        #expect(credit.shown == "+7.5 wd")
        #expect(credit.spoken == "+7.5 work days")
    }

    @Test(
        "Russian cost details use the unit and grammatical form of the displayed value",
        arguments: [
            ("0.1", "6 минут вашей жизни"), ("1", "1 час вашей жизни"), ("1.5", "1,5 часа вашей жизни"),
            ("48", "6 рабочих дней вашей жизни"), ("60", "7,5 рабочего дня вашей жизни"),
            ("176", "22 рабочих дня вашей жизни"),
        ])
    func russianCostDetail(hours: String, expected: String) throws {
        let basis = try #require(NativeLifeTime(settings: .init(payPerHour: Fixture.eur("20")), jobs: [], rates: nil))
        let figures = FigureRenderer(selected: true, lifeTime: basis, hidden: false, locale: Fixture.russian)
        let result = try #require(figures.life(hours: ExactRational(ExactDecimal(hours))))
        #expect(result.replacingOccurrences(of: "\u{00a0}", with: " ") == expected)
    }

    #if os(macOS)
        @MainActor
        private func checkRender(
            _ totals: DifferenceTotals, name: String, locale: Locale = Fixture.english,
            hero: String, spokenHero: String, phrases: [String]
        ) throws {
            let summary = try Fixture.summary(.loaded(totals))
            let card = DifferenceCardContent(summary: summary, locale: locale)
            let fixture = DifferenceRenderFixture(
                summary: summary, locale: locale, dynamicType: .large, surface: .lead, scheme: .light,
                expected: [hero] + phrases, forbidden: [])
            let render = try DifferenceRenderSupport.render(fixture, name: name)
            for phrase in fixture.expected {
                #expect(render.contains(phrase), "Expected \(phrase) in \(render.readings)")
            }
            #expect(card.accessibilityLabel.contains(spokenHero))
            let spoken = card.accessibilityLabel.replacingOccurrences(of: "\u{00a0}", with: " ")
            for phrase in phrases {
                #expect(spoken.contains(phrase), "Expected \(phrase) in \(spoken)")
            }
        }

        @MainActor @Test func estimateShowsOnlyThePresentSideInBothLanguages() throws {
            let income = try totals(
                income: "15", expense: nil,
                life: .init(
                    income: time("0.75", estimated: true), expense: time("0"),
                    difference: time("0.75", .change)),
                estimatedIncome: true)
            try checkRender(
                income, name: "estimated-time-income", hero: "+45 min", spokenHero: "+45 minutes",
                phrases: ["45 minutes", "recorded no expense"])
            let expense = try totals(
                income: nil, expense: "1200",
                life: .init(
                    income: time("0", locale: Fixture.russian),
                    expense: time("60", estimated: true, locale: Fixture.russian),
                    difference: time("-60", .change, locale: Fixture.russian)),
                estimatedExpense: true)
            try checkRender(
                expense, name: "estimated-time-expense-ru", locale: Fixture.russian,
                hero: "−7,5 раб. дн.", spokenHero: "−7,5\u{00a0}рабочего дня",
                phrases: ["Доходов не учтено", "7,5 рабочего дня вашей жизни"])
        }

        @MainActor @Test func unavailableIncomeKeepsTheExpenseTimeAndCategoryVisibleAndSpoken() throws {
            let data = try totals(
                income: "200", expense: "100",
                life: .init(
                    income: nil, expense: time("5"), difference: nil,
                    largest: [.init(chip: Fixture.housing, value: time("4"))]))
            try checkRender(
                data, name: "time-missing-income", hero: "Unavailable", spokenHero: "Unavailable",
                phrases: ["You earned €200.00", "You spent 5 hours of your life", "Housing", "4 hours"])
        }

        @MainActor @Test func tiedCategoriesNameTheLeadersOrGiveTheirCountInTime() throws {
            let fourHours = try time("4")
            let leaders = [
                Fixture.housing, Fixture.groceries, SummaryChip(kind: .uncategorized, name: "Uncategorized"),
            ]
            for count in [2, 3] {
                let expense = count * 4
                let data = try totals(
                    income: "400", expense: String(expense * 20),
                    life: .init(
                        income: time("20", estimated: true), expense: time(String(expense), estimated: count == 3),
                        difference: time(String(20 - expense), .change, estimated: true),
                        largest: leaders.prefix(count).map { .init(chip: $0, value: fourHours) }),
                    estimatedIncome: true, estimatedExpense: count == 3)
                let names = count == 2 ? "Housing and Groceries" : "3 categories"
                let qualifier = count == 2 ? "spent 8 hours" : "12 hours of your life"
                try checkRender(
                    data, name: "time-tie-\(count)", hero: "+\(20 - expense) h", spokenHero: "+\(20 - expense) hours",
                    phrases: ["equivalent of", "20 hours", qualifier, names, "4 hours each"])
            }
        }
    #endif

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
