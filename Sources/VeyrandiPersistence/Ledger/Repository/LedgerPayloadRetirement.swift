import Foundation
import VeyrandiCore

actor LedgerPayloadRetirement {
    private let attachmentsURL: URL?
    private let sync: NativeSyncStateDisk?
    private var cleanedEvents: Set<EntityID<LedgerEvent>> = []
    private var cleanedOperations: Set<UUID> = []

    init?(attachmentsURL: URL?, syncRoot: URL?) {
        guard attachmentsURL != nil || syncRoot != nil else { return nil }
        self.attachmentsURL = attachmentsURL
        sync = syncRoot.map(NativeSyncStateDisk.init(root:))
    }

    func retire(in book: LedgerBook) async throws {
        let removed = book.execution.purgedEventIDs
        guard !removed.isEmpty else { return }
        let pending = removed.subtracting(cleanedEvents)
        if let attachmentsURL, !pending.isEmpty {
            let database = try AttachmentDatabase(storeURL: attachmentsURL, spaceID: book.spaceID)
            try database.retireEvents(pending)
        }
        let operations = book.execution.purgedOperationIDs
        if let sync, !pending.isEmpty || !operations.isSubset(of: cleanedOperations) {
            try await sync.retirePayloads(in: book)
            cleanedOperations.formUnion(operations)
        }
        cleanedEvents.formUnion(pending)
    }
}
