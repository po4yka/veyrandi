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
        .init(amount: "-15", meaning: .cost, locale: Fixture.russian, shown: "45\u{00A0}мин", spoken: "45\u{00A0}минут"),
        .init(
            amount: "160", meaning: .income, locale: Fixture.english, shown: "equivalent of +8 h",
            spoken: "equivalent of +8 hours"),
        .init(
            amount: "160", meaning: .income, locale: Fixture.russian, shown: "эквивалент +8 ч",
            spoken: "эквивалент +8\u{00A0}часов"),
        .init(amount: "60", meaning: .cost, locale: Fixture.english, shown: "3 h", spoken: "3 hours"),
        .init(amount: "60", meaning: .cost, locale: Fixture.russian, shown: "3 ч", spoken: "3\u{00A0}часа"),
        .init(amount: "60", meaning: .change, locale: Fixture.english, shown: "+3 h", spoken: "+3 hours"),
        .init(amount: "-60", meaning: .change, locale: Fixture.russian, shown: "\u{2212}3 ч", spoken: "\u{2212}3\u{00A0}часа"),
        .init(amount: "-9600", meaning: .level, locale: Fixture.english, shown: "\u{2212}20 d", spoken: "\u{2212}20 days"),
        .init(amount: "-9600", meaning: .level, locale: Fixture.russian, shown: "\u{2212}20\u{00A0}дн.", spoken: "\u{2212}20 дней"),
        .init(amount: "0", meaning: .level, locale: Fixture.english, shown: "0 h", spoken: "0 hours"),
        .init(amount: "958", meaning: .level, locale: Fixture.english, shown: "47.9 h", spoken: "47.9 hours"),
        .init(amount: "960", meaning: .level, locale: Fixture.english, shown: "2 d", spoken: "2 days"),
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

    private func figure(_ amount: String, _ meaning: NativeFigure.Meaning = .cost, currency: Currency = .eur) throws
        -> NativeFigure
    {
        NativeFigure(.dated(try Money(amount, currency: currency), day), as: meaning)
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
        #expect(renderer(hidden: true).available == nil)
        #expect(renderer(selected: false).available != nil)
        #expect(renderer(selected: false).basis == nil)
    }

    @Test("A figure with no equivalent shows money, and so does its whole block")
    func blockFallback() throws {
        let foreign = try figure("-50", currency: .usd)
        #expect(renderer().text(foreign) == nil)
        #expect(try renderer().times([figure("1200", .level), figure("-480")])?.count == 2)
        #expect(try renderer().times([figure("1200", .level), foreign, figure("-480")]) == nil)
    }
}
