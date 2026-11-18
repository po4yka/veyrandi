import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Native purchase restore of waits, pending changes, challenges, and Wallet drafts")
struct NativePurchaseRestoreReferenceTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    private typealias CategoryID = EntityID<VeyrandiCore.Category>

    private func wait(_ name: String, _ price: String, category: CategoryID?) throws -> NativePurchaseWait {
        try NativePurchaseWait(
            name: name, price: fixture.money(price), category: category, startedAt: fixture.berlin(10, 1, 9, 0),
            tierDays: 1, timeZoneIdentifier: "Europe/Berlin")
    }

    @Test("Waits keep their decision on the restored record; a reference that was not restored is dropped")
    func waits() throws {
        let (book, events) = try fixture.book([
            .init(amount: "80.00", day: fixture.day(10, 10), category: fixture.shopping)
        ])
        let decidedAt = try fixture.berlin(10, 10, 9, 0)
        var bought = try wait("Headphones", "80.00", category: fixture.shopping.id)
        let terms = try NativePayInParts(
            count: 3, firstPayment: fixture.day(11, 5), fees: fixture.money("0"), interest: nil)
        bought.parts = terms
        try bought.decide(.bought(event: events[0]), desire: 3, at: decidedAt)
        var skipped = try wait("Lamp", "45.00", category: EntityID())
        skipped.movedToGoal = .init(allocation: EntityID(), amount: try fixture.money("45.00"))
        try skipped.decide(.skipped, desire: nil, at: decidedAt)
        var extended = try wait("Chair", "60.00", category: fixture.shopping.id)
        try extended.extend(days: 2)
        var unknown = try wait("Book", "30.00", category: nil)
        try unknown.decide(.bought(event: EntityID()), desire: nil, at: decidedAt)
        let purchases = NativePurchaseBook(waits: [bought, skipped, extended, unknown])

        let restored = try LedgerRestore.rebuild(book, destination: SpaceID())
        let moved = try purchases.restoring(from: fixture.space, using: restored)
        let newShopping = try #require(restored.book.catalog.categories.first { $0.name == "Shopping" })
        let newEvent = try #require(restored.book.events.first)
        #expect(moved.waits.map(\.id) == [bought.id, skipped.id, extended.id, unknown.id])
        #expect(moved.waits[0].category == newShopping.id)
        #expect(moved.waits[0].outcome == .bought(event: newEvent.id))
        #expect(moved.waits[0].parts == terms)
        #expect(moved.waits[0].decidedAt == decidedAt && moved.waits[0].desireAtDecision == 3)
        #expect(moved.waits[1].category == nil)
        #expect(moved.waits[1].movedToGoal == nil)
        #expect(moved.waits[1].outcome == .skipped)
        #expect(moved.waits[2].endsAt == extended.endsAt)
        #expect(moved.waits[2].outcome == nil)
        #expect(moved.waits[3].outcome == .bought(event: nil))
    }

    @Test("A wait keeps its plan, its reasons, and the restored records that the person answered Not this for")
    func waitPlanAndAnswers() throws {
        let (book, events) = try fixture.book([
            .init(amount: "80.00", day: fixture.day(10, 10), category: fixture.shopping)
        ])
        var open = try wait("Headphones", "80.00", category: fixture.shopping.id)
        open.reasons = [.need, .sale]
        open.decisionReasons = [.want]
        open.rejected = [events[0], EntityID()]
        let restored = try LedgerRestore.rebuild(book, destination: SpaceID())
        let moved = try NativePurchaseBook(waits: [open]).restoring(from: fixture.space, using: restored)
        let newEvent = try #require(restored.book.events.first)
        // The life book keeps the plan under the same identifier, so a new one would add a second plan.
        #expect(moved.waits[0].plan == open.plan)
        #expect(moved.waits[0].reasons == [.need, .sale])
        #expect(moved.waits[0].decisionReasons == [.want])
        #expect(moved.waits[0].rejected == [newEvent.id])
    }

    @Test("The goal funding that a skip moved follows its restored allocation with the same amount")
    func movedToGoal() throws {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.entry.instant)
        let target = try FundingTarget(
            metadata: metadata, name: "Trip", definition: .init(purpose: .goal, target: fixture.money("1000.00")))
        let reference = ScopedReference<FundingTarget>(spaceID: fixture.space, id: target.id)
        let goal = try SavingsGoal(metadata: metadata, target: reference)
        let allocation = try FundingAllocation(
            metadata: metadata, target: reference, assignment: .init(money: fixture.money("45.00"), source: .pool))
        let book = try LedgerBook(
            spaceID: fixture.space, planning: .init(targets: [target], goals: [goal], allocations: [allocation]))
        var skipped = try wait("Lamp", "45.00", category: nil)
        skipped.movedToGoal = .init(allocation: allocation.id, amount: try fixture.money("45.00"))
        try skipped.decide(.skipped, desire: nil, at: fixture.berlin(10, 10, 9, 0))

        let restored = try LedgerRestore.rebuild(book, destination: SpaceID())
        let moved = try NativePurchaseBook(waits: [skipped]).restoring(from: fixture.space, using: restored)
        let newAllocation = try #require(restored.book.planning.allocations.first)
        #expect(newAllocation.id != allocation.id)
        let funding = NativeMovedToGoal(allocation: newAllocation.id, amount: try fixture.money("45.00"))
        #expect(moved.waits.first?.movedToGoal == funding)
    }

    @Test("Commitments on a category that was not restored are dropped, also their pending changes")
    func commitments() throws {
        let (book, _) = try fixture.book([])
        let now = try fixture.berlin(10, 13, 14, 0)
        let effective = now.addingTimeInterval(NativeSpendingCommitment.looseningDelay)
        let shopping = fixture.shopping.id
        let wait = NativeSpendingCommitment(rule: .waitAtOrAbove(try fixture.money("50.00"), days: 1))
        let lost = NativeSpendingCommitment(
            rule: .cap(category: EntityID(), period: .weekly, limit: try fixture.money("100.00")))
        let cap = NativeCommitmentRule.cap(category: shopping, period: .weekly, limit: try fixture.money("100.00"))
        var raised = NativeSpendingCommitment(rule: cap)
        raised.change(
            to: .cap(category: shopping, period: .monthly, limit: try fixture.money("600.00")), paused: false, at: now)
        var deleted = NativeSpendingCommitment(rule: cap)
        deleted.change(to: nil, paused: false, at: now)
        var elsewhere = NativeSpendingCommitment(rule: cap)
        elsewhere.change(
            to: .cap(category: EntityID(), period: .weekly, limit: try fixture.money("100.00")), paused: false, at: now)
        let purchases = NativePurchaseBook(commitments: [wait, lost, raised, deleted, elsewhere])

        let restored = try LedgerRestore.rebuild(book, destination: SpaceID())
        let moved = try purchases.restoring(from: fixture.space, using: restored)
        let newShopping = try #require(restored.book.catalog.categories.first { $0.name == "Shopping" }).id
        let newCap = NativeCommitmentRule.cap(
            category: newShopping, period: .weekly, limit: try fixture.money("100.00"))
        #expect(moved.commitments.map(\.id) == [wait.id, raised.id, deleted.id, elsewhere.id])
        #expect(moved.commitments[0] == wait)
        #expect(moved.commitments[1].rule == newCap)
        let monthly = NativeCommitmentRule.cap(
            category: newShopping, period: .monthly, limit: try fixture.money("600.00"))
        #expect(moved.commitments[1].pending == .init(rule: monthly, paused: false, effectiveAt: effective))
        #expect(moved.commitments[2].pending == .init(rule: nil, paused: false, effectiveAt: effective))
        // The change to a lost category does not become a delete: it is dropped, and the cap stays.
        #expect(moved.commitments[3].rule == newCap)
        #expect(moved.commitments[3].pending == nil)
    }

    @Test("Reviews, challenges, and Wallet drafts keep only restored references")
    func reviewsChallengesAndDrafts() throws {
        let (book, events) = try fixture.book([
            .init(amount: "80.00", day: fixture.day(10, 10), category: fixture.shopping),
            .init(amount: "20.00", day: fixture.day(10, 12), category: fixture.shopping, purpose: .refund),
        ])
        let october = try FinancialDateRange(start: fixture.day(10, 1), end: fixture.day(10, 31))
        let kept = try NativeSpendingChallenge(
            name: "Shopping", period: october, categories: [fixture.shopping.id], payees: [EntityID()],
            tags: [EntityID()], allowance: fixture.money("100.00"))
        let lost = try NativeSpendingChallenge(
            name: "Gone", period: october, categories: [EntityID()], payees: [EntityID()],
            allowance: fixture.money("0"))
        let capturedAt = try fixture.berlin(10, 14, 12, 0)
        func draft(_ merchant: String, _ state: NativeWalletCaptureState) throws -> NativeWalletCapture {
            try .init(
                amount: fixture.money("9.00"), merchant: merchant, card: "", capturedAt: capturedAt,
                timeZoneIdentifier: "Europe/Berlin", state: state)
        }
        let pending = try draft("Cafe", .pending)
        let confirmed = try draft("Store", .confirmed(events[0]))
        let unknown = try draft("Bakery", .confirmed(EntityID()))
        let rejected = try draft("Kiosk", .rejected)
        var purchases = NativePurchaseBook(
            challenges: [kept, lost], captures: [pending, confirmed, unknown, rejected],
            settings: .init(
                reviewCategories: [fixture.shopping.id, EntityID()], payPerHour: try fixture.money("18.00")))
        try purchases.update(
            .init(
                event: events[0], answer: .notWorthIt, reason: "Late", answeredOn: fixture.day(10, 24),
                refunds: [events[1], EntityID()]))
        purchases.update(.init(event: EntityID(), answer: .worthIt))

        let restored = try LedgerRestore.rebuild(book, destination: SpaceID())
        let moved = try purchases.restoring(from: fixture.space, using: restored)
        let newShopping = try #require(restored.book.catalog.categories.first { $0.name == "Shopping" }).id
        let newPurchase = try #require(
            restored.book.events.first { $0.components.first?.amount == (try? fixture.money("80.00")) }
        ).id
        let newRefund = try #require(
            restored.book.events.first { $0.components.first?.amount == (try? fixture.money("20.00")) }
        ).id
        let review = try #require(moved.reviews.first)
        #expect(moved.reviews.count == 1)
        #expect(review.event == newPurchase)
        #expect(review.answer == .notWorthIt && review.reason == "Late")
        #expect(review.answeredOn == (try fixture.day(10, 24)))
        #expect(review.refunds == [newRefund])
        #expect(moved.challenges.map(\.id) == [kept.id])
        #expect(moved.challenges.first?.categories == [newShopping])
        #expect(moved.challenges.first?.payees.isEmpty == true)
        #expect(moved.challenges.first?.tags.isEmpty == true)
        #expect(moved.captures.map(\.merchant) == ["Cafe", "Store", "Kiosk"])
        #expect(moved.captures.map(\.state) == [.pending, .confirmed(newPurchase), .rejected])
        #expect(moved.settings.reviewCategories == [newShopping])
        #expect(moved.settings.payPerHour == (try fixture.money("18.00")))
    }
}
