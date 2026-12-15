import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

extension MacLedger {
    private static var partLimit: Int? {
        #if DEBUG
            ProcessInfo.processInfo.environment["VEYRANDI_MAC_TEST_PART_LIMIT"].flatMap { Int($0) }
        #else
            nil
        #endif
    }

    func approve(_ content: NativeHistoryContent, decision: NativeHistoryDecision) async throws {
        guard !changingBook, !reviewUnavailable, let repository, let store, let space = read?.ledger.spaceID,
            content.header.book == space.rawValue
        else { throw DomainValidationError.conflict }
        var approved = decision
        approved.resolvedAt = Date()
        let imports = MacAgentFiles.imports(root: store.root)
        try await changingImport {
            try await imports.approve(
                content.header.id, decision: approved, repository: repository, device: store.deviceID)
            try await imports.add(content.header.id, repository: repository, limit: Self.partLimit)
        }
    }

    func add(_ content: NativeHistoryContent) async throws {
        guard !changingBook, !reviewUnavailable, let repository, let root = store?.root,
            content.header.book == read?.ledger.spaceID.rawValue
        else { throw DomainValidationError.conflict }
        try await changingImport {
            try await MacAgentFiles.imports(root: root).add(content.header.id, repository: repository)
        }
    }

    func remove(_ content: NativeHistoryContent) async throws {
        guard !changingBook, !reviewUnavailable, let repository, let store,
            content.header.book == read?.ledger.spaceID.rawValue
        else { throw DomainValidationError.conflict }
        try await changingImport {
            try await MacAgentFiles.imports(root: store.root).remove(
                content.header.id, repository: repository, device: store.deviceID, at: Date())
        }
    }

}
