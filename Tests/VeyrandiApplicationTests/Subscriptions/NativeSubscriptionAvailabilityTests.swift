import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native subscription companions")
struct NativeSubscriptionAvailabilityTests {
    let engine: SubscriptionReviewEngineTests
    var fixture: NativeSubscriptionPlanFixture { engine.fixture }
    var instant: Date { fixture.metadata.createdAt }

    init() throws { engine = try SubscriptionReviewEngineTests() }

    func foreignPlan() throws -> SubscriptionPlan {
        try SubscriptionReviewEngineTests().monthly("Music", "9.99")
    }

    @Test("A review in the book space prepares; a review of another space gives nothing")
    func prepare() throws {
        let read = try fixture.read(engine.expenses([]))
        let plan = try engine.monthly("Music", "9.99")
        let operationID = UUID()
        let deviceID = UUID()
        func review(_ proposed: SubscriptionPlan) -> NativeSubscriptionReview {
            .init(
                proposed: proposed, original: nil, operationID: operationID, cutoff: fixture.today,
                timeZoneIdentifier: "UTC")
        }
        let prepared = try #require(
            NativeSubscriptionPreparation.prepareIfAvailable(review(plan), read: read, deviceID: deviceID, at: instant))
        #expect(prepared.plan.subscription.id == plan.subscription.id)
        #expect(
            prepared
                == (try NativeSubscriptionPreparation.prepare(
                    review(plan), read: read, deviceID: deviceID, at: instant)))
        let stranger = try foreignPlan()
        #expect(
            NativeSubscriptionPreparation.prepareIfAvailable(
                review(stranger), read: read, deviceID: deviceID, at: instant) == nil)
    }

    @Test("Answering usage records the answer; an archived subscription keeps its profile")
    func usage() throws {
        let plan = try engine.monthly("Music", "9.99")
        let answered = try #require(
            NativeSubscriptionEditing.answeringUsageIfAvailable(plan, inUse: false, today: fixture.today, at: instant))
        #expect(answered.subscription.profile.usage?.inUse == false)
        #expect(answered.subscription.profile.usage?.day == fixture.today)
        let archived = try fixture.steady(
            "Old", .monthly(every: 1, day: 22), "9.99", through: fixture.day(2027, 8, 31), state: .archived)
        #expect(
            NativeSubscriptionEditing.answeringUsageIfAvailable(
                archived, inUse: true, today: fixture.today, at: instant) == nil)
    }

    @Test("A website needs a secure address with a dotted host")
    func website() {
        #expect(SubscriptionProfile.isValidWebsite("example.com/account"))
        #expect(!SubscriptionProfile.isValidWebsite("ftp://example.com"))
        #expect(!SubscriptionProfile.isValidWebsite("localhost"))
        #expect(!SubscriptionProfile.isValidWebsite("   "))
    }

    @Test("The next charge is found after a day and absent when the day cannot move on")
    func nextCharge() throws {
        let plan = try engine.monthly("Music", "9.99")
        let after = try fixture.day(2026, 10, 22)
        #expect(
            NativeSubscriptionStatus.nextChargeIfAvailable(plan, after: after) == (try fixture.day(2026, 11, 22)))
        let last = try fixture.day(9999, 12, 31)
        #expect(throws: DomainValidationError.self) { try NativeSubscriptionStatus.nextCharge(plan, after: last) }
        #expect(NativeSubscriptionStatus.nextChargeIfAvailable(plan, after: last) == nil)
    }

    @Test("Coming up lists the next charge")
    func comingUp() throws {
        let plan = try engine.monthly("Music", "9.99")
        let items = try #require(NativeSubscriptionStatus.comingUpIfAvailable(plan, on: fixture.today))
        #expect(items == [.charge(try fixture.day(2026, 10, 22), amount: try fixture.money("9.99"), first: false)])
    }

    @Test("A price edit start follows the choice; a last day gives nothing")
    func applyStart() throws {
        let plan = try engine.monthly("Music", "9.99")
        let today = fixture.today
        #expect(
            NativeSubscriptionEditing.applyStartIfAvailable(plan, from: .nextCharge, chosen: today, today: today)
                == (try fixture.day(2026, 10, 22)))
        let last = try fixture.day(9999, 12, 31)
        #expect(
            NativeSubscriptionEditing.applyStartIfAvailable(plan, from: .nextCharge, chosen: last, today: last)
                == nil)
    }

    @Test("A charge link changes for a known charge; an unknown charge gives nothing")
    func chargeLink() throws {
        let day = try fixture.day(2026, 7, 22)
        let book = try engine.expenses([("Music", "9.99", day)])
        let plan = try engine.monthly("music", "9.99")
        let actual = try #require(book.events.first?.components.first)
        let linked = try #require(
            plan.changingChargeLinkIfAvailable(actual.id, linked: true, book: book, on: fixture.today, at: instant))
        #expect(linked.actualLinks.map(\.actual.id) == [actual.id])
        let unlinked = linked.changingChargeLinkIfAvailable(
            actual.id, linked: false, book: book, on: fixture.today, at: instant)
        #expect(unlinked?.actualLinks == [])
        #expect(
            plan.changingChargeLinkIfAvailable(EntityID(), linked: true, book: book, on: fixture.today, at: instant)
                == nil)
        #expect(
            plan.changingChargeLinkIfAvailable(actual.id, linked: false, book: book, on: fixture.today, at: instant)
                == nil)
    }

    @Test("The paid amount of a year is zero without links; a plan of another space gives nothing")
    func paidThisYear() throws {
        let read = try fixture.read(engine.expenses([]))
        let plan = try engine.monthly("Music", "9.99")
        #expect(
            NativeSubscriptionStatus.paidThisYearIfAvailable(plan, read: read, on: fixture.today, rates: [])
                == (try fixture.money("0")))
        let stranger = try foreignPlan()
        #expect(
            NativeSubscriptionStatus.paidThisYearIfAvailable(stranger, read: read, on: fixture.today, rates: []) == nil)
    }

    @Test("Three charges of one payee are found and planned; a last day cannot plan")
    func discovery() throws {
        let book = try engine.expenses([
            ("Streaming club", "10", fixture.day(2026, 7, 10)),
            ("Streaming club", "10", fixture.day(2026, 8, 10)),
            ("Streaming club", "10", fixture.day(2026, 9, 10)),
        ])
        let read = try fixture.read(book)
        let found = try #require(
            NativeSubscriptionDiscoveryReview.foundIfAvailable(read: read, today: fixture.today, dismissed: []))
        let first = try #require(found.first)
        #expect(first.name == "Streaming club")
        #expect(
            NativeSubscriptionDiscoveryReview.foundIfAvailable(
                read: read, today: fixture.today, dismissed: [first.candidate.pattern]) == [])
        let plan = try #require(
            NativeSubscriptionDiscoveryReview.planIfAvailable(
                first, spaceID: fixture.space, today: fixture.today, at: instant))
        #expect(plan.subscription.name == "Streaming club")
        let last = try fixture.day(9999, 12, 31)
        #expect(
            NativeSubscriptionDiscoveryReview.planIfAvailable(
                first, spaceID: fixture.space, today: last, at: instant) == nil)
    }

    @Test("The share of the average month needs a month that can end")
    func monthShare() throws {
        let read = try fixture.read(engine.expenses([("Pay", "1000.00", fixture.day(2026, 9, 2))]))
        let average = MoneyCalculations.quantity(try fixture.money("36.89"))
        let share = try #require(
            NativeSubscriptionMonthShare.calculateIfAvailable(
                read: read, today: fixture.today, currency: .eur, rates: [], averageMonth: average))
        #expect(share.rows.map(\.base) == [.spending])
        let last = try fixture.day(9999, 12, 31)
        #expect(throws: (any Error).self) {
            try NativeSubscriptionMonthShare.calculate(
                read: read, today: last, currency: .eur, rates: [], averageMonth: average)
        }
        #expect(
            NativeSubscriptionMonthShare.calculateIfAvailable(
                read: read, today: last, currency: .eur, rates: [], averageMonth: average) == nil)
    }
}
