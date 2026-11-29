import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native subscription type cost companions")
struct NativeSubscriptionTypeCostCompanionTests {
    let engine: SubscriptionReviewEngineTests
    var fixture: NativeSubscriptionPlanFixture { engine.fixture }

    init() throws { engine = try SubscriptionReviewEngineTests() }

    func owners() throws -> [SubscriptionPlan] {
        [
            try engine.with(
                try engine.monthly("Video", "10.00", day: 5), profile: SubscriptionProfile(kind: .video)),
            try engine.with(
                try engine.monthly("Music", "5.00", day: 5), profile: SubscriptionProfile(kind: .music)),
        ]
    }

    func overflowing(_ plan: NativeSubscriptionPlan) throws -> NativeSubscriptionPlan {
        let big = try fixture.money("99999999999999999999999999999999999999")
        let row = try #require(plan.rows.first)
        let bigRow = NativeSubscriptionPlanRow(
            subscriptionID: row.subscriptionID, name: row.name, total: big, chargeCount: row.chargeCount,
            firstCharge: row.firstCharge, lastCharge: row.lastCharge, share: row.share, percent: row.percent,
            charges: row.charges, priceChanges: row.priceChanges, endsOn: row.endsOn, hasGap: row.hasGap)
        let month = try #require(plan.months.first)
        let charge = NativeSubscriptionCharge(
            subscriptionID: row.subscriptionID, name: row.name, date: month.start, amount: big)
        let bigMonth = NativeSubscriptionPlanMonth(
            start: month.start, end: month.end, total: month.total, charges: [charge, charge], hasGap: false)
        return NativeSubscriptionPlan(
            window: plan.window, currency: plan.currency, months: [bigMonth], rows: [bigRow, bigRow],
            otherCurrency: plan.otherCurrency, gaps: plan.gaps, endsOn: plan.endsOn, total: plan.total,
            chargeCount: plan.chargeCount, averageMonth: plan.averageMonth, peak: plan.peak, radial: plan.radial)
    }

    @Test("Costs group by type; sums that cannot be held give nothing")
    func types() throws {
        let plans = try owners()
        let projection = try fixture.project(plans)
        let rows = try #require(NativeSubscriptionTypeCosts.typesIfAvailable(plan: projection, owners: plans))
        let expected = try NativeSubscriptionTypeCosts.make(plan: projection, owners: plans)
        #expect(rows.map(\.kind) == expected.map(\.kind))
        #expect(rows.map(\.total) == expected.map(\.total))
        #expect(!rows.isEmpty)
        let broken = try overflowing(projection)
        #expect(throws: (any Error).self) { try NativeSubscriptionTypeCosts.make(plan: broken, owners: plans) }
        #expect(NativeSubscriptionTypeCosts.typesIfAvailable(plan: broken, owners: plans) == nil)
    }

    @Test("Monthly costs group by type; sums that cannot be held give nothing")
    func monthly() throws {
        let plans = try owners()
        let projection = try fixture.project(plans)
        let parts = try #require(NativeSubscriptionTypeCosts.monthlyIfAvailable(plan: projection, owners: plans))
        let expected = try NativeSubscriptionTypeCosts.monthly(plan: projection, owners: plans)
        #expect(parts.map(\.kind) == expected.map(\.kind))
        #expect(parts.map(\.total) == expected.map(\.total))
        #expect(!parts.isEmpty)
        let broken = try overflowing(projection)
        #expect(throws: (any Error).self) { try NativeSubscriptionTypeCosts.monthly(plan: broken, owners: plans) }
        #expect(NativeSubscriptionTypeCosts.monthlyIfAvailable(plan: broken, owners: plans) == nil)
    }

    @Test("The year comparison and the running lines need a past year that exists")
    func comparisonAndCumulative() throws {
        let plans = try owners()
        let projection = try fixture.project(plans)
        let book = try engine.expenses([("Video", "10.00", fixture.day(2026, 8, 5))])
        let comparison = try #require(
            NativeSubscriptionTypeCosts.comparisonIfAvailable(
                plan: projection, owners: plans, ledger: book, today: fixture.today))
        let expectedComparison = try NativeSubscriptionTypeCosts.comparison(
            plan: projection, owners: plans, ledger: book, today: fixture.today)
        #expect(comparison.next == expectedComparison?.next)
        let lines = try #require(
            NativeSubscriptionTypeCosts.cumulativeIfAvailable(
                plan: projection, owners: plans, ledger: book, today: fixture.today))
        let expectedLines = try NativeSubscriptionTypeCosts.cumulative(
            plan: projection, owners: plans, ledger: book, today: fixture.today)
        #expect(lines.next == expectedLines?.next)
        let early = try fixture.day(1, 1, 15)
        #expect(throws: (any Error).self) {
            try NativeSubscriptionTypeCosts.comparison(plan: projection, owners: plans, ledger: book, today: early)
        }
        #expect(
            NativeSubscriptionTypeCosts.comparisonIfAvailable(
                plan: projection, owners: plans, ledger: book, today: early) == nil)
        #expect(throws: (any Error).self) {
            try NativeSubscriptionTypeCosts.cumulative(plan: projection, owners: plans, ledger: book, today: early)
        }
        #expect(
            NativeSubscriptionTypeCosts.cumulativeIfAvailable(
                plan: projection, owners: plans, ledger: book, today: early) == nil)
    }
}
