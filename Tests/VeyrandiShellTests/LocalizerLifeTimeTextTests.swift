import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication
@testable import VeyrandiUI

struct LocalizerLifeTimeTextTests {
    private let english = Locale(identifier: "en_US")
    private let russian = Locale(identifier: "ru_RU")

    private func time(
        _ hours: String, _ meaning: NativeFigure.Meaning = .level, estimated: Bool = false, in locale: Locale? = nil
    ) throws -> FigureTime {
        let value = try ExactRational(ExactDecimal(hours))
        let entry = FigureEntry(hours: value, money: value, as: meaning, estimated: estimated)
        return try #require(renderer(locale ?? english).times([entry])?.first)
    }

    private func renderer(_ locale: Locale, hidden: Bool = false) throws -> FigureRenderer {
        let pay = try Money("20", currency: .eur)
        let basis = try #require(NativeLifeTime(settings: .init(payPerHour: pay), jobs: [], rates: nil))
        return FigureRenderer(selected: true, lifeTime: basis, hidden: hidden, locale: locale)
    }

    @Test(
        "The short English time names minutes, hours and days, keeps a minus and signs a gain only when asked",
        arguments: [
            ("0.75", false, "45 min"), ("-0.5", false, "\u{2212}30 min"), ("1.5", false, "1.5 h"),
            ("5", false, "5 h"), ("72", false, "9 wd"), ("60", true, "+7.5 wd"), ("-1.5", true, "\u{2212}1.5 h"),
            ("0", true, "0 h"), ("0.75", true, "+45 min"),
        ])
    func shortEnglish(hours: String, signed: Bool, expected: String) throws {
        #expect(try time(hours, signed ? .change : .level).shown == expected)
    }

    @Test(
        "The short Russian time joins the unit with the abbreviations of the catalog and a decimal comma",
        arguments: [
            ("0.75", false, "45\u{00A0}мин"), ("-0.5", false, "\u{2212}30\u{00A0}мин"), ("1.5", false, "1,5 ч"),
            ("72", false, "9\u{00A0}раб.\u{00A0}дн."), ("60", true, "+7,5\u{00A0}раб.\u{00A0}дн."), ("0", true, "0 ч"),
        ])
    func shortRussian(hours: String, signed: Bool, expected: String) throws {
        #expect(try time(hours, signed ? .change : .level, in: russian).shown == expected)
    }

    @Test(
        "The long English time uses the plural of a whole count and the fraction form of a fraction",
        arguments: [
            ("0.0167", false, "1 minute"), ("0.75", false, "45 minutes"), ("1", false, "1 hour"),
            ("5", false, "5 hours"), ("48", false, "6 work days"), ("72", false, "9 work days"),
            ("1.5", false, "1.5 hours"),
            ("60", false, "7.5 work days"), ("-60", false, "\u{2212}7.5 work days"), ("60", true, "+7.5 work days"),
            ("-0.5", true, "\u{2212}30 minutes"), ("0", true, "0 hours"), ("-1.5", false, "\u{2212}1.5 hours"),
            ("5", true, "+5 hours"),
        ])
    func longEnglish(hours: String, signed: Bool, expected: String) throws {
        let value = try time(hours, signed ? .change : .level)
        #expect((signed ? value.spoken : value.long) == expected)
    }

    @Test(
        "The long Russian time declines the unit by the count and keeps a decimal comma",
        arguments: [
            ("0.0167", false, "1\u{00A0}минута"), ("0.0334", false, "2\u{00A0}минуты"),
            ("0.75", false, "45\u{00A0}минут"), ("1", false, "1\u{00A0}час"), ("3", false, "3\u{00A0}часа"),
            ("5", false, "5\u{00A0}часов"), ("176", false, "22\u{00A0}рабочих дня"),
            ("120", false, "15\u{00A0}рабочих дней"),
            ("1.5", false, "1,5\u{00A0}часа"), ("60", false, "7,5\u{00A0}рабочего дня"),
            ("-60", true, "\u{2212}7,5\u{00A0}рабочего дня"), ("60", true, "+7,5\u{00A0}рабочего дня"),
        ])
    func longRussian(hours: String, signed: Bool, expected: String) throws {
        let value = try time(hours, signed ? .change : .level, in: russian)
        #expect((signed ? value.spoken : value.long) == expected)
    }

