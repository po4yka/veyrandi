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

    private func category(_ id: CategoryID, _ amount: String, percent: String) throws -> NativeOverviewCategory {
        NativeOverviewCategory(
            categoryID: id, isOther: false, name: "Category",
            amount: ExactQuantity(value: try hours(amount), unit: .money(.eur)), share: nil, percent: nil,
            compactPercent: try ExactDecimal(percent), eventIDs: [], complete: true, isEstimated: false)
    }

    @Test("Category shares next to time come from time values, and a sign that differs removes them")
    func categoryTimeShares() throws {
        let time = try raised()
        let housing = CategoryID()
        let food = CategoryID()
        let travel = CategoryID()
        let parts = [try record(.expense, "520", 2, housing), try record(.expense, "480", 20, food)]
        let categories = [try category(housing, "520", percent: "52"), try category(food, "480", percent: "48")]
        let flow = time.flow(parts).categories
        let shares = NativeOverviewCategory.inTime(categories, hours: categories.map { flow[$0.categoryID] })
        #expect(shares.map(\.compactPercent) == [try ExactDecimal("68"), try ExactDecimal("32")])
        #expect(shares.map(\.percent) == [try ExactDecimal("68.42"), try ExactDecimal("31.58")])
        let total = try hours("76")
        #expect(shares.map(\.share) == [try hours("52").divided(by: total), try hours("24").divided(by: total)])
        #expect(shares.map(\.amount) == categories.map(\.amount))
        let flipped = parts + [try record(.expense, "100", 20, travel), try record(.refund, "90", 2, travel)]
        let net = categories + [try category(travel, "10", percent: "1")]
        let hours = time.flow(flipped).categories
        #expect(hours[travel] == (try self.hours("-4")))
        let none = NativeOverviewCategory.inTime(net, hours: net.map { hours[$0.categoryID] })
        #expect(none.allSatisfy { $0.compactPercent == nil && $0.percent == nil && $0.share == nil })
    }
}
