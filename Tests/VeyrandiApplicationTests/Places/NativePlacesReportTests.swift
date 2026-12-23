import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativePlacesReportTests {
    private struct Ledger {
        let fixture: NativeRecordFixture
        var events: [LedgerEvent] = []
        var places: [Place] = []
        var catalog: [Place] = []

        init() throws { fixture = try NativeRecordFixture() }

        mutating func place(_ name: String, latitude: Double? = 41.7, address: String? = nil) throws -> Place {
            let location = try latitude.map { try GeoLocation(latitude: $0, longitude: 44.8) }
            let place = try Place(metadata: fixture.metadata, name: name, location: location, address: address)
            places.append(place)
            return place
        }

        @discardableResult
        mutating func record(
            _ purpose: ComponentPurpose, _ amount: String, at place: Place?, category: VeyrandiCore.Category? = nil,
            unit: AccountUnit? = nil, excluded: Bool = false, on day: FinancialDate? = nil, imported: Bool = false
        ) throws -> LedgerEvent {
            let plain = try fixture.event(purpose, amount, unit: unit, category: category, on: day)
            if let place, !catalog.contains(where: { $0.id == place.id }) { catalog.append(place) }
            let reference = place.map { ScopedReference<Place>(spaceID: fixture.space, id: $0.id) }
            let event = try LedgerEvent(
                metadata: plain.metadata, dates: plain.dates,
                content: .init(
                    components: plain.content.components, movements: plain.content.movements,
                    classifications: plain.content.classifications,
                    annotations: .init(excludedFromReports: excluded, place: reference)),
                origin: imported ? try Self.importOrigin() : nil)
            events.append(event)
            return event
        }

        private static func importOrigin() throws -> LedgerEventOrigin {
            try LedgerEventOrigin(
                agent: "Laptop agent",
                imported: LedgerEventImport(
                    id: UUID(), sourceKind: .statement, sourceLabel: "Card 2025", quote: nil, inferred: []))
        }

        func report(
            currency: Currency = .eur, filter: NativeAnalyticsFilter = .init(), includesImported: Bool = true
        ) throws -> NativePlacesReport {
            let book = try fixture.book(events, places: catalog)
            let today = fixture.day
            return try NativePlacesProjection.calculate(
                .init(
                    read: fixture.base.read(book),
                    scope: .init(range: .month, containing: today, firstWeekday: 1), today: today,
                    reportingCurrency: currency, filter: filter, includesImported: includesImported),
                places: places)
        }
    }

    private func amount(_ text: String) throws -> ExactRational { try ExactRational(ExactDecimal(text)) }

    @Test func placesWithoutImportedHistoryEqualPlacesOfTheBookWithoutTheImport() throws {
        var ledger = try Ledger()
        let market = try ledger.place("Central Market")
        let bakery = try ledger.place("Bakery", latitude: 41.8)
        try ledger.record(.expense, "50", at: market)
        try ledger.record(.expense, "30", at: bakery)
        let base = try ledger.report()
        try ledger.record(.expense, "40", at: bakery, imported: true)
        try ledger.record(.expense, "9", at: nil, imported: true)

        let excluded = try ledger.report(includesImported: false)
        #expect(excluded == base)
        let included = try ledger.report()
        #expect(included.places.map(\.name) == ["Bakery", "Central Market"])
        #expect(included.expense?.value == (try amount("129")))
    }

    @Test func placesAndNotOnTheMapAddUpToTheExpenseOfTheScope() throws {
        var ledger = try Ledger()
        let market = try ledger.place("Central Market", latitude: 41.7, address: "Rustaveli 1")
        let bakery = try ledger.place("Bakery", latitude: 41.8)
        let typed = try ledger.place("Corner shop", latitude: nil)
        try ledger.record(.expense, "50", at: market)
        try ledger.record(.expense, "30", at: bakery)
        try ledger.record(.expense, "20", at: market)
        try ledger.record(.expense, "7", at: typed)
        try ledger.record(.expense, "3", at: nil)

        let report = try ledger.report()

        #expect(report.places.map(\.name) == ["Central Market", "Bakery"])
        let first = try #require(report.places.first)
        #expect(first.id == market.id)
        #expect(first.address == "Rustaveli 1")
        #expect(first.recordCount == 2)
        #expect(first.total?.value == (try amount("70")))
        #expect(report.total?.value == (try amount("100")))
        #expect(report.noPlace.count == 1)
        #expect(report.noPlace.total?.value == (try amount("3")))
        #expect(report.noMapPosition.count == 1)
        #expect(report.noMapPosition.total?.value == (try amount("7")))
        #expect(report.expense?.value == (try amount("110")))
    }

    @Test func placesGiveTheirNetSpendingInLifeTime() throws {
        var ledger = try Ledger()
        let market = try ledger.place("Central Market")
        try ledger.record(.expense, "50", at: market)
        try ledger.record(.refund, "10", at: market)
        try ledger.record(.expense, "6", at: nil)
        let report = try ledger.report()
        let time = try #require(
            NativeLifeTime(settings: .init(payPerHour: Money("20", currency: .eur)), jobs: [], rates: nil))
        let place = try #require(report.places.first)
        #expect(try time.expense(place.life)?.expense?.compared(to: amount("2")) == .orderedSame)
        #expect(try time.expense(report.life)?.expense?.compared(to: amount("2")) == .orderedSame)
        #expect(try time.expense(report.noPlace.life)?.expense?.compared(to: amount("0.3")) == .orderedSame)
    }

    @Test func hiddenReportNamesNoPlaceAndDoesNotRankBySpending() throws {
        var ledger = try Ledger()
        let market = try ledger.place("Central Market", latitude: 41.7, address: "Rustaveli 1")
        let bakery = try ledger.place("Bakery", latitude: 41.8)
        try ledger.record(.expense, "70", at: market)
        try ledger.record(.expense, "30", at: bakery)

        let report = try ledger.report()
        let hidden = report.hidingPlaces(named: "Place")

        #expect(report.filterAccounts.isEmpty == false)
        #expect(hidden.filterAccounts.isEmpty)
        #expect(hidden.filterCategories.isEmpty)
        #expect(hidden.places.map(\.name) == ["Place", "Place"])
        #expect(hidden.places.allSatisfy { $0.address == nil && $0.category == nil && !$0.hasOtherCategories })
        let newestFirst = [market, bakery].map(\.id.rawValue.uuidString).sorted(by: >)
        #expect(hidden.places.map(\.id.rawValue.uuidString) == newestFirst)
        #expect(Set(hidden.places.map(\.location)) == Set(report.places.map(\.location)))
    }

    @Test func aRefundLowersItsPlaceAndAnExcludedRecordCountsNowhere() throws {
        var ledger = try Ledger()
        let market = try ledger.place("Central Market")
        try ledger.record(.expense, "50", at: market)
        try ledger.record(.refund, "20", at: market)
        try ledger.record(.expense, "99", at: market, excluded: true)
        let hidden = try ledger.place("Hidden")
        try ledger.record(.expense, "99", at: hidden, excluded: true)
        try ledger.record(.expense, "99", at: nil, excluded: true)

        let report = try ledger.report()

        #expect(report.places.map(\.name) == ["Central Market"])
        let place = try #require(report.places.first)
        #expect(place.total?.value == (try amount("30")))
        #expect(place.recordCount == 2)
        #expect(place.events.count == 2)
        #expect(report.noPlace.isEmpty)
        #expect(report.total?.value == (try amount("30")))
    }

    @Test func twoPlacesWithOneNameStayApartWithTheirOwnNamesAndIdentity() throws {
        var ledger = try Ledger()
        let first = try ledger.place("Cafe", latitude: 41.7, address: "North")
        let second = try ledger.place("Cafe", latitude: 41.9, address: "South")
        try ledger.record(.expense, "10", at: first)
        try ledger.record(.expense, "20", at: second)

        let report = try ledger.report()

        #expect(report.places.map(\.id) == [second.id, first.id])
        #expect(report.places.map(\.address) == ["South", "North"])
    }

    @Test func thePlaceNamesItsLargestCategoryAndWhetherItHasOthers() throws {
        var ledger = try Ledger()
        let market = try ledger.place("Central Market")
        let shop = try ledger.place("Shop")
        try ledger.record(.expense, "10", at: market, category: ledger.fixture.food)
        try ledger.record(.expense, "40", at: market, category: ledger.fixture.home)
        try ledger.record(.expense, "40", at: shop, category: ledger.fixture.food)

        let report = try ledger.report()

        let mixed = try #require(report.places.first { $0.id == market.id })
        #expect(mixed.category?.id == ledger.fixture.home.id)
        #expect(mixed.category?.name == "Home")
        #expect(mixed.category?.identity == .of(ledger.fixture.home))
        #expect(mixed.hasOtherCategories)
        let single = try #require(report.places.first { $0.id == shop.id })
        #expect(single.category?.name == "Food")
        #expect(!single.hasOtherCategories)
    }

    @Test func thePlaceReadsItsLatestRecord() throws {
        var ledger = try Ledger()
        let market = try ledger.place("Central Market")
        let early = try ledger.fixture.day.adding(days: -2)
        try ledger.record(.expense, "10", at: market, on: early)
        try ledger.record(.expense, "10", at: market)

        let report = try ledger.report()

        #expect(report.places.first?.latestRecord == ledger.fixture.day)
    }

    @Test func filtersNarrowThePlacesAndListOnlyWhatHasExpenseInTheScope() throws {
        var ledger = try Ledger()
        let market = try ledger.place("Central Market")
        let shop = try ledger.place("Shop")
        try ledger.record(.expense, "10", at: market, category: ledger.fixture.food)
        try ledger.record(.expense, "20", at: shop, category: ledger.fixture.home)
        try ledger.record(.income, "500", at: nil, category: ledger.fixture.salary)

        var filter = NativeAnalyticsFilter()
        filter.category = ledger.fixture.food.id
        let report = try ledger.report(filter: filter)

        #expect(report.places.map(\.id) == [market.id])
        #expect(report.total?.value == (try amount("10")))
        #expect(Set(report.filterCategories.map(\.name)) == ["Food", "Home"])
        #expect(report.filterAccounts.map(\.id) == [ledger.fixture.base.source.id])
    }

    @Test func aScopeWithoutPlacesIsEmptyAndKeepsItsRecordsUnderNotOnTheMap() throws {
        var ledger = try Ledger()
        try ledger.record(.expense, "10", at: nil)
        let report = try ledger.report()
        #expect(report.places.isEmpty)
        #expect(report.total?.value == (try amount("0")))
        #expect(report.noPlace.count == 1)
    }

    @Test func aPlaceOutsideTheReportStaysUnderNoMapPosition() throws {
        var ledger = try Ledger()
        let missing = try Place(metadata: ledger.fixture.metadata, name: "Gone")
        try ledger.record(.expense, "10", at: missing)
        let report = try ledger.report()
        #expect(report.places.isEmpty)
        #expect(report.noMapPosition.count == 1)
        #expect(report.expense?.value == (try amount("10")))
    }

    @Test func aFilterWithNoExpenseInThePeriodKeepsItsName() throws {
        var ledger = try Ledger()
        let market = try ledger.place("Central Market")
        try ledger.record(.expense, "10", at: market)
        var filter = NativeAnalyticsFilter()
        filter.account = ledger.fixture.base.destination.id
        let report = try ledger.report(filter: filter)
        #expect(report.places.isEmpty)
        #expect(report.filterAccounts.contains { $0.id == filter.account })
    }

    @Test func aMissingConversionLeavesTheTotalsUnknownNotZero() throws {
        var ledger = try Ledger()
        let market = try ledger.place("Central Market")
        try ledger.record(.expense, "10", at: market)
        try ledger.record(.expense, "3", at: nil)

        let report = try ledger.report(currency: .usd)

        #expect(report.total == nil)
        #expect(report.expense == nil)
        #expect(report.noPlace.total == nil)
        #expect(report.noPlace.count == 1)
        let place = try #require(report.places.first)
        #expect(place.total == nil)
        #expect(place.recordCount == 1)
    }
}