    @Test(
        "The English limit is a whole phrase for a count of minutes, hours or days, whole or fractional",
        arguments: [
            ("0.5", "30\u{2011}minute"), ("20", "20\u{2011}hour"), ("1.5", "1.5\u{2011}hour"),
            ("72", "9\u{2011}work\u{2011}day"),
            ("60", "7.5\u{2011}work\u{2011}day"), ("-20", "\u{2212}20\u{2011}hour"),
            ("-60", "\u{2212}7.5\u{2011}work\u{2011}day"),
            ("-0.5", "\u{2212}30\u{2011}minute"),
        ])
    func limitEnglish(hours: String, expected: String) throws {
        #expect(try time(hours).limit.shown == expected)
    }

    @Test(
        "The Russian limit declines the unit by the count",
        arguments: [
            ("0.0167", "1 минута"), ("0.5", "30 минут"), ("1", "1 час"), ("20", "20 часов"), ("1.5", "1,5 часа"),
            ("176", "22 рабочих дня"), ("120", "15 рабочих дней"), ("60", "7,5 рабочего дня"),
            ("-20", "\u{2212}20 часов"),
        ])
    func limitRussian(hours: String, expected: String) throws {
        #expect(try time(hours, in: russian).limit.shown == expected)
    }

    @Test(
        "An English figure shows the sign and the wording that its meaning needs, on screen and in VoiceOver",
        arguments: [
            ("0.75", NativeFigure.Meaning.income, "equivalent of +45 min", "equivalent of +45 minutes"),
            ("0.75", NativeFigure.Meaning.cost, "45 min", "45 minutes"),
            ("-30.5", NativeFigure.Meaning.cost, "30.5 h", "30.5 hours"),
            ("60", NativeFigure.Meaning.change, "+7.5 wd", "+7.5 work days"),
            ("-60", NativeFigure.Meaning.change, "\u{2212}7.5 wd", "\u{2212}7.5 work days"),
            ("0.75", NativeFigure.Meaning.level, "45 min", "45 minutes"),
            ("-1.5", NativeFigure.Meaning.level, "\u{2212}1.5 h", "\u{2212}1.5 hours"),
        ])
    func figureEnglish(hours: String, meaning: NativeFigure.Meaning, shown: String, spoken: String) throws {
        let figure = try time(hours, meaning)
        #expect(figure.shown == shown)
        #expect(figure.spoken == spoken)
    }

    @Test(
        "A Russian figure shows the sign and the wording that its meaning needs, on screen and in VoiceOver",
        arguments: [
            ("0.75", NativeFigure.Meaning.income, "эквивалент +45\u{00A0}мин", "эквивалент +45\u{00A0}минут"),
            ("-30.5", NativeFigure.Meaning.cost, "30,5 ч", "30,5\u{00A0}часа"),
            (
                "-60", NativeFigure.Meaning.change, "\u{2212}7,5\u{00A0}раб.\u{00A0}дн.",
                "\u{2212}7,5\u{00A0}рабочего дня"
            ),
            ("72", NativeFigure.Meaning.level, "9\u{00A0}раб.\u{00A0}дн.", "9\u{00A0}рабочих дней"),
        ])
    func figureRussian(hours: String, meaning: NativeFigure.Meaning, shown: String, spoken: String) throws {
        let figure = try time(hours, meaning, in: russian)
        #expect(figure.shown == shown)
        #expect(figure.spoken == spoken)
    }

    @Test("An estimated English time gets an approximate mark on screen and the word About for VoiceOver")
    func estimatedEnglish() throws {
        let estimated = try time("5", estimated: true)
        #expect(estimated.shown == "\u{2248}\u{00A0}5 h")
        #expect(estimated.spoken == "About 5 hours")
    }

