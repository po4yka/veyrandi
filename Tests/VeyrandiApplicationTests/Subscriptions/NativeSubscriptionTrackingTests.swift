import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native subscription tracking")
struct NativeSubscriptionTrackingTests {
    let engine: SubscriptionReviewEngineTests
    var fixture: NativeSubscriptionPlanFixture { engine.fixture }

    init() throws { engine = try SubscriptionReviewEngineTests() }

    @Test("The service picker searches templates by name and never suggests a price")
    func services() {
        #expect(NativeSubscriptionService.search("music").map(\.name) == ["Music streaming"])
        #expect(NativeSubscriptionService.search("  ").count == NativeSubscriptionService.all.count)
        #expect(NativeSubscriptionService.search("zzz").isEmpty)
        #expect(NativeSubscriptionService.all.first { $0.id == "insurance" }?.kind == .insurance)
    }

    @Test("Three monthly charges of one payee are found, and the picked one becomes a subscription")
    func discovery() throws {
        let book = try engine.expenses([
            ("Streaming club", "9.99", fixture.day(2026, 7, 10)),
            ("Streaming club", "9.99", fixture.day(2026, 8, 10)),
            ("Streaming club", "9.99", fixture.day(2026, 9, 10)),
        ])
        let found = try NativeSubscriptionDiscoveryReview.found(read: fixture.read(book), today: fixture.today)
        let first = try #require(found.first)
        #expect(found.count == 1)
        #expect(first.name == "Streaming club")
        #expect(first.latest == (try fixture.money("9.99")))
        #expect(first.schedule == .monthly(every: 1, day: 10))
        let plan = try NativeSubscriptionDiscoveryReview.plan(
            first, spaceID: fixture.space, today: fixture.today, at: fixture.metadata.createdAt)
        #expect(
            try plan.chargeDates(in: .init(start: fixture.today, end: fixture.day(2026, 10, 31))) == [
                try fixture.day(2026, 10, 10)
            ])
        #expect(plan.subscription.counterparty?.id == first.candidate.pattern.merchant.id)
    }

    @Test("A profile change keeps the terms; an ended subscription reactivates with the same identity")
    func profileAndReactivation() throws {
        let ended = try fixture.plan(
            "Video streaming", .monthly(every: 1, day: 22), anchor: fixture.day(2026, 1, 22),
            through: fixture.day(2026, 8, 31),
            prices: [.init(first: fixture.day(2026, 1, 1), last: fixture.day(2026, 8, 31), amount: "12.99")],
            horizon: .init(start: fixture.day(2026, 1, 1), end: fixture.day(2026, 8, 31)))
        let instant = fixture.metadata.createdAt
        let site = try SubscriptionProfile.website(from: "example.com/account")
        let profiled = try NativeSubscriptionEditing.profile(
            ended, profile: SubscriptionProfile(kind: .video, website: site), at: instant)
        #expect(profiled.terms == ended.terms)
        #expect(profiled.subscription.profile.website?.absoluteString == "https://example.com/account")
        #expect(!profiled.isLive(on: fixture.today))
        let change = NativeSubscriptionDatedChange(
            name: "Video streaming", currency: .eur, charge: try EstimateRange(target: fixture.money("13.99")),
            settings: try RecurrenceSettings(
                schedule: .monthly(every: 1, day: 1), clock: ScheduleClock(timeZoneIdentifier: "UTC")),
            anchor: try fixture.day(2026, 10, 1),
            dates: try .init(start: fixture.day(2026, 10, 1), end: fixture.day(2027, 9, 30)), priceID: .init(),
            recurrenceID: .init())
        let again = try NativeSubscriptionEditing.reactivate(
            profiled, change: change, today: fixture.today, at: instant)
        #expect(again.subscription.id == ended.subscription.id)
        #expect(again.isLive(on: fixture.today))
        #expect(again.terms.count == 2)
        #expect(again.subscription.profile.kind == .video)
        #expect(throws: DomainValidationError.self) {
            try NativeSubscriptionEditing.reactivate(again, change: change, today: fixture.today, at: instant)
        }
        #expect(throws: DomainValidationError.self) { try SubscriptionProfile.website(from: "ftp://example.com") }
    }

    @Test("Reminders follow the lead time of each subscription and skip past days")
    func reminders() throws {
        let standard = try engine.monthly("Music streaming", "9.99", day: 26)
        let early = try engine.with(
            try engine.monthly("Gym", "30.00", day: 26), profile: SubscriptionProfile(reminder: .daysBefore(3)))
        let off = try engine.with(
            try engine.monthly("Cloud", "2.99", day: 26), profile: SubscriptionProfile(reminder: .off))
        let schedule = try NativeSubscriptionReminders.schedule([standard, early, off], today: fixture.today)
        let days = schedule.map { "\($0.name) \($0.remindOn.month)-\($0.remindOn.day)" }
        // The window ends on 23 November, so the charges of 26 November get no reminder yet.
        #expect(days == ["Music streaming 9-25", "Gym 10-23", "Music streaming 10-25"])
    }

    @Test("Costs group by type and the next 12 months compare with the recorded last 12")
    func typeCosts() throws {
        let video = try engine.with(
            try engine.monthly("Video", "10.00", day: 5), profile: SubscriptionProfile(kind: .video))
        let music = try engine.with(
            try engine.monthly("Music", "5.00", day: 5), profile: SubscriptionProfile(kind: .music))
        let horizon = try FinancialDateRange(start: fixture.day(2026, 9, 5), end: fixture.day(2027, 9, 30))
        let plans = try [video, music].map { plan in
            try SubscriptionPlan(
                subscription: plan.subscription, rule: plan.rule,
                recurrences: plan.recurrences.map { item in
                    .init(
                        terms: try RecurrenceTerms(
                            id: item.terms.id, metadata: item.terms.metadata, effective: horizon,
                            settings: item.terms.settings), anchor: item.anchor)
                },
                terms: try plan.terms.map {
                    try SubscriptionTerms(
                        id: $0.id, metadata: $0.metadata, subscription: $0.subscription, effective: horizon,
                        currency: $0.currency, charge: $0.charge)
                }, access: [], reportingCurrency: .eur, horizon: horizon)
        }
        let projection = try fixture.project(plans)
        let rows = try NativeSubscriptionTypeCosts.make(plan: projection, owners: plans)
        #expect(rows.map(\.kind) == [.video, .music])
        #expect(rows.map(\.total) == [try fixture.money("120.00"), try fixture.money("60.00")])
        let book = try engine.expenses([
            ("Video", "10.00", fixture.day(2026, 8, 5)), ("Video", "10.00", fixture.day(2026, 9, 5)),
        ])
        let comparison = try #require(
            try NativeSubscriptionTypeCosts.comparison(
                plan: projection, owners: plans, ledger: book, today: fixture.today))
        #expect(comparison.next == (try fixture.money("180.00")))
        #expect(comparison.last == (try fixture.money("10.00")))
        #expect(comparison.change == (try fixture.money("170.00")))
        let parts = try NativeSubscriptionTypeCosts.monthly(plan: projection, owners: plans)
        #expect(parts.count == 24)
        #expect(parts.prefix(2).map(\.kind) == [.music, .video])
        #expect(parts.prefix(2).map(\.total) == [try fixture.money("5.00"), try fixture.money("10.00")])
        let lines = try #require(
            try NativeSubscriptionTypeCosts.cumulative(
                plan: projection, owners: plans, ledger: book, today: fixture.today))
        #expect(lines.next.first == (try fixture.money("15.00")))
        #expect(lines.next.last == (try fixture.money("180.00")))
        // August 2026 is the last of the 12 months before September; the September record is this month.
        #expect(lines.last[10] == (try fixture.money("0.00")))
        #expect(lines.last[11] == (try fixture.money("10.00")))
    }
}
