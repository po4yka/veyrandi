public import Foundation
public import VeyrandiCore

/// The product IDs that the app offers. No product has an approved ID, price or capability, so a release build offers
/// nothing and gates nothing until the owner decides them and App Store Connect holds them.
public struct NativeAccessCatalog: Hashable, Sendable {
    public let productIDs: [String]

    public init(productIDs: [String]) { self.productIDs = productIDs }

    public static let release = NativeAccessCatalog(productIDs: [])
}

/// One product in the words of the App Store. The Store formats the price and the periods for the storefront of the
/// buyer, so this type holds its text and no amount.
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

/// What the App Store reported about one transaction. The verification result stays on the value so that only the
/// evaluation can turn it into a right.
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
    /// Empty for a product that is not an auto-renewable subscription.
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
    /// A family organizer stopped sharing, or left the family.
    case familyEnded(date: Date)
    case unverified
}

/// The access that one product gives now. Book membership, balances and local data are not part of it: losing access
/// removes nothing and a restored purchase returns no book.
public struct NativeProductAccess: Hashable, Identifiable, Sendable {
    public var id: String { evidence.productID }
    public let status: NativeAccessStatus
    public let ownership: NativeAccessTransaction.Ownership
    public let isSubscription: Bool
    public let evidence: EntitlementEvidence

    public func isGranted(at instant: Date) -> Bool {
        (try? evidence.requireCurrent(at: instant)) != nil
    }
}

public enum NativeAccessEvaluation {
    /// One result for each product, the strongest first: a transaction that grants access, then a verified one, then
    /// the latest. An unverified or refunded transaction therefore cannot hide a separate current right. A transaction
    /// that Core rejects, such as one that ends before it starts, grants nothing and hides nothing.
    public static func access(
        _ transactions: [NativeAccessTransaction], owner: EntityID<LocalIdentity>, at instant: Date
    ) -> [NativeProductAccess] {
        var best: [String: (access: NativeProductAccess, purchasedAt: Date)] = [:]
        for transaction in transactions {
            guard let access = try? evaluate(transaction, owner: owner, at: instant) else { continue }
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
        // The App Store sets the purchase date. A device clock that is behind it must not hold back a verified
        // purchase, so the right starts no later than the check.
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
