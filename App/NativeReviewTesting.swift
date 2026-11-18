#if DEBUG
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPersistence

    /// A restricted native test uses the real initial store and a real read-only store after setup.
    /// Normal composition cannot select this boundary without a validated isolated test namespace.
    actor NativeReviewTestingExecutor: NativeReviewedCommandExecutor {
        let writable: SwiftDataLedgerRepository
        let reviews: SwiftDataLedgerCommandReviewStore
        let url: URL
        let spaceID: SpaceID
        let owner: LocalIdentity

        init(
            writable: SwiftDataLedgerRepository, reviews: SwiftDataLedgerCommandReviewStore, url: URL,
            spaceID: SpaceID, owner: LocalIdentity
        ) {
            self.writable = writable; self.reviews = reviews; self.url = url; self.spaceID = spaceID; self.owner = owner
        }

        func execute(
            _ review: NativeReviewedLedgerCommand, at instant: Date
        ) async throws -> LedgerCommitAcceptance {
            let source = try await writable.read(spaceID: spaceID)
            if !source.ledger.accounts.isEmpty {
                let readOnly = try SwiftDataLedgerRepository(
                    storeURL: url, spaceID: spaceID, localOwner: owner, storageAllowsSave: false)
                return try await SwiftDataReviewedCommandExecutor(ledger: readOnly, reviews: reviews).execute(
                    review, at: instant)
            }
            let result = try await SwiftDataReviewedCommandExecutor(ledger: writable, reviews: reviews).execute(
                review, at: instant)
            return result
        }
        func abandon(
            operationID: UUID, payloadDigest: String, expectedBasis: CalculationReadBasis, at instant: Date
        ) async throws -> NativeReviewedCommandAbandonment {
            try await SwiftDataReviewedCommandExecutor(ledger: writable, reviews: reviews).abandon(
                operationID: operationID, payloadDigest: payloadDigest, expectedBasis: expectedBasis, at: instant)
        }
        func cancelLostReview(
            operationID: UUID, payloadDigest: String, expectedBasis: CalculationReadBasis, at instant: Date
        ) async throws -> NativeReviewedCommandAbandonment {
            try await SwiftDataReviewedCommandExecutor(ledger: writable, reviews: reviews).cancelLostReview(
                operationID: operationID, payloadDigest: payloadDigest, expectedBasis: expectedBasis, at: instant)
        }
    }
#endif
