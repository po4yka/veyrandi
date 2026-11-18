public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

@Model
final class StoredNotificationPreferences {
    @Attribute(.unique) var id: String
    var contents: Data
    init(contents: Data) { id = "daily-logging"; self.contents = contents }
}

/// Current person-owned preference; no ledger or event reminder is created.
public actor SwiftDataNotificationStore: NativeNotificationStore {
    private let container: ModelContainer
    private let gate: LedgerStoreGate
    private let deviceTimeZone: @Sendable () -> TimeZone
    /// A reminder that was never saved takes the time zone of the device, so 20:00 is 20:00 where the person is.
    public init(
        storeURL: URL, storageAllowsSave: Bool = true, deviceTimeZone: @escaping @Sendable () -> TimeZone = { .current }
    ) throws {
        self.deviceTimeZone = deviceTimeZone
        gate = LedgerStoreGate.forStore(storeURL)
        let schema = Schema([StoredNotificationPreferences.self])
        let configuration = ModelConfiguration(
            "NotificationPreferences", schema: schema, url: storeURL, allowsSave: storageAllowsSave,
            cloudKitDatabase: .none)
        container = try ModelContainer(for: schema, configurations: [configuration])
    }

    public func read() async throws -> NativeNotificationPreferences {
        try gate.criticalSection.withLock { _ in try load(context()).value }
    }

    public func save(
        _ proposed: NativeNotificationPreferences, expectedRevision: Revision
    ) async throws -> NativeNotificationPreferences {
        try gate.criticalSection.withLock { _ in
            try Task.checkCancellation()
            let context = context()
            let current = try load(context)
            guard proposed.revision == expectedRevision, current.value.revision == expectedRevision else {
                throw DomainValidationError.conflict
            }
            let accepted = try NativeNotificationPreferences(
                dailyLoggingEnabled: proposed.dailyLoggingEnabled, time: proposed.time,
                timeZoneID: proposed.timeZoneID, language: proposed.language,
                revision: current.value.revision.advanced())
            let wire = NotificationWirePreferences(accepted)
            guard try wire.value() == accepted else { throw LedgerPersistenceError.invalidArchive }
            let bytes = try JSONEncoder().encode(wire)
            if let row = current.row {
                row.contents = bytes
            } else {
                context.insert(StoredNotificationPreferences(contents: bytes))
            }
            do { try Task.checkCancellation(); try context.save() } catch { context.rollback(); throw error }
            return accepted
        }
    }

    private func context() -> ModelContext {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        return context
    }

    private func load(_ context: ModelContext) throws -> (
        value: NativeNotificationPreferences, row: StoredNotificationPreferences?
    ) {
        let rows = try context.fetch(FetchDescriptor<StoredNotificationPreferences>())
        guard rows.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        guard let row = rows.first else { return (try .fresh(timeZoneID: deviceTimeZone().identifier), nil) }
        guard row.id == "daily-logging" else { throw LedgerPersistenceError.invalidArchive }
        return (try JSONDecoder().decode(NotificationWirePreferences.self, from: row.contents).value(), row)
    }
}
