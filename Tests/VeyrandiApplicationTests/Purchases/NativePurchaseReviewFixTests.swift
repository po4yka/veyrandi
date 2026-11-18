import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

/// The purchase-decision defects found in the session review.
struct NativePurchaseReviewFixTests {
    private let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    private func cap(_ period: NativeCapPeriod, _ amount: String) throws -> NativeCommitmentRule {
        .cap(category: fixture.shopping.id, period: period, limit: try fixture.money(amount))
    }

    @Test("A cap change waits when it allows more in any week or any month")
    func capStrictness() throws {
        // Monthly 1000 to weekly 300 allows up to 1800 in a month.
        #expect(try cap(.monthly, "1000").isLooser(cap(.weekly, "300")))
        // Weekly 100 to monthly 400 allows 400 in one week.
        #expect(try cap(.weekly, "100").isLooser(cap(.monthly, "400")))
        // Monthly 1000 to weekly 150 allows at most 900 in a month and 150 in a week.
        #expect(try !cap(.monthly, "1000").isLooser(cap(.weekly, "150")))
        #expect(try !cap(.weekly, "100").isLooser(cap(.weekly, "80")))
    }

    @Test("Refunds of one purchase never add up to more than the purchase")
    func refundCap() throws {
        let (book, events) = try fixture.book([.init(amount: "30.00", day: fixture.day(10, 1))])
        let expense = try #require(book.events.first { $0.id == events[0] })
        let read = try fixture.entry.read(book)
        let stamp = (fixture.entry.device, fixture.entry.instant)
        let first = try NativePurchaseRefund.prepare(
            of: expense, amount: fixture.money("20.00"), on: fixture.day(10, 2), read: read, stamp: stamp)
        let after = try book.applying(first, at: fixture.entry.instant).book
        guard case .event(let refund)? = first.operations.first else { Issue.record("no refund event"); return }
        let left = try NativePurchaseRefund.remaining(of: expense, earlier: [refund.id], in: after)
        #expect(left == (try fixture.money("10.00")))
        #expect(throws: DomainValidationError.self) {
            try NativePurchaseRefund.prepare(
                of: expense, amount: fixture.money("20.00"), on: fixture.day(10, 3), read: fixture.entry.read(after),
                stamp: stamp, earlier: [refund.id])
        }
    }

    @Test("A day with only a refund is not a spending day of a challenge")
    func refundDay() throws {
        let (book, _) = try fixture.book([
            .init(amount: "5.00", day: fixture.day(10, 2), category: fixture.eatingOut, purpose: .refund)
        ])
        let challenge = try NativeSpendingChallenge(
            name: "No eating out", period: .init(start: fixture.day(10, 1), end: fixture.day(10, 7)),
            categories: [fixture.eatingOut.id], allowance: fixture.money("0"))
        let days = try NativeChallenges.days(challenge, ledger: book, captures: [], today: fixture.day(10, 7))
        #expect(days.first { $0.day == (try? fixture.day(10, 2)) }?.state == .avoided)
    }

    @Test("A repeated Wallet trigger across a minute boundary is one draft")
    func walletMinuteBoundary() throws {
        func entry(_ second: Int) throws -> NativeWalletInboxEntry {
            .init(
                amount: "42.80", currency: "EUR", merchant: "Cafe Lumen", card: "Source",
                capturedAt: try fixture.berlin(10, 14, 12, 0).addingTimeInterval(TimeInterval(second)),
                timeZoneIdentifier: "Europe/Berlin")
        }
        var purchases = NativePurchaseBook()
        #expect(NativeWalletInbox.merge([try entry(59), try entry(61)], into: &purchases) == 1)
        #expect(NativeWalletInbox.merge([try entry(200)], into: &purchases) == 1)
    }

    @Test("A small purchase with two parts counts once")
    func smallPerRecord() throws {
        let (book, events) = try fixture.book([.init(amount: "3.00", day: fixture.day(10, 20))])
        var ledger = book
        let event = try #require(book.events.first { $0.id == events[0] })
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.entry.instant)
        let second = try EventComponent(metadata: metadata, purpose: .expense, amount: fixture.money("2.00"))
        let move = try AccountMovement(
            metadata: metadata, component: .init(spaceID: fixture.space, id: second.id),
            unit: fixture.entry.sourceUnit, amount: fixture.money("-2.00"))
        let both = try LedgerEvent(
            id: event.id, metadata: event.metadata, dates: event.dates,
            content: .init(
                components: event.components + [second], movements: event.movements + [move],
                classifications: event.content.classifications))
        let target = LedgerEntityReference.event(.init(spaceID: fixture.space, id: event.id))
        let expected = ExpectedLedgerRevision(target: target, revision: event.metadata.revision)
        let edit = try LedgerCommand(
            identity: .init(payloadDigest: "two-parts", expectedRevisions: [expected]),
            operations: [.event(both)], authorDeviceID: fixture.entry.device)
        ledger = try ledger.applying(edit, at: fixture.entry.instant).book
        let line = try NativePurchasePatterns.small(
            ledger: ledger, threshold: fixture.money("10.00"), today: fixture.day(10, 31))
        #expect(line.count == 1)
        #expect(line.total == (try fixture.money("5.00")))
    }

    @Test("The not-worth-it percent rounds half up, as the calculation rules state")
    func percentHalfUp() {
        func group(_ bad: Int, of answered: Int) -> NativePatternGroup {
            .init(key: .noTime, answered: answered, notWorthIt: bad, records: [])
        }
        #expect(group(1, of: 8).percent == 13)  // 12.5
        #expect(group(3, of: 8).percent == 38)  // 37.5
        #expect(group(4, of: 6).percent == 67)
    }
}
