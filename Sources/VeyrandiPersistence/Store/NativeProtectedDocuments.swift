public import Foundation
import Synchronization
public import VeyrandiApplication
import VeyrandiCore

public struct NativeProtectedDocuments: NativePrivateDocuments {
    private static let writes = Mutex<Void>(())

    public init() {}

    public var support: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
    }

    public func read<Value: Decodable>(_ type: Value.Type, at url: URL) throws -> Value? {
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch CocoaError.fileReadNoSuchFile {
            return nil
        }
        return try JSONDecoder().decode(type, from: data)
    }

    public func replace<Value: Codable & Equatable>(_ value: Value, expecting prior: Value?, at url: URL) throws {
        try Self.writes.withLock { _ in
            guard try read(Value.self, at: url) == prior else { throw DomainValidationError.conflict }
            try write(value, to: url)
        }
    }

    public func write<Value: Encodable>(_ value: Value, to url: URL) throws {
        var folder = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var attributes = URLResourceValues()
        attributes.isExcludedFromBackup = true
        try folder.setResourceValues(attributes)
        try JSONEncoder().encode(value).write(to: url, options: [.atomic, .completeFileProtection])
    }
}
