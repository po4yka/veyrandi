import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Purchase access evaluation")
struct NativeAccessEvaluationTests {
    private let owner = EntityID<LocalIdentity>()
    private let now = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private var bought: Date { now.addingTimeInterval(-86_400 * 40) }
    private var future: Date { now.addingTimeInterval(86_400) }
    private var past: Date { now.addingTimeInterval(-86_400) }

    private func transaction(
        verification: NativeAccessTransaction.Verification = .verified,
        ownership: NativeAccessTransaction.Ownership = .purchased, purchasedAt: Date? = nil, expiresAt: Date? = nil,
        revokedAt: Date? = nil, renewal: NativeAccessTransaction.Renewal? = nil
    ) -> NativeAccessTransaction {
        NativeAccessTransaction(
            productID: "test.product", verification: verification, ownership: ownership,
            purchasedAt: purchasedAt ?? bought, expiresAt: expiresAt, revokedAt: revokedAt, renewal: renewal)
    }

    private func access(_ transactions: NativeAccessTransaction...) throws -> NativeProductAccess {
        try #require(NativeAccessEvaluation.access(transactions, owner: owner, at: now).first)
    }

    @Test("A transaction that ends before it starts grants nothing and hides no other right")
    func malformed() throws {
        let malformed = transaction(verification: .unverified, purchasedAt: now, expiresAt: past)
        #expect(NativeAccessEvaluation.access([malformed], owner: owner, at: now).isEmpty)
        #expect(try access(malformed, transaction(expiresAt: future, renewal: .subscribed)).isGranted(at: now))
    }

    @Test("A verified current subscription grants until it ends")
    func current() throws {
        let result = try access(transaction(expiresAt: future, renewal: .subscribed))
        #expect(result.status == .active(until: future))
        #expect(result.evidence.state == .current)
        #expect(result.isGranted(at: now))
        #expect(!result.isGranted(at: future))
    }

    @Test("A verified lifetime purchase grants without an end")
    func lifetime() throws {
        let result = try access(transaction())
        #expect(result.status == .active(until: nil))
        #expect(!result.isSubscription)
        #expect(result.isGranted(at: now.addingTimeInterval(86_400 * 3650)))
    }

    @Test("An unverified transaction grants nothing, even when its terms look current")
    func unverified() throws {
        let result = try access(transaction(verification: .unverified, expiresAt: future, renewal: .subscribed))
        #expect(result.status == .unverified)
        #expect(result.evidence.state == .observed)
        #expect(!result.isGranted(at: now))
    }

    @Test("A grace period grants only until the grace period ends")
    func grace() throws {
        let result = try access(transaction(expiresAt: past, renewal: .gracePeriod(until: future)))
        #expect(result.status == .grace(until: future))
        #expect(result.isGranted(at: now))
        #expect(!result.isGranted(at: future))
    }

    @Test("A grace period without an end or past its end grants nothing")
    func graceEnded() throws {
        for end in [nil, past] {
            let result = try access(transaction(expiresAt: past, renewal: .gracePeriod(until: end)))
            #expect(result.status == .billingRetry)
            #expect(!result.isGranted(at: now))
        }
    }

    @Test("Billing retry after the end grants nothing")
    func billingRetry() throws {
        let result = try access(transaction(expiresAt: past, renewal: .billingRetry))
        #expect(result.status == .billingRetry)
        #expect(result.evidence.state == .expired)
        #expect(!result.isGranted(at: now))
    }

    @Test("Expiry grants nothing, also when the Store still says subscribed")
    func expired() throws {
        for renewal: NativeAccessTransaction.Renewal in [.expired, .subscribed] {
            let result = try access(transaction(expiresAt: past, renewal: renewal))
            #expect(result.status == .expired(date: past))
            #expect(result.evidence.state == .expired)
            #expect(!result.isGranted(at: now))
        }
    }

    @Test("A refund of an own purchase revokes it, also before its end")
    func refund() throws {
        let result = try access(transaction(expiresAt: future, revokedAt: past, renewal: .revoked))
        #expect(result.status == .refunded(date: past))
        #expect(result.evidence.state == .revoked)
        #expect(!result.isGranted(at: now))
    }

    @Test("Family Sharing grants like a purchase and ends as a family revocation")
    func family() throws {
        let shared = try access(transaction(ownership: .familyShared, expiresAt: future, renewal: .subscribed))
        #expect(shared.ownership == .familyShared)
        #expect(shared.isGranted(at: now))
        let ended = try access(
            transaction(ownership: .familyShared, expiresAt: future, revokedAt: past, renewal: .revoked))
        #expect(ended.status == .familyEnded(date: past))
        #expect(!ended.isGranted(at: now))
    }

    @Test("A later unverified or refunded transaction does not hide a current right")
    func strongest() throws {
        let current = transaction(expiresAt: future, renewal: .subscribed)
        let later = now.addingTimeInterval(-60)
        #expect(try access(current, transaction(verification: .unverified, purchasedAt: later)).isGranted(at: now))
        #expect(
            try access(transaction(purchasedAt: later, revokedAt: later, renewal: .revoked), current)
                .isGranted(at: now))
    }

    @Test("Without a right the latest verified state shows, and an unverified one does not replace it")
    func strongestWithoutRight() throws {
        let old = transaction(expiresAt: past, renewal: .expired)
        let refunded = transaction(purchasedAt: past, revokedAt: past, renewal: .revoked)
        #expect(try access(old, refunded).status == .refunded(date: past))
        let result = try access(old, transaction(verification: .unverified, purchasedAt: past))
        #expect(result.status == .expired(date: past))
    }

    /// The purchase date is App Store time. A device clock a few seconds behind it still has the purchase.
    @Test func aVerifiedPurchaseDatedAfterTheDeviceClockIsGranted() throws {
        let ahead = now.addingTimeInterval(5)
        let result = try access(transaction(purchasedAt: ahead, expiresAt: future, renewal: .subscribed))
        #expect(result.status == .active(until: future))
        #expect(result.isGranted(at: now))
        let unverified = try access(transaction(verification: .unverified, purchasedAt: ahead, expiresAt: future))
        #expect(!unverified.isGranted(at: now))
        // A transaction that ends before it starts still grants nothing.
        let malformed = transaction(purchasedAt: now.addingTimeInterval(10), expiresAt: ahead, renewal: .subscribed)
        #expect(NativeAccessEvaluation.access([malformed], owner: owner, at: now).isEmpty)
    }
}