    @Test("An estimated Russian time gets an approximate mark on screen and the word for VoiceOver")
    func estimatedRussian() throws {
        let estimated = try time("5", estimated: true, in: russian)
        #expect(estimated.shown == "\u{2248}\u{00A0}5 ч")
        #expect(estimated.spoken == "Примерно 5\u{00A0}часов")
    }

    @Test("An exact time has no approximate mark")
    func exactTime() throws {
        let exact = try time("5")
        #expect(exact.shown == "5 h")
        #expect(exact.spoken == "5 hours")
    }

    @Test(
        "The English cost detail names minutes, hours and days of life with their plural and sign",
        arguments: [
            ("0.0167", "1 minute of your life"), ("0.75", "45 minutes of your life"),
            ("1", "1 hour of your life"), ("5", "5 hours of your life"), ("1.5", "1.5 hours of your life"),
            ("72", "9 work days of your life"), ("60", "7.5 work days of your life"),
            ("-60", "\u{2212}7.5 work days of your life"), ("-1", "\u{2212}1 hour of your life"),
        ])
    func lifeOfYoursEnglish(hours: String, expected: String) throws {
        #expect(try renderer(english).life(hours: ExactRational(ExactDecimal(hours))) == expected)
    }

    @Test(
        "The Russian cost detail declines whole counts of minutes, hours and days",
        arguments: [
            ("0.0167", "1\u{00A0}минута вашей жизни"), ("0.75", "45\u{00A0}минут вашей жизни"),
            ("5", "5\u{00A0}часов вашей жизни"), ("176", "22\u{00A0}рабочих дня вашей жизни"),
            ("120", "15\u{00A0}рабочих дней вашей жизни"), ("1.5", "1,5\u{00A0}часа вашей жизни"),
            ("-60", "\u{2212}7,5\u{00A0}рабочего дня вашей жизни"),
        ])
    func lifeOfYoursRussian(hours: String, expected: String) throws {
        #expect(try renderer(russian).life(hours: ExactRational(ExactDecimal(hours))) == expected)
    }

    private func reportDay() throws -> FinancialDate { try FinancialDate(year: 2026, month: 9, day: 10) }

    private func exact(_ amount: String) throws -> ExactRational {
        ExactRational(try ExactDecimal(amount))
    }

    private func euros(_ amount: String) throws -> ExactQuantity {
        ExactQuantity(value: try exact(amount), unit: .money(.eur))
    }

    private func report(
        _ kind: NativeLifeTimePart.Kind, _ amount: String, complete: Bool = true
    ) throws -> NativeLifeTimeReportParts {
        let part = NativeLifeTimePart(kind: kind, amount: try exact(amount), currency: .eur, date: try reportDay())
        return NativeLifeTimeReportParts(parts: [part], incomeComplete: true, expenseComplete: complete)
    }

    @Test func aRefundReducesTheTotalAndKeepsItsOwnSignInTheRows() throws {
        let expense = try report(.expense, "80")
        let refund = try report(.refund, "10")
        let visible = try renderer(english)
        let total = try #require(visible.spending(expense, refund, money: euros("70"), estimated: true))
        #expect(total.shown == "≈\u{00A0}3.5 h")
        #expect(total.spoken == "About 3.5 hours")
        let rows = try #require(visible.spending([(expense, euros("80"), false), (refund, euros("-10"), false)]))
        #expect(rows.map(\.shown) == ["4 h", "−30 min"])
        #expect(rows.map(\.spoken) == ["4 hours", "−30 minutes"])
        #expect(try visible.spending([(expense, euros("80"), false), (refund, euros("10"), false)]) == nil)
        let incomplete = try report(.expense, "80", complete: false)
        #expect(try visible.spending(incomplete, refund, money: euros("70"), estimated: false) == nil)
        #expect(try renderer(english, hidden: true).spending(expense, money: euros("80"), estimated: false) == nil)
        #expect(visible.spending([]) == nil)
    }

