public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

/// The access record of each book in one small file. Every write check reads it again, so all stores of a book see
/// one current role without shared state.
public struct NativeSpaceAccessDisk: NativeSpaceAccessStore {
    private let directory: URL

    public init(root: URL) {
        directory = root.appending(path: "space-access", directoryHint: .isDirectory)
    }

    public func read(spaceID: SpaceID) throws -> NativeSpaceAccessRecord? {
        let url = file(spaceID)
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return try decoder.decode(NativeSpaceAccessRecord.self, from: Data(contentsOf: url))
    }

    public func save(_ record: NativeSpaceAccessRecord) throws {
        try FileManager.default.createDirectory(
            at: directory, withIntermediateDirectories: true,
            attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        try encoder.encode(record).write(
            to: file(record.spaceID), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    public func remove(spaceID: SpaceID) throws {
        let url = file(spaceID)
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        try FileManager.default.removeItem(at: url)
    }

    private func file(_ spaceID: SpaceID) -> URL {
        directory.appending(path: spaceID.rawValue.uuidString + ".json")
    }
}
