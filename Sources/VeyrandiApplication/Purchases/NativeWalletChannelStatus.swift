public import Foundation

/// What the Connections page says about Apple Pay capture: when the last payment came, and how many drafts wait.
public struct NativeWalletChannelStatus: Hashable, Sendable {
    public let lastPayment: Date?
    public let waiting: Int

    public init(captures: [NativeWalletCapture]) {
        lastPayment = captures.map(\.capturedAt).max()
        waiting = captures.count { $0.state == .pending }
    }
}
