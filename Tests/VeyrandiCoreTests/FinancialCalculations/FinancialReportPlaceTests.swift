import Foundation
import Testing
import VeyrandiCore

/// Spending by place: a report grouped by place gives one group for each referenced place and one for rows
/// without a place. Refunds lower the net spending of their place, and excluded events add nothing.
@Suite struct FinancialReportPlaceTests {
    private struct Setup {
        let base: FinancialEngineFixture

        init() throws { base = try FinancialEngineFixture() }

        func place(_ name: String, id: UUID = UUID()) throws -> ScopedReference<Place> {
            let place = try Place(id: .init(id), metadata: base.metadata, name: name)
            return .init(spaceID: base.metadata.spaceID, id: place.id)
        }

        func event(
            _ purpose: ComponentPurpose, _ amount: String, at place: ScopedReference<Place>?, excluded: Bool = false
        ) throws -> LedgerEvent {
            let money = try Money(amount, currency: .usd)
            let component = try EventComponent(metadata: base.metadata, purpose: purpose, amount: money)
            let movement = try AccountMovement(
                metadata: base.metadata, component: .init(spaceID: base.metadata.spaceID, id: component.id),
                unit: base.unit, amount: purpose == .refund ? money : money.negated())
            return try LedgerEvent(
                metadata: base.metadata, dates: .init(financialDate: base.day),
                content: .init(
                    components: [component], movements: [movement],
                    annotations: .init(excludedFromReports: excluded, place: place)))
        }

        func report(_ events: [LedgerEvent]) throws -> FinancialReport {
            let referenced = Set(events.compactMap(\.content.annotations.place))
            let places = try referenced.map { try Place(id: $0.id, metadata: base.metadata, name: "Place") }
            let ledger = try LedgerBook(
                spaceID: base.metadata.spaceID, accounts: [base.account], units: [base.unit],
                openings: [base.opening], events: events, catalog: .init(places: places))
            let context = try FinancialCalculationContext(
                basis: base.basis, cutoff: base.day.adding(days: 9), reportingCurrency: .usd)
            return try #require(
                try FinancialReportEngine.calculate(
                    .init(
                        source: .init(context: context, ledger: ledger),
                        query: .init(period: .init(start: base.day, end: base.day.adding(days: 9)))),
                    currentReadBasis: base.basis
                ).value)
        }
    }

    private func decimal(_ text: String) throws -> ExactRational { try ExactRational(ExactDecimal(text)) }

    @Test func aRefundAtAPlaceLowersItsNetSpending() throws {
        let setup = try Setup()
        let market = try setup.place("Central Market")
        let report = try setup.report([
            setup.event(.expense, "30", at: market), setup.event(.refund, "10", at: market),
            setup.event(.expense, "20", at: nil),
        ])
        let groups = try Dictionary(uniqueKeysWithValues: report.grouped(by: .place).map { ($0.key, $0) })
        let atMarket = try #require(groups[.place(market)])
        #expect(atMarket.expenses.value == (try decimal("30")))
        #expect(atMarket.refunds.value == (try decimal("10")))
        #expect(atMarket.netSpending.value == (try decimal("20")))
        #expect(groups[.place(nil)]?.netSpending.value == (try decimal("20")))
        let sum = try groups.values.reduce(ExactRational.zero) { try $0.adding($1.netSpending.value) }
        #expect(sum == report.totals.netSpending.value)
        #expect(sum == (try decimal("40")))
    }

    @Test func anExcludedEventAddsNoRowToItsPlace() throws {
        let setup = try Setup()
        let market = try setup.place("Central Market")
        let report = try setup.report([
            setup.event(.expense, "15", at: market, excluded: true), setup.event(.expense, "25", at: market),
        ])
        let group = try #require(try report.grouped(by: .place).first { $0.key == .place(market) })
        #expect(report.rows.count == 1)
        #expect(group.rows.count == 1)
        #expect(group.expenses.value == (try decimal("25")))
    }

    /// Groups use the place reference only; the shared name shows that no name matching joins them.
    @Test func twoPlacesWithOneNameStaySeparate() throws {
        let setup = try Setup()
        let first = try setup.place("Corner Supermarket")
        let second = try setup.place("Corner Supermarket")
        let report = try setup.report([setup.event(.expense, "10", at: first), setup.event(.expense, "10", at: second)])
        let groups = try report.grouped(by: .place)
        #expect(Set(groups.map(\.key)) == [.place(first), .place(second)])
        #expect(try groups.allSatisfy { $0.expenses.value == (try decimal("10")) })
    }

    @Test func placeGroupsFollowTheirIdsWithTheAbsentKeyFirst() throws {
        let setup = try Setup()
        let low = try setup.place("Low", id: try #require(UUID(uuidString: "00000001-0000-0000-0000-000000000000")))
        let high = try setup.place("High", id: try #require(UUID(uuidString: "ffffffff-0000-0000-0000-000000000000")))
        let report = try setup.report([
            setup.event(.expense, "10", at: high), setup.event(.expense, "10", at: nil),
            setup.event(.expense, "10", at: low),
        ])
        #expect(try report.grouped(by: .place).map(\.key) == [.place(nil), .place(low), .place(high)])
    }

    @Test func aReportRowCarriesThePlaceOfItsEvent() throws {
        let setup = try Setup()
        let market = try setup.place("Central Market")
        let report = try setup.report([setup.event(.expense, "10", at: market), setup.event(.expense, "5", at: nil)])
        #expect(Set(report.rows.map(\.place)) == [market, nil])
    }
}
