import Foundation
import VeyrandiCore

struct NativeSyncExchange: Sendable {
    static let batchSize = 100
    static let keyWaitLimit = 3
    static let batchBytes = 1_000_000

    let spaceID: SpaceID
    let services: NativeSyncServices
    let now: @Sendable () -> Date

    func ledger() throws -> any NativeSyncLedger {
        guard let ledger = services.ledger else { throw DomainValidationError.invalidState("sync without a book") }
        return ledger
    }

    func keyRing() async throws -> [Int: NativeSyncKey] {
        guard let key = try await services.keys.key(spaceID: spaceID) else { throw NativeSyncError.missingKey }
        return try await services.keys.epochKeys(spaceID: spaceID).merging([1: key]) { current, _ in current }
    }

    func exchangeRelated(
        ring: [Int: NativeSyncKey], salt: Data?, canWriteBook: Bool, choice: NativeRelatedChoice?
    ) async throws {
        guard let related = services.related else { return }
        guard let account = try await services.transport.accountIdentity() else {
            throw NativeSyncError.accountUnavailable
        }
        try await requireEnabled()
        try await related.exchange(keys: ring, salt: salt, account: account, canWriteBook: canWriteBook, choice: choice)
    }

    func requireEnabled() async throws {
        guard try await services.keys.key(spaceID: spaceID) != nil else { throw NativeSyncError.missingKey }
    }

    func saveWhileEnabled(_ state: NativeSyncState) async throws {
        try await services.state.save(state, spaceID: spaceID)
        guard try await services.keys.key(spaceID: spaceID) != nil else {
            try await services.state.remove(spaceID: spaceID, deletingBook: false)
            throw NativeSyncError.missingKey
        }
    }

}
