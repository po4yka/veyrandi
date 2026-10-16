import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeOverviewUpcomingTotalsTests {
    @Test(arguments: ["fixed", "variable", "targetOnly"])
    func subscriptionRangeQualificationSurvivesUpcomingProjection(range: String) async throws {
        let scope = NativeOverviewScope(ownerID: .init(), spaceID: .init())
        let sample = try NativeOverviewSampleDataset(scope: scope, deviceID: UUID())
        let repository = try OverviewSampleRepository(scope: scope)
        let seed = try await sample.seed(repository: repository, overviewStore: OverviewSampleStore())
        let source = seed.read.ledger
        let original = try #require(source.planning.subscriptions.first)
        let terms = try original.terms.map { term in
            try SubscriptionTerms(
                id: term.id, metadata: term.metadata, subscription: term.subscription,
                effective: term.effective, currency: .eur,
                charge: .init(
                    low: range == "targetOnly" ? nil : Money(range == "variable" ? "8" : "10", currency: .eur),
                    target: Money("10", currency: .eur),
                    high: range == "targetOnly" ? nil : Money(range == "variable" ? "12" : "10", currency: .eur)))
        }
        let plan = try SubscriptionPlan(
            subscription: original.subscription, rule: original.rule, recurrences: original.recurrences,
            terms: terms, access: original.access, reportingCurrency: .eur, horizon: original.horizon)
        let book = try LedgerBook(
            spaceID: scope.spaceID, accounts: source.accounts, units: source.units, openings: source.openings,
            events: source.events, catalog: source.catalog, planning: .init(subscriptions: [plan]))
        let read = try await OverviewSampleRepository(scope: scope, book: book).read(spaceID: scope.spaceID)
        let snapshot = try NativeOverviewProjection.calculate(
            read: read, query: overviewQuery(day: sample.referenceDate, instant: sample.referenceInstant))
        let item = try #require(snapshot.upcoming.first)
        #expect(snapshot.upcoming.count == 1)
        #expect(item.amount == (try Money("10", currency: .eur)))
        #expect(item.isEstimated == (range != "fixed"))
    }

    @Test(arguments: [false, true])
    func scheduledTotalsSeparateCurrenciesAndExcludeRecordedActuals(missingPrice: Bool) async throws {
        let scope = NativeOverviewScope(ownerID: .init(), spaceID: .init())
        let sample = try NativeOverviewSampleDataset(scope: scope, deviceID: UUID())
        let repository = try OverviewSampleRepository(scope: scope)
        let seed = try await sample.seed(repository: repository, overviewStore: OverviewSampleStore())
        let source = seed.read.ledger
        let music = try #require(source.planning.subscriptions.first)
        let original = try #require(source.planning.subscriptions.last)
        let dollarPrice = try original.terms.map { price in
            try SubscriptionTerms(
                id: price.id, metadata: price.metadata, subscription: price.subscription,
                effective: price.effective, currency: .usd,
                charge: .init(target: missingPrice ? nil : Money("23.91", currency: .usd)))
        }
        let dollarPlan = try SubscriptionPlan(
            subscription: original.subscription, rule: original.rule, recurrences: original.recurrences,
            terms: dollarPrice, access: original.access, reportingCurrency: .usd, horizon: original.horizon)
        let unit = try #require(source.units.first)
        let metadata = try RecordMetadata(spaceID: scope.spaceID, createdAt: sample.referenceInstant)
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: Money("999", currency: .eur))
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: scope.spaceID, id: component.id), unit: unit,
            amount: Money("-999", currency: .eur))
        let future = try LedgerEvent(
            metadata: metadata,
            dates: .init(financialDate: sample.referenceDate.adding(days: 1), recordedAt: sample.referenceInstant),
            content: .init(components: [component], movements: [movement]))
        let book = try LedgerBook(
            spaceID: scope.spaceID, accounts: source.accounts, units: source.units, openings: source.openings,
            events: source.events + [future], catalog: source.catalog,
            planning: .init(subscriptions: [music, dollarPlan]))
        let read = try await OverviewSampleRepository(scope: scope, book: book).read(spaceID: scope.spaceID)
        let snapshot = try NativeOverviewProjection.calculate(
            read: read,
            query: .init(
                period: .init(start: .init(year: 2026, month: 9, day: 1), end: .init(year: 2026, month: 9, day: 30)),
                today: sample.referenceDate, reportingCurrency: .eur, valuationInstant: sample.referenceInstant,
                timeZone: .gmt))
        let total = try NativeOverviewProjection.upcomingTotals(snapshot.upcoming)
        if missingPrice {
            #expect(total == nil)
        } else {
            #expect(total == [try Money("9.99", currency: .eur), try Money("23.91", currency: .usd)])
        }
        let recorded = snapshot.upcoming.filter { $0.kind == .recorded }
        #expect(recorded.map(\.eventID) == [future.id])
        #expect(try NativeOverviewProjection.upcomingTotals(recorded) == [])
    }
}
