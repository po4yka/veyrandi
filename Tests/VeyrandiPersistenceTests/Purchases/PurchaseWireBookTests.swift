import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiPersistence

/// Synthetic purchase books in EUR. Each stored form is written and read back as JSON, the format of the store.
@Suite("Purchase wire book round trip and invalid stored values")
struct PurchaseWireBookTests {
    let start = Date(timeIntervalSince1970: 1_792_000_000)

    private func eur(_ amount: String) throws -> Money { try Money(amount, currency: .eur) }
    private func day(_ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: 2026, month: month, day: day)
    }

    private func wait(_ name: String) throws -> NativePurchaseWait {
        try NativePurchaseWait(
            name: name, price: eur("240.00"), category: .init(), payee: "Store", startedAt: start, tierDays: 7,
            timeZoneIdentifier: "Europe/Berlin", desireAtStart: 4, note: "Synthetic")
    }

    private func roundTrip<Wire: Codable>(_ wire: Wire) throws -> Wire {
        try JSONDecoder().decode(Wire.self, from: JSONEncoder().encode(wire))
    }

    /// The stored JSON of `wire` after `change`, read back as the same wire type.
    private func edited<Wire: Codable>(_ wire: Wire, _ change: (inout [String: Any]) -> Void) throws -> Wire {
        var object = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(wire)) as? [String: Any])
        change(&object)
        return try JSONDecoder().decode(Wire.self, from: JSONSerialization.data(withJSONObject: object))
    }

    @Test("Every outcome, parts, goal funding, pending change, and draft state reads back the same")
    func fullBook() throws {
        var bought = try wait("Headphones")
        bought.parts = try NativePayInParts(
            count: 4, firstPayment: day(11, 5), fees: eur("24.00"), interest: eur("0"))
        try bought.decide(.bought(event: .init()), desire: 2, at: start.addingTimeInterval(86_400))
        var skipped = try wait("Lamp")
        skipped.movedToGoal = .init(allocation: .init(), amount: try eur("45.00"))
        try skipped.decide(.skipped, desire: nil, at: start.addingTimeInterval(3_600))
        var removed = try wait("Chair")
        removed.parts = try NativePayInParts(count: 2, firstPayment: day(11, 1), fees: nil, interest: nil)
        try removed.decide(.removed, desire: nil, at: start.addingTimeInterval(7_200))
        var waiting = try wait("Desk")
        waiting.reasons = [.need, .sale]
        waiting.decisionReasons = [.want]
        let category = EntityID<VeyrandiCore.Category>()
        var raised = NativeSpendingCommitment(rule: .cap(category: category, period: .monthly, limit: try eur("200")))
        raised.change(to: .cap(category: category, period: .monthly, limit: try eur("300")), paused: true, at: start)
        let challenge = try NativeSpendingChallenge(
            name: "Quiet month", period: .init(start: day(10, 1), end: day(10, 31)), categories: [.init(), .init()],
            payees: [.init(), .init()], tags: [.init(), .init()], allowance: eur("50.00"))
        func capture(_ merchant: String, _ state: NativeWalletCaptureState) throws -> NativeWalletCapture {
            try .init(
                amount: eur("42.80"), merchant: merchant, card: "Card", capturedAt: start,
                timeZoneIdentifier: "Europe/Berlin", state: state)
        }
        let book = try NativePurchaseBook(
            waits: [bought, skipped, removed, waiting],
            reviews: [
                .init(
                    event: .init(), answer: .notWorthIt, reason: "Late", answeredOn: day(10, 24),
                    returnBy: day(10, 30), refunded: true, refunds: [.init(), .init()]),
                .init(event: .init()),
            ],
            commitments: [raised, .init(rule: .waitAtOrAbove(try eur("50"), days: 1), paused: true)],
            challenges: [challenge],
            captures: [
                try capture("Cafe", .pending), try capture("Store", .confirmed(.init())),
                try capture("Kiosk", .rejected),
            ],
            settings: .init(
                reviewCategories: [.init(), .init()], smallPurchaseThreshold: try eur("10"),
                payPerHour: try eur("18.00"),
                waitTiers: try NativeWaitTiers(rows: [.init(from: ExactDecimal("40.50"), days: 3)]), payJob: .init()),
            revision: Revision(3))

        let read = try roundTrip(PurchaseWireBook(book)).value()
        #expect(read == book)
        #expect(read.waits.map(\.outcome) == [bought.outcome, .skipped, .removed, nil])
        #expect(read.waits[2].parts?.fees == nil)
        #expect(read.commitments[0].pending?.paused == true)
        #expect(read.revision == Revision(3))
        #expect(read.waits[3].reasons == [.need, .sale] && read.waits[3].decisionReasons == [.want])
        #expect(read.settings.waitTiers.rows == [.init(from: try ExactDecimal("40.50"), days: 3)])
    }

    @Test("An unknown wait outcome or review answer is an invalid archive")
    func unknownWords() throws {
        var decided = try wait("Headphones")
        try decided.decide(.skipped, desire: nil, at: start)
        let outcome = try edited(PurchaseWireWait(decided)) { $0["outcome"] = "lost" }
        #expect(throws: LedgerPersistenceError.invalidArchive) { try outcome.value() }
        let reason = try edited(PurchaseWireWait(decided)) { $0["reasons"] = ["lazy"] }
        #expect(throws: LedgerPersistenceError.invalidArchive) { try reason.value() }
        let review = NativePurchaseReview(event: .init(), answer: .worthIt)
        let answer = try edited(PurchaseWireReview(review)) { $0["answer"] = "maybe" }
        #expect(throws: LedgerPersistenceError.invalidArchive) { try answer.value() }
    }

    @Test("A wait rule keeps its days and needs them in the range")
    func waitRuleDays() throws {
        let wait = NativeCommitmentRule.waitAtOrAbove(try eur("200"), days: 14)
        for days in [1, 14, 365] {
            let rule = NativeCommitmentRule.waitAtOrAbove(try eur("200"), days: days)
            #expect(try roundTrip(PurchaseWireRule(rule)).value() == rule)
        }
        let noDays = try edited(PurchaseWireRule(wait)) { $0.removeValue(forKey: "days") }
        #expect(throws: LedgerPersistenceError.invalidArchive) { try noDays.value() }
        for days in [0, 366] {
            let outside = try edited(PurchaseWireRule(wait)) { $0["days"] = days }
            #expect(throws: LedgerPersistenceError.invalidArchive) { try outside.value() }
        }
    }

    @Test("A rule needs a known kind, and a cap needs its category")
    func rules() throws {
        let cap = NativeCommitmentRule.cap(category: .init(), period: .weekly, limit: try eur("100"))
        #expect(try roundTrip(PurchaseWireRule(cap)).value() == cap)
        let daily = try edited(PurchaseWireRule(cap)) { $0["kind"] = "daily" }
        #expect(throws: LedgerPersistenceError.invalidArchive) { try daily.value() }
        let orphan = try edited(PurchaseWireRule(cap)) { $0.removeValue(forKey: "category") }
        #expect(throws: LedgerPersistenceError.invalidArchive) { try orphan.value() }
    }

    @Test("A pending change needs its pause flag and its instant together")
    func pendingChange() throws {
        var commitment = NativeSpendingCommitment(rule: .waitAtOrAbove(try eur("50"), days: 1))
        commitment.change(to: commitment.rule, paused: true, at: start)
        let pause = try #require(commitment.pending)
        #expect(pause.rule == commitment.rule)
        #expect(pause.paused)
        let read = try roundTrip(PurchaseWireCommitment(commitment)).value()
        #expect(read == commitment)
        #expect(read.pending == pause)
        let noFlag = try edited(PurchaseWireCommitment(commitment)) { $0.removeValue(forKey: "pendingPaused") }
        #expect(throws: LedgerPersistenceError.invalidArchive) { try noFlag.value() }
        let noInstant = try edited(PurchaseWireCommitment(commitment)) { $0.removeValue(forKey: "pendingAt") }
        #expect(throws: LedgerPersistenceError.invalidArchive) { try noInstant.value() }
    }

    @Test("A draft state must match its record: confirmed needs one, pending and rejected have none")
    func captureStates() throws {
        let pending = try NativeWalletCapture(
            amount: eur("9.00"), merchant: "Cafe", card: "", capturedAt: start, timeZoneIdentifier: "Europe/Berlin")
        let event = UUID().uuidString
        let pendingWithRecord = try edited(PurchaseWireCapture(pending)) { $0["event"] = event }
        #expect(throws: LedgerPersistenceError.invalidArchive) { try pendingWithRecord.value() }
        let confirmedWithout = try edited(PurchaseWireCapture(pending)) { $0["state"] = "confirmed" }
        #expect(throws: LedgerPersistenceError.invalidArchive) { try confirmedWithout.value() }
        let rejectedWithRecord = try edited(PurchaseWireCapture(pending)) {
            $0["state"] = "rejected"
            $0["event"] = event
        }
        #expect(throws: LedgerPersistenceError.invalidArchive) { try rejectedWithRecord.value() }
        let unknown = try edited(PurchaseWireCapture(pending)) { $0["state"] = "declined" }
        #expect(throws: LedgerPersistenceError.invalidArchive) { try unknown.value() }
    }

    private var invalid: LedgerPersistenceError { .invalidArchive }

    @Test("A field group that is stored in part is a damaged record: parts, goal funding, and the bought record")
    func incompleteGroups() throws {
        var parts = try wait("Headphones")
        parts.parts = try NativePayInParts(count: 4, firstPayment: day(11, 5), fees: eur("24.00"), interest: eur("0"))
        for key in ["partsCount", "partsFirst", "partsEvery"] {
            let damaged = try edited(PurchaseWireWait(parts)) { $0.removeValue(forKey: key) }
            #expect(throws: invalid) { try damaged.value() }
        }
        let plain = try wait("Lamp")
        let strayInterval = try edited(PurchaseWireWait(plain)) { $0["partsEvery"] = "month" }
        #expect(throws: invalid) { try strayInterval.value() }
        let strayFees = try edited(PurchaseWireWait(plain)) { $0["partsFees"] = ["amount": "5", "currency": "EUR"] }
        #expect(throws: invalid) { try strayFees.value() }

        var moved = try wait("Chair")
        moved.movedToGoal = .init(allocation: .init(), amount: try eur("45.00"))
        try moved.decide(.skipped, desire: nil, at: start.addingTimeInterval(3_600))
        for key in ["movedAllocation", "movedAmount"] {
            let damaged = try edited(PurchaseWireWait(moved)) { $0.removeValue(forKey: key) }
            #expect(throws: invalid) { try damaged.value() }
        }
        // Only a bought wait names a record.
        let record = UUID().uuidString
        let skippedWithRecord = try edited(PurchaseWireWait(moved)) { $0["boughtEvent"] = record }
        #expect(throws: invalid) { try skippedWithRecord.value() }
        let waitingWithRecord = try edited(PurchaseWireWait(plain)) { $0["boughtEvent"] = record }
        #expect(throws: invalid) { try waitingWithRecord.value() }
    }

    @Test("A stored desire outside 1 to 5 is refused, at the start and at the decision")
    func desireRange() throws {
        var decided = try wait("Headphones")
        try decided.decide(.skipped, desire: 2, at: start.addingTimeInterval(3_600))
        #expect(try roundTrip(PurchaseWireWait(decided)).value().desireAtDecision == 2)
        for (key, value) in [
            ("desireAtDecision", 0), ("desireAtDecision", 6), ("desireAtStart", 0), ("desireAtStart", 9),
        ] {
            let damaged = try edited(PurchaseWireWait(decided)) { $0[key] = value }
            #expect(throws: invalid) { try damaged.value() }
        }
    }

    @Test("A book with a repeated identity is refused: waits, reviews, commitments, challenges, drafts, bought records")
    func repeatedIdentities() throws {
        let first = try wait("Headphones")
        let review = NativePurchaseReview(event: .init(), answer: .worthIt, returnBy: try day(10, 24))
        var later = review
        later.returnBy = try day(10, 30)
        let commitment = NativeSpendingCommitment(rule: .waitAtOrAbove(try eur("50"), days: 1))
        let challenge = try NativeSpendingChallenge(
            name: "Quiet month", period: .init(start: day(10, 1), end: day(10, 31)), categories: [.init()],
            allowance: eur("0"))
        let draft = try NativeWalletCapture(
            amount: eur("9.00"), merchant: "Cafe", card: "", capturedAt: start, timeZoneIdentifier: "Europe/Berlin")
        let record = EntityID<LedgerEvent>()
        var bought = try wait("Lamp")
        try bought.decide(.bought(event: record), desire: nil, at: start)
        var boughtAgain = try wait("Chair")
        try boughtAgain.decide(.bought(event: record), desire: nil, at: start)
        let books: [NativePurchaseBook] = [
            .init(waits: [first, first]),
            // Two stored reviews of one record hold two return dates; neither is the date.
            .init(reviews: [review, later]),
            .init(commitments: [commitment, commitment]),
            .init(challenges: [challenge, challenge]),
            .init(captures: [draft, draft]),
            .init(waits: [bought, boughtAgain]),
        ]
        for book in books {
            #expect(throws: invalid) { try roundTrip(PurchaseWireBook(book)).value() }
        }
        let single = NativePurchaseBook(
            waits: [first, bought], reviews: [review], commitments: [commitment], challenges: [challenge],
            captures: [draft])
        #expect(try roundTrip(PurchaseWireBook(single)).value() == single)
    }

    @Test("A stored list that repeats an item is refused: rejected records, reasons, refunds, scope, categories")
    func repeatedItems() throws {
        let id = UUID().uuidString
        let plain = try wait("Headphones")
        let rejected = try edited(PurchaseWireWait(plain)) { $0["rejected"] = [id, id] }
        #expect(throws: invalid) { try rejected.value() }
        let reasons = try edited(PurchaseWireWait(plain)) { $0["reasons"] = ["need", "need"] }
        #expect(throws: invalid) { try reasons.value() }
        let review = NativePurchaseReview(event: .init(), answer: .worthIt)
        let refunds = try edited(PurchaseWireReview(review)) { $0["refunds"] = [id, id] }
        #expect(throws: invalid) { try refunds.value() }
        let challenge = try NativeSpendingChallenge(
            name: "Quiet month", period: .init(start: day(10, 1), end: day(10, 31)), categories: [.init()],
            allowance: eur("0"))
        for key in ["categories", "payees", "tags"] {
            let repeated = try edited(PurchaseWireChallenge(challenge)) { $0[key] = [id, id] }
            #expect(throws: invalid) { try repeated.value() }
        }
        let book = try edited(PurchaseWireBook(NativePurchaseBook())) { $0["reviewCategories"] = [id, id] }
        #expect(throws: invalid) { try book.value() }
    }

    @Test("The stored end of a wait is read back and not calculated again; an end before the start is refused")
    func storedEnd() throws {
        let plain = try wait("Headphones")
        // New time zone data can move the calculated end; the stored end stays the end of the wait.
        let earlier = plain.endsAt.addingTimeInterval(-3_600)
        let moved = try edited(PurchaseWireWait(plain)) { $0["endsAt"] = earlier.timeIntervalSinceReferenceDate }
        #expect(try moved.value().endsAt == earlier)
        // A zone that the device no longer knows does not make the book unreadable.
        let unknownZone = try edited(PurchaseWireWait(plain)) { $0["timeZone"] = "Mars/Olympus" }
        #expect(try unknownZone.value().endsAt == plain.endsAt)
        let beforeStart = try edited(PurchaseWireWait(plain)) {
            $0["endsAt"] = start.addingTimeInterval(-1).timeIntervalSinceReferenceDate
        }
        #expect(throws: invalid) { try beforeStart.value() }
    }
}
