public import Foundation

public struct ChatGPTPlanAccount: Sendable {
    public let handle: UUID
    public let label: String
    public let permitsUsage: Bool

    public init(handle: UUID, label: String, permitsUsage: Bool) {
        self.handle = handle
        self.label = label
        self.permitsUsage = permitsUsage
    }
}

public protocol ChatGPTPlanConnecting: Sendable {
    func authorize(switchAccount: Bool, open: @escaping @MainActor @Sendable (URL) -> Void) async throws
        -> ChatGPTPlanAccount
    func account() async throws -> ChatGPTPlanAccount?
    func disconnect() async throws -> Bool
}
