import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiUI

@Suite("Figure renderer")
struct FigureRendererTests {
    struct Form: Sendable, CustomTestStringConvertible {
        let amount: String
        let meaning: NativeFigure.Meaning
        let locale: Locale
        let shown: String
        let spoken: String
        var testDescription: String { "\(meaning) \(amount) in \(locale.identifier)" }
    }

    private static let forms: [Form] = [
        .init(amount: "-480", meaning: .cost, locale: Fixture.english, shown: "24 h", spoken: "24 hours"),
        .init(amount: "-480", meaning: .cost, locale: Fixture.russian, shown: "24 ч", spoken: "24\u{00A0}часа"),
        .init(amount: "-15", meaning: .cost, locale: Fixture.english, shown: "45 min", spoken: "45 minutes"),
        .init(
            amount: "-15", meaning: .cost, locale: Fixture.russian,
            shown: "45\u{00A0}мин", spoken: "45\u{00A0}минут"),
        .init(
            amount: "160", meaning: .income, locale: Fixture.english, shown: "equivalent of +8 h",
            spoken: "equivalent of +8 hours"),
        .init(
            amount: "160", meaning: .income, locale: Fixture.russian, shown: "эквивалент +8 ч",
            spoken: "эквивалент +8\u{00A0}часов"),
        .init(amount: "60", meaning: .cost, locale: Fixture.english, shown: "3 h", spoken: "3 hours"),
        .init(amount: "60", meaning: .cost, locale: Fixture.russian, shown: "3 ч", spoken: "3\u{00A0}часа"),
        .init(amount: "60", meaning: .change, locale: Fixture.english, shown: "+3 h", spoken: "+3 hours"),
        .init(
            amount: "-60", meaning: .change, locale: Fixture.russian,
            shown: "\u{2212}3 ч", spoken: "\u{2212}3\u{00A0}часа"),
        .init(
            amount: "-9600", meaning: .level, locale: Fixture.english,
            shown: "\u{2212}60 wd", spoken: "\u{2212}60 work days"),
        .init(
            amount: "-9600", meaning: .level, locale: Fixture.russian,
            shown: "\u{2212}60\u{00A0}раб.\u{00A0}дн.", spoken: "\u{2212}60\u{00A0}рабочих дней"),
        .init(amount: "0", meaning: .level, locale: Fixture.english, shown: "0 h", spoken: "0 hours"),
        .init(amount: "958", meaning: .level, locale: Fixture.english, shown: "47.9 h", spoken: "47.9 hours"),
        .init(amount: "960", meaning: .level, locale: Fixture.english, shown: "6 wd", spoken: "6 work days"),
        .init(amount: "9600", meaning: .level, locale: Fixture.english, shown: "60 wd", spoken: "60 work days"),
        .init(amount: "1440", meaning: .cost, locale: Fixture.english, shown: "9 wd", spoken: "9 work days"),
        .init(
            amount: "-60", meaning: .income, locale: Fixture.english, shown: "equivalent of \u{2212}3 h",
            spoken: "equivalent of \u{2212}3 hours"),
        .init(
            amount: "-60", meaning: .level, locale: Fixture.english, shown: "\u{2212}3 h",
            spoken: "\u{2212}3 hours"),
        .init(
            amount: "-60", meaning: .change, locale: Fixture.english, shown: "\u{2212}3 h",
            spoken: "\u{2212}3 hours"),
        .init(amount: "0", meaning: .income, locale: Fixture.english, shown: "0 h", spoken: "0 hours"),
    ]

    private let day: FinancialDate
    private let time: NativeLifeTime

    init() throws {
        day = try FinancialDate(year: 2026, month: 3, day: 10)
        time = try #require(NativeLifeTime(settings: .init(payPerHour: Fixture.eur("20")), jobs: [], rates: nil))
    }

    private func renderer(
        selected: Bool = true, basis: Bool = true, hidden: Bool = false, locale: Locale = Fixture.english
    ) -> FigureRenderer {
        FigureRenderer(selected: selected, lifeTime: basis ? time : nil, hidden: hidden, locale: locale)
    }

    private func figure(
        _ amount: String, _ meaning: NativeFigure.Meaning = .cost, currency: Currency = .eur, estimated: Bool = false
    ) throws -> FigureEntry {
        FigureEntry(try Money(amount, currency: currency), on: day, as: meaning, estimated: estimated)
    }

    @Test("Each meaning keeps the sign and wording of its money form", arguments: forms)
    func timeForm(_ form: Form) throws {
        let text = try #require(renderer(locale: form.locale).text(figure(form.amount, form.meaning)))
        #expect(text.shown == form.shown)
        #expect(text.spoken == form.spoken)
    }

