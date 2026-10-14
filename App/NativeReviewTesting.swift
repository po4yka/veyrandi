#if DEBUG
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPersistence

    /// A restricted native test uses the real initial store and a real read-only store after setup.
    /// Normal composition cannot select this boundary without a validated isolated test namespace.
    actor NativeReviewTestingRepository: LedgerRepository {
        let writable: SwiftDataLedgerRepository
        let url: URL
        let spaceID: SpaceID
        let owner: LocalIdentity
        private var didSetup = false

        init(writable: SwiftDataLedgerRepository, url: URL, spaceID: SpaceID, owner: LocalIdentity) {
            self.writable = writable; self.url = url; self.spaceID = spaceID; self.owner = owner
        }

        func read(spaceID: SpaceID) async throws -> FinancialEngineRead {
            try await writable.read(spaceID: spaceID)
        }

        func commit(
            _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
        ) async throws -> LedgerCommitAcceptance {
            if didSetup {
                let readOnly = try SwiftDataLedgerRepository(
                    storeURL: url, spaceID: spaceID, localOwner: owner, storageAllowsSave: false)
                return try await readOnly.commit(command, expectedBasis: expectedBasis, at: instant)
            }
            let result = try await writable.commit(command, expectedBasis: expectedBasis, at: instant)
            didSetup = true
            return result
        }
    }
#endif
