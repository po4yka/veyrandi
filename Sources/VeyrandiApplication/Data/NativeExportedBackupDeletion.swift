public import Foundation

public struct NativeExportedBackupSelection: Hashable, Sendable {
    public let url: URL
    public let checksum: String

    public init(url: URL, checksum: String) {
        self.url = url
        self.checksum = checksum
    }
}

public protocol NativeExportedBackupDeleting: Sendable {
    func select(_ url: URL) async throws -> NativeExportedBackupSelection
    func remove(_ selection: NativeExportedBackupSelection) async throws
}
