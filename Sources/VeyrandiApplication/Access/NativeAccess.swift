public import Foundation
public import VeyrandiCore

public struct NativeAccessCatalog: Hashable, Sendable {
    public let productIDs: [String]

    public init(productIDs: [String]) { self.productIDs = productIDs }

    public static let release = NativeAccessCatalog(productIDs: [])
}

public struct NativeAccessOffer: Hashable, Identifiable, Sendable {
    public let id: String
    public let name: String
    public let displayPrice: String
    public let period: String?
    public let renews: Bool
    public let trial: String?
    public let isFamilyShareable: Bool

    public init(
        id: String, name: String, displayPrice: String, period: String?, renews: Bool, trial: String?,
        isFamilyShareable: Bool
    ) {
        self.id = id
        self.name = name
        self.displayPrice = displayPrice
        self.period = period
        self.renews = renews
        self.trial = trial
        self.isFamilyShareable = isFamilyShareable
    }
}

public struct NativeAccessTransaction: Hashable, Sendable {
    public enum Verification: Hashable, Sendable { case verified, unverified }
    public enum Ownership: Hashable, Sendable { case purchased, familyShared }
    public enum Renewal: Hashable, Sendable {
        case subscribed, gracePeriod(until: Date?), billingRetry, expired, revoked
    }

    public let productID: String
    public let verification: Verification
    public let ownership: Ownership
    public let purchasedAt: Date
    public let expiresAt: Date?
    public let revokedAt: Date?
    public let renewal: Renewal?

    public init(
        productID: String, verification: Verification, ownership: Ownership, purchasedAt: Date,
        expiresAt: Date? = nil, revokedAt: Date? = nil, renewal: Renewal? = nil
    ) {
        self.productID = productID
        self.verification = verification
        self.ownership = ownership
        self.purchasedAt = purchasedAt
        self.expiresAt = expiresAt
        self.revokedAt = revokedAt
        self.renewal = renewal
    }
}

public enum NativeAccessStatus: Hashable, Sendable {
    case active(until: Date?)
    case grace(until: Date)
    case billingRetry
    case expired(date: Date?)
    case refunded(date: Date)
    case familyEnded(date: Date)
    case unverified
}

public struct NativeProductAccess: Hashable, Identifiable, Sendable {
    public var id: String { evidence.productID }
    public let status: NativeAccessStatus
    public let ownership: NativeAccessTransaction.Ownership
    public let isSubscription: Bool
    public let evidence: EntitlementEvidence

    public func isGranted(at instant: Date) -> Bool {
        do {
            try evidence.requireCurrent(at: instant)
            return true
        } catch {
            return false
        }
    }
}

public enum NativeAccessEvaluation {
    public static func access(
        _ transactions: [NativeAccessTransaction], owner: EntityID<LocalIdentity>, at instant: Date
    ) -> [NativeProductAccess] {
        var best: [String: (access: NativeProductAccess, purchasedAt: Date)] = [:]
        for transaction in transactions {
            let access: NativeProductAccess
            do {
                access = try evaluate(transaction, owner: owner, at: instant)
            } catch {
                NativeFailureLog.record("Access transaction evaluation", error)
                continue
            }
            let current = best[transaction.productID]
            if current.map({ isStronger((access, transaction.purchasedAt), than: $0, at: instant) }) ?? true {
                best[transaction.productID] = (access, transaction.purchasedAt)
            }
        }
        return best.values.map(\.access).sorted { $0.id < $1.id }
    }

    private static func isStronger(
        _ candidate: (access: NativeProductAccess, purchasedAt: Date),
        than other: (access: NativeProductAccess, purchasedAt: Date), at instant: Date
    ) -> Bool {
        func rank(_ access: NativeProductAccess) -> Int {
            access.isGranted(at: instant) ? 2 : access.status == .unverified ? 0 : 1
        }
        let (left, right) = (rank(candidate.access), rank(other.access))
        return left == right ? candidate.purchasedAt > other.purchasedAt : left > right
    }

    private static func evaluate(
        _ transaction: NativeAccessTransaction, owner: EntityID<LocalIdentity>, at instant: Date
    ) throws -> NativeProductAccess {
        let (status, state, validUntil) = classify(transaction, at: instant)
        _ = try GrantValidity(issuedAt: transaction.purchasedAt, expiresAt: validUntil)
        let validity = try GrantValidity(issuedAt: min(transaction.purchasedAt, instant), expiresAt: validUntil)
        return NativeProductAccess(
            status: status, ownership: transaction.ownership, isSubscription: transaction.renewal != nil,
            evidence: try EntitlementEvidence(
                owner: owner, productID: transaction.productID, validity: validity, state: state))
    }

    private static func classify(
        _ transaction: NativeAccessTransaction, at instant: Date
    ) -> (NativeAccessStatus, EntitlementState, Date?) {
        let end = transaction.expiresAt
        guard transaction.verification == .verified else { return (.unverified, .observed, end) }
        if let revokedAt = transaction.revokedAt {
            let status: NativeAccessStatus =
                transaction.ownership == .familyShared ? .familyEnded(date: revokedAt) : .refunded(date: revokedAt)
            return (status, .revoked, end)
        }
        switch transaction.renewal {
        case .gracePeriod(let until):
            if let until, until > instant { return (.grace(until: until), .current, until) }
            return (.billingRetry, .expired, end)
        case .billingRetry: return (.billingRetry, .expired, end)
        case .expired: return (.expired(date: end), .expired, end)
        case .revoked: return (.expired(date: end), .revoked, end)
        case .subscribed, nil:
            if let end, end <= instant { return (.expired(date: end), .expired, end) }
            return (.active(until: end), .current, end)
        }
    }
}