    @Test("A figure shows money in the money unit, with no basis, and with Hide amounts")
    func moneyCases() throws {
        let cost = try figure("-480")
        #expect(renderer(selected: false).text(cost) == nil)
        #expect(renderer(basis: false).text(cost) == nil)
        #expect(renderer(hidden: true).text(cost) == nil)
        let one = { (_: FigureBasis) in FigureBlock(entries: [cost]) }
        #expect(renderer(hidden: true).lifeBlock(one) == nil)
        #expect(renderer(selected: false).lifeBlock(one) != nil)
        #expect(renderer(selected: false).block(one) == nil)
        #expect(renderer(selected: false).modelBasis == nil)
        #expect(!renderer(selected: false).showsTime)
    }

    @Test("A goal block shows its target and savings in time, and money when one figure has no equivalent")
    func goalBlock() throws {
        let goal = try [figure("19200", .level), figure("5760", .level)]
        #expect(renderer().texts(goal)?.map(\.shown) == ["120 wd", "36 wd"])
        #expect(renderer(hidden: true).texts(goal) == nil)
        #expect(try renderer().texts(goal + [figure("100", .level, currency: .usd)]) == nil)
        #expect(try renderer().text(Money("480", currency: .eur), on: nil, as: .cost, estimated: false) == nil)
    }

    @Test("A figure with no equivalent shows money, and so does its whole block")
    func blockFallback() throws {
        let foreign = try figure("-50", currency: .usd)
        #expect(renderer().text(foreign) == nil)
        #expect(try renderer().times([figure("1200", .level), figure("-480")])?.count == 2)
        #expect(try renderer().times([figure("1200", .level), foreign, figure("-480")]) == nil)
    }

    @Test("An estimated figure keeps its mark in time, shown and spoken")
    func estimatedFigure() throws {
        let english = try #require(renderer().text(figure("60", estimated: true)))
        #expect(english.shown == "\u{2248}\u{00A0}3 h")
        #expect(english.spoken == "About 3 hours")
        let russian = try #require(renderer(locale: Fixture.russian).text(figure("60", estimated: true)))
        #expect(russian.shown == "\u{2248}\u{00A0}3 ч")
        #expect(russian.spoken == "Примерно 3\u{00A0}часа")
        #expect(try renderer().text(figure("60"))?.shown == "3 h")
        #expect(try renderer(hidden: true).text(figure("60", estimated: true)) == nil)
    }

    @Test("Inside a phrase the estimate is lowercase, an estimated income keeps its equivalent, and a zero has no mark")
    func estimateWording() throws {
        let entry = FigureEntry(try Money("60", currency: .eur), on: day, as: .cost, estimated: true, phrase: true)
        let phrase = try #require(renderer().times([entry])?.first)
        #expect(phrase.spoken == "about 3 hours")
        #expect(phrase.phrase.spoken == "about 3 hours")
        let income = try #require(renderer().text(figure("160", .income, estimated: true)))
        #expect(income.shown == "\u{2248}\u{00A0}equivalent of +8 h")
        #expect(income.spoken == "equivalent of about +8 hours")
        let zero = try #require(renderer().text(figure("0", .level, estimated: true)))
        #expect(zero.shown == "0 h")
        #expect(zero.spoken == "0 hours")
    }

    @Test("A value that shows as zero time while its money is not zero sends the block to money")
    func roundedZero() throws {
        #expect(try renderer().text(figure("0.10", .change)) == nil)
        #expect(try renderer().times([figure("60"), figure("0.10", .change)]) == nil)
        #expect(try renderer().text(figure("0", .change)) != nil)
    }

    @Test("A chart falls back to money as a whole")
    func chartAndListFallback() throws {
        #expect(try renderer().plot([figure("60"), figure("120")])?.map(\.hours) == [3, 6])
        #expect(try renderer().plot([figure("60"), figure("-50", currency: .usd)]) == nil)
        #expect(renderer().plot([])?.isEmpty == true)
        #expect(renderer(selected: false).plot([]) == nil)
    }

    @Test("Rows rank by time, and rows tied in time keep the money ranking although their money differs")
    func timeOrder() throws {
        let three = ExactRational(try ExactDecimal("3"))
        let six = ExactRational(try ExactDecimal("6"))
        let rows = [
            FigureEntry(hours: three, money: ExactRational(try ExactDecimal("90")), as: .level, estimated: false),
            FigureEntry(hours: six, money: ExactRational(try ExactDecimal("80")), as: .level, estimated: false),
            FigureEntry(hours: three, money: ExactRational(try ExactDecimal("60")), as: .level, estimated: false),
        ]
        let times = try #require(renderer().times(rows))
        #expect(try FigureRenderer.order(times) == [1, 0, 2])
        #expect(try FigureRenderer.order([times[2], times[1], times[0]]) == [1, 0, 2])
        #expect(try FigureRenderer.order([]) == [])
    }

    @Test("Of your life texts need no selected unit but stay hidden with Hide amounts")
    func lifeTexts() throws {
        let three = ExactRational(try ExactDecimal("3"))
        #expect(renderer(selected: false).life(hours: three) == "3 hours of your life")
        #expect(renderer(hidden: true).life(hours: three) == nil)
        let entry = try figure("60", .level)
        #expect(renderer(selected: false).life(entry)?.shown == "3 hours of your life")
    }
}
