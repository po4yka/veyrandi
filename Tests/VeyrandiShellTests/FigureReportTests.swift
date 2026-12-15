import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication
@testable import VeyrandiUI

struct FigureReportTests {
    private let day: FinancialDate
    private let time: NativeLifeTime
    private let english = Locale(identifier: "en_US")

    init() throws {
        day = try FinancialDate(year: 2026, month: 9, day: 10)
        let pay = try Money("20", currency: .eur)
        time = try #require(NativeLifeTime(settings: .init(payPerHour: pay), jobs: [], rates: nil))
    }

    private func figures(hidden: Bool = false) -> FigureRenderer {
        FigureRenderer(selected: true, lifeTime: time, hidden: hidden, locale: english)
    }

    private func exact(_ amount: String) throws -> ExactRational {
        ExactRational(try ExactDecimal(amount))
    }

    private func euros(_ amount: String) throws -> ExactQuantity {
        ExactQuantity(value: try exact(amount), unit: .money(.eur))
    }

    private func report(
        _ kind: NativeLifeTimePart.Kind, _ amount: String, complete: Bool = true
    ) throws -> NativeLifeTimeReportParts {
        let part = NativeLifeTimePart(kind: kind, amount: try exact(amount), currency: .eur, date: day)
        return NativeLifeTimeReportParts(parts: [part], incomeComplete: true, expenseComplete: complete)
    }

    @Test func aRefundReducesTheTotalAndKeepsItsOwnSignInTheRows() throws {
        let expense = try report(.expense, "80")
        let refund = try report(.refund, "10")
        let renderer = figures()
        let total = try #require(renderer.spending(expense, refund, money: euros("70"), estimated: true))
        #expect(total.shown == "≈\u{00A0}3.5 h")
        #expect(total.spoken == "About 3.5 hours")
        let rows = try #require(renderer.spending([(expense, euros("80"), false), (refund, euros("-10"), false)]))
        #expect(rows.map(\.shown) == ["4 h", "−30 min"])
        #expect(rows.map(\.spoken) == ["4 hours", "−30 minutes"])
        #expect(try renderer.spending([(expense, euros("80"), false), (refund, euros("10"), false)]) == nil)
        let incomplete = try report(.expense, "80", complete: false)
        #expect(try renderer.spending(incomplete, refund, money: euros("70"), estimated: false) == nil)
        #expect(try figures(hidden: true).spending(expense, money: euros("80"), estimated: false) == nil)
        #expect(renderer.spending([]) == nil)
    }

    @Test func timeRankingKeepsUncategorizedAndOtherSeparateAndRecomputesShares() throws {
        func row(_ amount: String, other: Bool, complete: Bool = true) throws -> NativeOverviewCategory {
            NativeOverviewCategory(
                categoryID: nil, isOther: other, name: other ? "Other" : nil, amount: try euros(amount),
                share: nil, percent: nil, compactPercent: nil, eventIDs: [], complete: complete, isEstimated: other)
        }
        let rows = try [row("60", other: true), row("20", other: false)]
        let amounts = try [Money("60", currency: .eur), Money("20", currency: .eur)]
        let ranked = try #require(
            figures().ranked(rows) { basis in amounts.map { basis.hours($0, on: day) } })
        #expect(ranked.map(\.category.isOther) == [false, true])
        #expect(ranked.map(\.time.shown) == ["1 h", "≈\u{00A0}3 h"])
        #expect(ranked.map(\.time.spoken) == ["1 hour", "About 3 hours"])
        #expect(try ranked.map(\.category.compactPercent) == [ExactDecimal("25"), ExactDecimal("75")])
        #expect(figures().ranked(rows, hours: [.one]) == nil)
        #expect(figures().ranked(rows, hours: [.one, nil]) == nil)
        #expect(try figures().ranked([row("20", other: false, complete: false)], hours: [.one]) == nil)
        #expect(figures().ranked([], hours: [])?.isEmpty == true)
        #expect(figures().inMoney.ranked(rows, hours: [.one, .one]) == nil)
    }

    @Test func theSelectedUnitAndPrivacyApplyToTheEntireComparison() throws {
        let amount = try Money("30", currency: .eur)
        let amountOnDay = FigureEntry(amount, on: day, as: .change, estimated: false)
        let report = try report(.expense, "30")
        let visible = figures()
        let money = visible.inMoney
        let hidden = figures(hidden: true)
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
        let entries = try ["20", "-60", "60", "-40"].map {
            FigureEntry(try Money($0, currency: .eur), on: day, as: .change, estimated: false)
        }
        let times = try #require(figures().times(entries))
        #expect(try FigureRenderer.order(times) == [2, 0, 3, 1])
        let magnitudes = try FigureRenderer.order(times, magnitude: true)
        #expect(magnitudes == [1, 2, 3, 0])
        #expect(magnitudes.map { times[$0].spoken } == ["−3 hours", "+3 hours", "−2 hours", "+1 hour"])
    }
}
