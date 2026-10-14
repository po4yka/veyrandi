import Foundation
import SwiftData
import VeyrandiApplication
import VeyrandiCore

@Model
final class StoredNativeCancelledCommand {
    @Attribute(.unique) var operationID: UUID
    var spaceID: UUID
    var contents: Data
    init(_ value: NativeCancelledLedgerCommand, contents: Data) {
        operationID = value.operationID; spaceID = value.basis.spaceID.rawValue; self.contents = contents
    }
}

/// These synchronous helpers are called only while the ordered ledger/review/cancellation gates are held.
struct NativeCancelledCommandDisk {
    let url: URL
    func lookup(_ identity: UUID, spaceID: SpaceID) throws -> NativeCancelledLedgerCommand? {
        let context = try context(spaceID: spaceID)
        let rows = try context.fetch(
            FetchDescriptor<StoredNativeCancelledCommand>(predicate: #Predicate { $0.operationID == identity }))
        guard rows.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        return try rows.first.map { try decode($0, spaceID: spaceID) }
    }
    func read(spaceID: SpaceID) throws -> [NativeCancelledLedgerCommand] {
        let context = try context(spaceID: spaceID), scope = spaceID.rawValue
        return try context.fetch(
            FetchDescriptor<StoredNativeCancelledCommand>(predicate: #Predicate { $0.spaceID == scope })
        ).map { try decode($0, spaceID: spaceID) }.sorted { $0.operationID.uuidString < $1.operationID.uuidString }
    }
    func retain(
        _ value: NativeCancelledLedgerCommand, observer: (@Sendable (LedgerCommitStage) throws -> Void)?
    ) throws {
        guard try lookup(value.operationID, spaceID: value.basis.spaceID) == nil else {
            throw DomainValidationError.conflict
        }
        let context = try context(spaceID: value.basis.spaceID)
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        let bytes = try encoder.encode(NativeCancelledLedgerCommandWire(value))
        guard bytes.count <= 1024 * 1024 else { throw DomainValidationError.outOfRange("local cancellation receipt") }
        context.insert(StoredNativeCancelledCommand(value, contents: bytes))
        do { try observer?(.beforeSave); try Task.checkCancellation(); try context.save() } catch {
            context.rollback(); throw error
        }
        try observer?(.afterSaveBeforeAcknowledgement)
    }
    private func context(spaceID: SpaceID) throws -> ModelContext {
        try LedgerStoreGate.forStore(url).requireActive(spaceID: spaceID)
        let schema = Schema([StoredNativeCancelledCommand.self])
        let container = try ModelContainer(
            for: schema,
            configurations: [
                ModelConfiguration("NativeCancelledCommands", schema: schema, url: url, cloudKitDatabase: .none)
            ])
        let context = ModelContext(container); context.autosaveEnabled = false; return context
    }
    private func decode(_ row: StoredNativeCancelledCommand, spaceID: SpaceID) throws -> NativeCancelledLedgerCommand {
        guard row.contents.count <= 1024 * 1024 else { throw LedgerPersistenceError.invalidArchive }
        let wire = try JSONDecoder().decode(NativeCancelledLedgerCommandWire.self, from: row.contents)
        let encoder = JSONEncoder(); encoder.outputFormatting = [.sortedKeys]
        let value = try wire.value()
        guard try encoder.encode(wire) == row.contents, value.operationID == row.operationID,
            value.basis.spaceID.rawValue == row.spaceID, value.basis.spaceID == spaceID
        else { throw LedgerPersistenceError.invalidArchive }
        return value
    }
}
