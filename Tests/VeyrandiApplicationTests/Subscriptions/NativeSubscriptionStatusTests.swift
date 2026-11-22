import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

/// The subscription list groups, the page facts, the cancel flow, Keep, Delete, and Apply from the next charge.
/// Today is 24 September 2026; a monthly subscription charges on the 22nd through 31 August 2027.
@Suite("Native subscription state")
struct NativeSubscriptionStatusTests {
    let engine: SubscriptionReviewEngineTests
    var fixture: NativeSubscriptionPlanFixture { engine.fixture }
    var instant: Date { fixture.metadata.createdAt }

    init() throws { engine = try SubscriptionReviewEngineTests() }

    @Test("Cancel is cancelling until its day and ended after it; Keep clears it")
    func cancelAndKeep() throws {
        let plan = try engine.monthly("Music", "9.99")
        #expect(NativeSubscriptionStatus.state(plan, on: fixture.today) == .active)
        let day = try fixture.day(2026, 10, 21)
        let cancelled = try NativeSubscriptionEditing.lifecycle(plan, action: .cancel(day), at: instant)
        #expect(NativeSubscriptionStatus.state(cancelled, on: fixture.today) == .cancelling(day))
        #expect(NativeSubscriptionStatus.state(cancelled, on: try fixture.day(2026, 10, 22)) == .ended)
        #expect(try cancelled.chargeDates(in: .init(start: fixture.today, end: fixture.day(2026, 12, 31))) == [])
        let kept = try NativeSubscriptionEditing.lifecycle(cancelled, action: .keep, at: instant)
        #expect(kept.subscription.profile.cancelOn == nil)
        #expect(NativeSubscriptionStatus.state(kept, on: fixture.today) == .active)
        #expect(
            try kept.chargeDates(in: .init(start: fixture.today, end: fixture.day(2026, 11, 30))) == [
                try fixture.day(2026, 10, 22), try fixture.day(2026, 11, 22),
            ])
        #expect(throws: DomainValidationError.self) {
            try NativeSubscriptionEditing.lifecycle(kept, action: .keep, at: instant)
        }
    }

    private func change(_ plan: SubscriptionPlan, _ amount: String, from: FinancialDate) throws
        -> NativeSubscriptionDatedChange
    {
        .init(
            name: plan.subscription.name, currency: .eur, charge: try EstimateRange(target: fixture.money(amount)),
            settings: plan.recurrences[0].terms.settings, anchor: plan.recurrences[0].anchor,
            dates: try .init(start: from, end: plan.horizon.end), priceID: .init(), recurrenceID: .init())
    }

    @Test("An edit before an announced price keeps that price; an edit on its day replaces it")
    func datedChangeKeepsLaterTerms() throws {
        let announced = try fixture.day(2026, 11, 22)
        let plan = try fixture.plan(
            "Video", .monthly(every: 1, day: 22), anchor: fixture.day(2026, 9, 22), through: fixture.day(2027, 8, 31),
            prices: [
                .init(first: fixture.day(2026, 9, 1), last: fixture.day(2026, 11, 21), amount: "12.99"),
                .init(first: announced, last: fixture.day(2027, 8, 31), amount: "15.99"),
            ],
            horizon: .init(start: fixture.day(2026, 9, 1), end: fixture.day(2027, 8, 31)))
        func prices(_ plan: SubscriptionPlan) -> [String] {
            plan.terms.filter(\.metadata.state.hasFinancialEffect).sorted { $0.effective.start < $1.effective.start }
                .map { term in
                    let start = term.effective.start
                    return "\(start.month)-\(start.day) \(term.charge.target?.amount.canonicalString ?? "")"
                }
        }
        let edited = try NativeSubscriptionEditing.datedChange(
            plan, change: change(plan, "13.99", from: fixture.today), at: instant)
        #expect(prices(edited) == ["9-1 12.99", "9-24 13.99", "11-22 15.99"])
        #expect(
            edited.terms.first { $0.effective.start == fixture.today }?.effective.end == (try fixture.day(2026, 11, 21))
        )
        let replaced = try NativeSubscriptionEditing.datedChange(
            plan, change: change(plan, "16.99", from: announced), at: instant)
        #expect(prices(replaced) == ["9-1 12.99", "11-22 16.99"])
    }

    @Test("An edit keeps a later pause, and overlapping pauses become one")
    func pausesSurviveAnEditAndMerge() throws {
        let plan = try engine.monthly("Gym", "30.00")
        let first = try FinancialDateRange(start: fixture.day(2026, 12, 1), end: fixture.day(2026, 12, 31))
        let paused = try NativeSubscriptionEditing.lifecycle(plan, action: .pause(first), at: instant)
        let edited = try NativeSubscriptionEditing.datedChange(
            paused, change: change(paused, "35.00", from: fixture.today), at: instant)
        let active = edited.recurrences.filter(\.terms.metadata.state.hasFinancialEffect)
        #expect(active.flatMap(\.terms.pauses) == [first])
        let second = try FinancialDateRange(start: fixture.day(2026, 12, 15), end: fixture.day(2027, 1, 15))
        let again = try NativeSubscriptionEditing.lifecycle(paused, action: .pause(second), at: instant)
        #expect(
            again.recurrences.flatMap(\.terms.pauses)
                == [try FinancialDateRange(start: fixture.day(2026, 12, 1), end: fixture.day(2027, 1, 15))])
    }

    @Test("Only an archived subscription is deleted, and no group lists it")
    func deletePermanently() throws {
        let plan = try engine.monthly("Cloud", "2.99")
        #expect(throws: DomainValidationError.self) {
            try NativeSubscriptionEditing.lifecycle(plan, action: .delete, at: instant)
        }
        let archived = try NativeSubscriptionEditing.lifecycle(plan, action: .archive, at: instant)
        let deleted = try NativeSubscriptionEditing.lifecycle(archived, action: .delete, at: instant)
        #expect(NativeSubscriptionStatus.state(deleted, on: fixture.today) == .deleted)
        let groups = NativeSubscriptionStatus.groups([deleted, archived], on: fixture.today)
        #expect(groups.map(\.group) == [.archived])
        #expect(groups.first?.plans.count == 1)
    }

    @Test("Groups follow the state and search filters by name")
    func groupsAndSearch() throws {
        let active = try engine.monthly("Video", "12.99")
        let paused = try NativeSubscriptionEditing.lifecycle(
            try engine.monthly("Gym", "30.00"),
            action: .pause(.init(start: fixture.today, end: fixture.day(2026, 12, 31))), at: instant)
        let ended = try NativeSubscriptionEditing.lifecycle(
            try engine.monthly("News", "5.00"), action: .end(fixture.day(2026, 9, 23)), at: instant)
        let groups = NativeSubscriptionStatus.groups([paused, ended, active], on: fixture.today)
        #expect(groups.map(\.group) == [.active, .pausedOrEnding, .ended])
        #expect(groups.map { $0.plans.map(\.subscription.name) } == [["Video"], ["Gym"], ["News"]])
        #expect(
            NativeSubscriptionStatus.groups([paused, ended, active], on: fixture.today, matching: "vid").map(\.group)
                == [.active])
    }

    @Test("Coming up names the next charge and the end of a trial; the next charge is after today")
    func comingUp() throws {
        let trial = try ServiceInterval(
            metadata: fixture.metadata, subscription: .init(spaceID: fixture.space, id: .init()),
            dates: .init(start: fixture.day(2026, 9, 1), end: fixture.day(2026, 10, 5)), kind: .trial)
        let base = try engine.monthly("Learning", "8.00")
        let plan = try engine.with(
            base,
            access: [
                try ServiceInterval(
                    id: trial.id, metadata: fixture.metadata,
                    subscription: .init(spaceID: fixture.space, id: base.subscription.id), dates: trial.dates,
                    kind: .trial)
            ])
        #expect(NativeSubscriptionStatus.state(plan, on: fixture.today) == .trial)
        let items = try NativeSubscriptionStatus.comingUp(plan, on: fixture.today)
        #expect(
            items == [
                .trialEnds(try fixture.day(2026, 10, 5)),
                .charge(try fixture.day(2026, 10, 22), amount: try fixture.money("8.00"), first: false),
            ])
        let next = try NativeSubscriptionStatus.nextCharge(plan, after: fixture.day(2026, 10, 22))
        #expect(next == (try fixture.day(2026, 11, 22)))
    }

    @Test("Paid this year counts only linked charges in the year through the cutoff")
    func paidThisYear() throws {
        let linkedDay = try fixture.day(2026, 7, 22)
        let priorYear = try fixture.day(2025, 12, 22)
        let futureDay = try fixture.day(2026, 10, 22)
        let book = try engine.expenses([
            ("Music", "9.99", priorYear),
            ("Music", "9.99", linkedDay),
            ("Music", "200", fixture.day(2026, 8, 22)),
            ("Music", "9.99", futureDay),
        ])
        var plan = try engine.monthly("music", "9.99")
        let read = try fixture.read(book)
        #expect(try NativeSubscriptionStatus.paidThisYear(plan, read: read, on: fixture.today) == fixture.money("0"))
        for day in [priorYear, linkedDay, futureDay] {
            let actual = try #require(book.events.first { $0.dates.financialDate == day }?.components.first)
            plan = try NativeSubscriptionStatus.changingChargeLink(
                actual.id, linked: true, plan: plan, book: book, on: futureDay, at: instant)
        }
        #expect(try NativeSubscriptionStatus.paidThisYear(plan, read: read, on: fixture.today) == fixture.money("9.99"))
        #expect(try NativeSubscriptionStatus.paidThisYear(plan, read: read, on: futureDay) == fixture.money("19.98"))
    }

    @Test("A term that ends before the horizon is a fixed term")
    func fixedTerm() throws {
        let plan = try fixture.plan(
            "Course", .monthly(every: 1, day: 22), anchor: fixture.day(2026, 9, 22), through: fixture.day(2027, 2, 28),
            prices: [.init(first: fixture.day(2026, 9, 1), last: fixture.day(2027, 2, 28), amount: "20.00")],
            horizon: .init(start: fixture.day(2026, 9, 1), end: fixture.day(2027, 8, 31)))
        #expect(NativeSubscriptionStatus.state(plan, on: fixture.today) == .fixedTerm(try fixture.day(2027, 2, 28)))
        #expect(NativeSubscriptionStatus.state(plan, on: fixture.today).group == .active)
    }

    @Test("A price edit applies from the next charge, today, or a chosen day")
    func applyFrom() throws {
        let plan = try engine.monthly("Music", "9.99")
        let today = fixture.today
        #expect(
            try NativeSubscriptionEditing.applyStart(plan, from: .nextCharge, chosen: today, today: today)
                == (try fixture.day(2026, 10, 22)))
        #expect(try NativeSubscriptionEditing.applyStart(plan, from: .today, chosen: today, today: today) == today)
        let later = try fixture.day(2026, 12, 1)
        #expect(try NativeSubscriptionEditing.applyStart(plan, from: .date, chosen: later, today: today) == later)
        #expect(
            try NativeSubscriptionEditing.applyStart(plan, from: .date, chosen: fixture.day(2026, 9, 1), today: today)
                == today)
    }

    @Test("Price varies orders lowest, estimate and highest")
    func priceRange() throws {
        let range = try NativeSubscriptionEditing.range(
            low: fixture.money("8.00"), estimate: fixture.money("9.99"), high: fixture.money("12.00"))
        #expect(range.low == (try fixture.money("8.00")))
        #expect(range.high == (try fixture.money("12.00")))
        #expect(throws: DomainValidationError.self) {
            try NativeSubscriptionEditing.range(
                low: fixture.money("10.00"), estimate: fixture.money("9.99"), high: fixture.money("12.00"))
        }
    }

    @Test("Keep restores a fixed-term end; a cancel that removed a later price cannot be kept or undone")
    func keepAndUndoLimits() throws {
        let fixed = try fixture.plan(
            "Course", .monthly(every: 1, day: 22), anchor: fixture.day(2026, 9, 22), through: fixture.day(2027, 2, 28),
            prices: [.init(first: fixture.day(2026, 9, 1), last: fixture.day(2027, 2, 28), amount: "20.00")],
            horizon: .init(start: fixture.day(2026, 9, 1), end: fixture.day(2027, 8, 31)))
        let cancelled = try NativeSubscriptionEditing.lifecycle(
            fixed, action: .cancel(fixture.day(2026, 11, 30)), at: instant)
        #expect(NativeSubscriptionEditing.canUndo(cancelled, restoring: fixed))
        let kept = try NativeSubscriptionEditing.lifecycle(cancelled, action: .keep, at: instant)
        #expect(NativeSubscriptionStatus.state(kept, on: fixture.today) == .fixedTerm(try fixture.day(2027, 2, 28)))
        let stepped = try fixture.plan(
            "Video", .monthly(every: 1, day: 22), anchor: fixture.day(2026, 9, 22), through: fixture.day(2027, 8, 31),
            prices: [
                .init(first: fixture.day(2026, 9, 1), last: fixture.day(2026, 12, 31), amount: "10.00"),
                .init(first: fixture.day(2027, 1, 1), last: fixture.day(2027, 8, 31), amount: "12.00"),
            ],
            horizon: .init(start: fixture.day(2026, 9, 1), end: fixture.day(2027, 8, 31)))
        let ended = try NativeSubscriptionEditing.lifecycle(
            stepped, action: .cancel(fixture.day(2026, 11, 30)), at: instant)
        #expect(ended.subscription.profile.cancellation?.reversible == false)
        #expect(!NativeSubscriptionEditing.canUndo(ended, restoring: stepped))
        #expect(throws: DomainValidationError.self) {
            try NativeSubscriptionEditing.lifecycle(ended, action: .keep, at: instant)
        }
    }
}
