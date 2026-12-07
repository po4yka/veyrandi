import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativeOverviewTimeSharesTests {
    private typealias CategoryID = EntityID<VeyrandiCore.Category>

    private func hours(_ value: String) throws -> ExactRational { ExactRational(try ExactDecimal(value)) }
    private func september(_ day: Int) throws -> FinancialDate { try FinancialDate(year: 2026, month: 9, day: day) }

    private func raised() throws -> NativeLifeTime {
        let low = try PayDefinition(basis: .hourly(Money("10", currency: .eur)), adjustments: PayAdjustments())
        let high = try PayDefinition(basis: .hourly(Money("20", currency: .eur)), adjustments: PayAdjustments())
        let job = NativeJob(
            name: "Cafe", currency: .eur,
            terms: [
                NativeJobTerms(starts: try FinancialDate(year: 2026, month: 1, day: 1), definition: low),
                NativeJobTerms(starts: try september(10), definition: high),
            ], createdAt: Date(timeIntervalSince1970: 1_790_208_000))
        return try #require(NativeLifeTime(settings: .init(payJob: job.id), jobs: [job], rates: nil))
    }

    private func record(
        _ kind: NativeLifeTimePart.Kind, _ amount: String, _ day: Int, _ id: CategoryID
    ) throws -> NativeLifeTimePart {
        NativeLifeTimePart(
            kind: kind, amount: try hours(amount), currency: .eur, date: try september(day), category: id)
    }

    private func category(
        _ id: CategoryID?, _ amount: String, percent: String, other: Bool = false
    ) throws -> NativeOverviewCategory {
        NativeOverviewCategory(
            categoryID: id, isOther: other, name: "Category",
            amount: ExactQuantity(value: try hours(amount), unit: .money(.eur)), share: nil, percent: nil,
            compactPercent: try ExactDecimal(percent), eventIDs: [], complete: true, isEstimated: false)
    }

    @Test("Category shares next to time come from time values")
    func categoryTimeShares() throws {
        let time = try raised()
        let housing = CategoryID()
        let food = CategoryID()
        let parts = [try record(.expense, "520", 2, housing), try record(.expense, "480", 20, food)]
        let categories = [try category(housing, "520", percent: "52"), try category(food, "480", percent: "48")]
        let flow = time.flow(parts).categories
        let ranked = NativeOverviewCategory.inTime(categories, hours: categories.compactMap { flow[$0.categoryID] })
        let shares = ranked.map(\.category)
        #expect(shares.map(\.categoryID) == [housing, food])
        #expect(shares.map(\.compactPercent) == [try ExactDecimal("68"), try ExactDecimal("32")])
        #expect(shares.map(\.percent) == [try ExactDecimal("68.42"), try ExactDecimal("31.58")])
        let total = try hours("76")
        #expect(shares.map(\.share) == [try hours("52").divided(by: total), try hours("24").divided(by: total)])
        #expect(shares.map(\.amount) == categories.map(\.amount))
    }

    @Test("Rank after a pay change follows time, not money")
    func rankAfterPayChange() throws {
        let time = try raised()
        let housing = CategoryID()
        let food = CategoryID()
        let parts = [try record(.expense, "480", 2, food), try record(.expense, "520", 20, housing)]
        let categories = [try category(housing, "520", percent: "52"), try category(food, "480", percent: "48")]
        let flow = time.flow(parts).categories
        let ranked = NativeOverviewCategory.inTime(categories, hours: categories.compactMap { flow[$0.categoryID] })
        #expect(ranked.map(\.category.categoryID) == [food, housing])
        #expect(ranked.map(\.hours) == [try hours("48"), try hours("26")])
    }

    @Test("Share boundaries: a zero total, a refund-only category, a tie, and the Other group")
    func shareBoundaries() throws {
        let first = CategoryID()
        let second = CategoryID()
        let pair = [try category(first, "0", percent: "0"), try category(second, "0", percent: "0")]
        let zero = NativeOverviewCategory.inTime(pair, hours: [.zero, .zero])
        #expect(zero.allSatisfy { $0.category.percent == nil && $0.category.share == nil })
        let refund = NativeOverviewCategory.inTime(pair, hours: [try hours("10"), try hours("-2")])
        #expect(refund.allSatisfy { $0.category.compactPercent == nil })
        let tie = NativeOverviewCategory.inTime(pair, hours: [try hours("5"), try hours("5")])
        #expect(tie.map(\.category.categoryID) == [first, second])
        #expect(tie.map(\.category.compactPercent) == [try ExactDecimal("50"), try ExactDecimal("50")])
        let other = try category(nil, "900", percent: "90", other: true)
        let grouped = NativeOverviewCategory.inTime(
            [other, try category(first, "100", percent: "10")], hours: [try hours("90"), try hours("10")])
        #expect(grouped.map(\.category.isOther) == [false, true])
        #expect(grouped.map(\.category.compactPercent) == [try ExactDecimal("10"), try ExactDecimal("90")])
    }

    @Test("A tie in time ranks by money, then by input order, whatever the input order")
    func reversedTie() throws {
        let small = CategoryID()
        let large = CategoryID()
        let pair = [try category(small, "100", percent: "40"), try category(large, "150", percent: "60")]
        let five = [try hours("5"), try hours("5")]
        #expect(NativeOverviewCategory.inTime(pair, hours: five).map(\.category.categoryID) == [large, small])
        #expect(
            NativeOverviewCategory.inTime(pair.reversed(), hours: five).map(\.category.categoryID) == [large, small])
        let even = [try category(small, "100", percent: "50"), try category(large, "100", percent: "50")]
        #expect(NativeOverviewCategory.inTime(even, hours: five).map(\.category.categoryID) == [small, large])
        #expect(
            NativeOverviewCategory.inTime(even.reversed(), hours: five).map(\.category.categoryID) == [large, small])
    }
}
