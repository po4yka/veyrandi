public import Foundation

public struct NativeWalletChannelStatus: Hashable, Sendable {
    public let lastPayment: Date?
    public let waiting: Int

    public init(captures: [NativeWalletCapture]) {
        lastPayment = captures.map(\.capturedAt).max()
        waiting = captures.count { $0.state == .pending }
    }
}
