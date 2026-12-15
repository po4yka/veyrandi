public import Foundation
public import VeyrandiApplication

struct NativePersonalGrantFiles: NativePersonalGrants {
    let url: URL
    let seal: NativeAutomationSeal?

    private var locked: NativeAgentLockedAccess { .init(folder: url.deletingLastPathComponent()) }

    func read() throws -> [NativePersonalAPIGrant] {
        guard FileManager.default.fileExists(atPath: url.deletingLastPathComponent().path) else { return [] }
        return try coordinated { try stored(at: $0) }
    }

    private func stored(at file: URL) throws -> [NativePersonalAPIGrant] {
        let bytes: Data
        do { bytes = try Data(contentsOf: file) } catch CocoaError.fileReadNoSuchFile { return [] }
        return try JSONDecoder().decode(
            [NativePersonalAPIGrant].self, from: seal?.openLatest(as: Self.purpose) { bytes } ?? bytes)
    }

    func recordUse(_ id: UUID, at instant: Date) throws {
        let file = usage(id)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try locked.write(Data(instant.ISO8601Format().utf8), to: file)
        try exclude(file)
    }

    func lastUse(_ id: UUID) -> Date? {
        let text: String
        do {
            text = try String(contentsOf: usage(id), encoding: .utf8)
        } catch CocoaError.fileReadNoSuchFile {
            return nil
        } catch {
            NativeFailureLog.record("personal API last use read", error)
            return nil
        }
        do {
            return try Date(text, strategy: .iso8601)
        } catch {
            NativeFailureLog.record("personal API last use parse", error)
            return nil
        }
    }

    private func usage(_ id: UUID) -> URL {
        url.deletingLastPathComponent().appending(path: "Usage").appending(path: id.uuidString)
    }

    private func exclude(_ file: URL) throws {
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var target = file
        try target.setResourceValues(values)
    }

    func change(
        replacingUnreadable: Bool, _ edit: ([NativePersonalAPIGrant]) -> [NativePersonalAPIGrant]
    ) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try coordinated { file in
            let grants: [NativePersonalAPIGrant]
            do { grants = try stored(at: file) } catch NativeAutomationSealError.invalid where replacingUnreadable {
                grants = []
            }
            let payload = try JSONEncoder().encode(edit(grants))
            let save = { (bytes: Data) in try locked.write(bytes, to: file) }
            if let seal { try seal.replace(payload, as: Self.purpose, write: save) } else { try save(payload) }
            try exclude(file)
        }
    }

    private func coordinated<Value>(_ body: (URL) throws -> Value) throws -> Value {
        var coordinationError: NSError?
        var outcome: Result<Value, any Error>?
        NSFileCoordinator().coordinate(writingItemAt: url, options: .forMerging, error: &coordinationError) { file in
            outcome = Result { try body(file) }
        }
        if let coordinationError { throw coordinationError }
        guard let outcome else { throw CocoaError(.fileWriteUnknown) }
        return try outcome.get()
    }

    private static let purpose = "grants"
}

extension NativePersonalAPIStore {
    public init(url: URL, seal: NativeAutomationSeal? = nil) {
        self.init(storage: NativePersonalGrantFiles(url: url, seal: seal))
    }

    public static func standard(seal: NativeAutomationSeal) -> NativePersonalAPIStore? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first.map {
            NativePersonalAPIStore(
                url: $0.appending(path: "Automation").appending(path: "api-grants.json"), seal: seal)
        }
    }
}
