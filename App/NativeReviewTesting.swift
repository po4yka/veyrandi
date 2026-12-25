#if DEBUG
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPersistence

    actor NativeReviewTestingExecutor: NativeReviewedCommandExecutor {
        let writable: SwiftDataLedgerRepository
        let reviews: SwiftDataLedgerCommandReviewStore
        let url: URL
        let spaceID: SpaceID
        let owner: LocalIdentity
        private var refusesFirstAccount: Bool
        let failsOnce: Bool
        private var failed: Set<UUID> = []

        init(
            writable: SwiftDataLedgerRepository, reviews: SwiftDataLedgerCommandReviewStore, url: URL,
            spaceID: SpaceID, owner: LocalIdentity, refusesFirstAccount: Bool, failsOnce: Bool
        ) {
            self.refusesFirstAccount = refusesFirstAccount
            self.writable = writable; self.reviews = reviews; self.url = url; self.spaceID = spaceID; self.owner = owner
            self.failsOnce = failsOnce
        }

        func execute(
            _ review: NativeReviewedLedgerCommand, at instant: Date
        ) async throws -> LedgerCommitAcceptance {
            let source = try await writable.read(spaceID: spaceID)
            let first = failed.insert(review.operationID).inserted
            if refusesFirstAccount || (!source.ledger.accounts.isEmpty && (first || !failsOnce)) {
                refusesFirstAccount = false
                let readOnly = try SwiftDataLedgerRepository(
                    storeURL: url, spaceID: spaceID, localOwner: owner, storageAllowsSave: false, clock: Date.init)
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
