public enum NativeAccessPurchaseOutcome: Hashable, Sendable {
    case completed(NativeAccessTransaction)
    case pending
    case cancelled
}

public protocol NativeAccessStore: Sendable {
    func offers(productIDs: [String]) async throws -> [NativeAccessOffer]
    func transactions(productIDs: [String]) async throws -> [NativeAccessTransaction]
    func purchase(productID: String) async throws -> NativeAccessPurchaseOutcome
    func restore() async throws
    func changes() -> AsyncStream<Void>
}
