import Foundation
import SwiftData
import VeyrandiApplication

@Model
final class StoredSyncRow {
    @Attribute(.unique) var key: String
    var contents: Data
    init(key: String, contents: Data) { self.key = key; self.contents = contents }
}

struct NativeSyncRows {
    private let context: ModelContext

    init(url: URL) throws {
        let schema = Schema([StoredSyncRow.self])
        let configuration = ModelConfiguration("SyncState", schema: schema, url: url, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        context = ModelContext(container)
        context.autosaveEnabled = false
    }

    func markers() throws -> Retired {
        let prefix = "retired/"
        let rows = try context.fetch(
            FetchDescriptor<StoredSyncRow>(predicate: #Predicate { $0.key.starts(with: prefix) }))
        var retired = Retired()
        for row in rows { try Self.insertMarker(row.key, into: &retired) }
        return retired
    }

    func load() throws -> SyncFile {
        let rows = try context.fetch(FetchDescriptor<StoredSyncRow>(sortBy: [SortDescriptor(\.key)]))
        let decoder = JSONDecoder()
        var file = SyncFile()
        if let header = rows.first(where: { $0.key == "header" }) {
            file.state = try decoder.decode(NativeSyncStateWire.self, from: header.contents)
        }
        for row in rows where row.key != "header" {
            if row.key.hasPrefix("retired/") {
                try Self.insertMarker(row.key, into: &file.retired)
                continue
            }
            try Self.readStateRow(row, decoder: decoder, file: &file)
        }
        return file
    }

    private static func readStateRow(_ row: StoredSyncRow, decoder: JSONDecoder, file: inout SyncFile) throws {
        guard file.state != nil, let slash = row.key.firstIndex(of: "/") else {
            throw LedgerPersistenceError.invalidArchive
        }
        let kind = row.key[..<slash]
        switch kind {
        case "held":
            file.state?.held.append(try decoder.decode(NativeSyncStateWire.Command.self, from: row.contents))
        case "conflict":
            file.state?.conflicts.append(try decoder.decode(NativeSyncStateWire.Conflict.self, from: row.contents))
        default:
            guard let id = UUID(uuidString: String(row.key.suffix(from: row.key.index(after: slash)))) else {
                throw LedgerPersistenceError.invalidArchive
            }
            switch kind {
            case "uploaded": file.state?.uploaded.append(id)
            case "received": file.state?.received.append(id)
            case "unreadable": file.state?.unreadable.append(id)
            case "dismissed": file.state?.dismissed.append(id)
            default: throw LedgerPersistenceError.invalidArchive
            }
        }
    }

    func save(_ file: SyncFile) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        var desired: [String: Data] = [:]
        func add(_ ids: some Sequence<UUID>, prefix: String) {
            for id in ids { desired[prefix + "/" + id.uuidString] = Data() }
        }
        add(file.retired.events, prefix: "retired/event")
        add(file.retired.operations, prefix: "retired/operation")
        if var header = file.state {
            add(header.uploaded, prefix: "uploaded")
            add(header.received, prefix: "received")
            add(header.unreadable, prefix: "unreadable")
            add(header.dismissed, prefix: "dismissed")
            for (index, command) in header.held.enumerated() {
                desired[String(format: "held/%020ld", index)] = try encoder.encode(command)
            }
            for (index, conflict) in header.conflicts.enumerated() {
                desired[String(format: "conflict/%020ld", index)] = try encoder.encode(conflict)
            }
            header.uploaded = []; header.received = []; header.unreadable = []; header.dismissed = []
            header.held = []; header.conflicts = []
            desired["header"] = try encoder.encode(header)
        }
        for row in try context.fetch(FetchDescriptor<StoredSyncRow>()) {
            if let value = desired.removeValue(forKey: row.key) {
                if value != row.contents { row.contents = value }
            } else {
                context.delete(row)
            }
        }
        for (key, value) in desired { context.insert(StoredSyncRow(key: key, contents: value)) }
        if context.hasChanges { try context.save() }
    }

    private static func insertMarker(_ key: String, into retired: inout Retired) throws {
        let fields = key.split(separator: "/")
        guard fields.count == 3, let id = UUID(uuidString: String(fields[2])) else {
            throw LedgerPersistenceError.invalidArchive
        }
        switch fields[1] {
        case "event": retired.events.insert(id)
        case "operation": retired.operations.insert(id)
        default: throw LedgerPersistenceError.invalidArchive
        }
    }
}
