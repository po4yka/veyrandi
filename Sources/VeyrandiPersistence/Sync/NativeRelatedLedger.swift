import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeRelatedLedger: Sendable {
    let store: URL
    let ledger: SwiftDataLedgerRepository?

    func withBook<Result: Sendable>(
        _ space: SpaceID, _ work: (LedgerBook?) throws -> Result
    ) throws -> Result {
        guard let ledger else {
            return try LedgerStoreGate.forStore(store).criticalSection.withLock { _ in try work(nil) }
        }
        return try LedgerStoreGate.withOrderedStores([store, ledger.storeURL]) {
            let read = try ledger.readLocked(spaceID: space)
            return try work(read.ledger)
        }
    }
}
