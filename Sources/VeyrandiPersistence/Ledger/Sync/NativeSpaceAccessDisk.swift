public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

public struct NativeSpaceAccessDisk: NativeSpaceAccessStore {
    private let directory: URL

    public init(root: URL) {
        directory = root.appending(path: "space-access", directoryHint: .isDirectory)
    }

    public func read(spaceID: SpaceID) throws -> NativeSpaceAccessRecord? {
        let url = file(spaceID)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        do {
            return try decoder.decode(NativeSpaceAccessRecord.self, from: Data(contentsOf: url))
        } catch CocoaError.fileReadNoSuchFile {
            return nil
        }
    }

    public func save(_ record: NativeSpaceAccessRecord) throws {
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        let url = file(record.spaceID)
        try LedgerStoreGate.withOrderedStores([url]) {
            try encoder.encode(record).write(
                to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
    }

    public func remove(spaceID: SpaceID) throws {
        let url = file(spaceID)
        try LedgerStoreGate.withOrderedStores([url]) {
            guard FileManager.default.fileExists(atPath: url.path) else { return }
            try FileManager.default.removeItem(at: url)
        }
    }

    func file(_ spaceID: SpaceID) -> URL {
        directory.appending(path: spaceID.rawValue.uuidString + ".json")
    }
}
