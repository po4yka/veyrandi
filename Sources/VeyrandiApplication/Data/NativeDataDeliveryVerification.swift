public import Foundation

public enum NativeDataDeliveryVerification: Hashable, Sendable {
    case matches, mismatch, unavailable, oversized
}

public protocol NativeDataDeliveryVerifying: Sendable {
    func verify(bytes: Data, atURL url: URL) throws -> NativeDataDeliveryVerification
}
