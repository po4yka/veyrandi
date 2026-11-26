public import Foundation
public import VeyrandiApplication

public actor NativeExportedBackupDisk: NativeExportedBackupDeleting {
    public init() {}

    public func select(_ url: URL) throws -> NativeExportedBackupSelection {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        var error: NSError?
        var selected: Result<NativeExportedBackupSelection, any Error>?
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &error) { file in
            selected = Result { try .init(url: url, checksum: Self.checksum(file)) }
        }
        if let error { throw error }
        guard let selected else { throw CocoaError(.fileReadUnknown) }
        return try selected.get()
    }

    public func remove(_ selection: NativeExportedBackupSelection) throws {
        let access = selection.url.startAccessingSecurityScopedResource()
        defer { if access { selection.url.stopAccessingSecurityScopedResource() } }
        var error: NSError?
        var removed: Result<Void, any Error>?
        NSFileCoordinator().coordinate(writingItemAt: selection.url, options: .forDeleting, error: &error) { file in
            removed = Result {
                guard try Self.checksum(file) == selection.checksum else {
                    throw NativeBackupProtectionError.invalidEnvelope
                }
                try FileManager.default.removeItem(at: file)
            }
        }
        if let error { throw error }
        guard let removed else { throw CocoaError(.fileWriteUnknown) }
        try removed.get()
    }

    private static func checksum(_ url: URL) throws -> String {
        let values = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
        guard values.isRegularFile == true, values.isSymbolicLink == false else {
            throw NativeBackupProtectionError.invalidEnvelope
        }
        let bytes = try NativeLocalBackupFileReader().read(atURL: url)
        try CryptoKitNativeBackupProtection.requireBackupEnvelope(bytes)
        return NativeAttachmentContent.checksum(bytes)
    }
}
