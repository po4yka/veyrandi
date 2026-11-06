public import Foundation

public enum NativeAccessPurchaseOutcome: Hashable, Sendable {
    /// The Store returned a transaction. Its verification decides whether it grants access.
    case completed(NativeAccessTransaction)
    /// Ask to Buy or a payment problem delays the result; a later transaction update carries it.
    case pending
    case cancelled
}

/// The App Store boundary. StoreKit owns the purchase history, so the app keeps no local copy of a purchase right.
public protocol NativeAccessStore: Sendable {
    func offers(productIDs: [String]) async throws -> [NativeAccessOffer]
    /// The latest transaction and each current entitlement of the products, also expired or refunded ones.
    func transactions(productIDs: [String]) async throws -> [NativeAccessTransaction]
    func purchase(productID: String) async throws -> NativeAccessPurchaseOutcome
    /// Asks the App Store to synchronize. Only a person's action may call it, because it can ask them to sign in.
    func restore() async throws
    /// Yields after each transaction update, also while no page is open.
    func changes() -> AsyncStream<Void>
}