    @Test func timeRankingKeepsUncategorizedAndOtherSeparateAndRecomputesShares() throws {
        func row(_ amount: String, other: Bool, complete: Bool = true) throws -> NativeOverviewCategory {
            NativeOverviewCategory(
                categoryID: nil, isOther: other, name: other ? "Other" : nil, amount: try euros(amount),
                share: nil, percent: nil, compactPercent: nil, eventIDs: [], complete: complete, isEstimated: other)
        }
        let visible = try renderer(english)
        let rows = try [row("60", other: true), row("20", other: false)]
        let day = try reportDay()
        let amounts = try [Money("60", currency: .eur), Money("20", currency: .eur)]
        let ranked = try #require(
            visible.ranked(rows) { basis in amounts.map { basis.hours($0, on: day) } })
        #expect(ranked.map(\.category.isOther) == [false, true])
        #expect(ranked.map(\.time.shown) == ["1 h", "≈\u{00A0}3 h"])
        #expect(ranked.map(\.time.spoken) == ["1 hour", "About 3 hours"])
        #expect(try ranked.map(\.category.compactPercent) == [ExactDecimal("25"), ExactDecimal("75")])
        #expect(visible.ranked(rows, hours: [.one]) == nil)
        #expect(visible.ranked(rows, hours: [.one, nil]) == nil)
        #expect(try visible.ranked([row("20", other: false, complete: false)], hours: [.one]) == nil)
        #expect(visible.ranked([], hours: [])?.isEmpty == true)
        #expect(visible.inMoney.ranked(rows, hours: [.one, .one]) == nil)
    }

    @Test func theSelectedUnitAndPrivacyApplyToTheEntireComparison() throws {
        let amount = try Money("30", currency: .eur)
        let day = try reportDay()
        let amountOnDay = FigureEntry(amount, on: day, as: .change, estimated: false)
        let report = try report(.expense, "30")
        let visible = try renderer(english)
        let money = visible.inMoney
        let hidden = try renderer(english, hidden: true)
        #expect(visible.hasBasis)
        #expect(try visible.measure { $0.expense(report) }?.expense == exact("1.5"))
        #expect(money.measure { $0.expense(report) } == nil)
        #expect(try money.measureLife { $0.expense(report) }?.expense == exact("1.5"))
        #expect(hidden.measureLife { $0.expense(report) } == nil)
        let block = { (_: FigureBasis) in FigureBlock(entries: [amountOnDay]) }
        #expect(visible.block(block)?.map(\.shown) == ["+1.5 h"])
        #expect(money.block(block) == nil)
        #expect(money.lifeBlock(block)?.map(\.spoken) == ["+1.5 hours"])
        #expect(hidden.lifeBlock(block) == nil)
        let mismatch = FigureState(time: .zero, money: .one)
        #expect(visible.block { _ in FigureBlock(entries: [amountOnDay], states: [mismatch]) } == nil)
        let rate = try MoneyTimeRate(perHour: exact("20"), currency: .eur)
        #expect(money.life(amount, at: rate) == "1.5 hours of your life")
        #expect(hidden.life(amount, at: rate) == nil)
        #expect(visible.text(amount, on: day, as: .change, estimated: false)?.spoken == "+1.5 hours")
    }

    @Test func signedChangesRankBySizeWithoutChangingTheirLabels() throws {
        let day = try reportDay()
        let entries = try ["20", "-60", "60", "-40"].map {
            FigureEntry(try Money($0, currency: .eur), on: day, as: .change, estimated: false)
        }
        let times = try #require(renderer(english).times(entries))
        #expect(try FigureRenderer.order(times) == [2, 0, 3, 1])
        let magnitudes = try FigureRenderer.order(times, magnitude: true)
        #expect(magnitudes == [1, 2, 3, 0])
        #expect(magnitudes.map { times[$0].spoken } == ["−3 hours", "+3 hours", "−2 hours", "+1 hour"])
    }
}
