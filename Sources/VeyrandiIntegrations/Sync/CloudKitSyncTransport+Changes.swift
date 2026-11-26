#if canImport(CloudKit)
    import CloudKit
    import VeyrandiApplication

    extension CloudKitSyncTransport {
        static func uploadFailure(codes: [CKError.Code]) -> NativeSyncError? {
            codes.contains(.quotaExceeded) ? .storageFull : nil
        }

        public func subscribeToChanges() async throws {
            let container = container
            try await Self.registerSubscriptions { scope, subscription in
                _ = try await container.database(with: scope).save(subscription)
            }
        }

        static func registerSubscriptions(
            saving save: (CKDatabase.Scope, CKDatabaseSubscription) async throws -> Void
        ) async throws {
            var failure: (any Error)?
            for (scope, id) in [
                (CKDatabase.Scope.private, "veyrandi-sync-changes"), (.shared, "veyrandi-shared-changes"),
            ] {
                try Task.checkCancellation()
                let subscription = CKDatabaseSubscription(subscriptionID: id)
                let info = CKSubscription.NotificationInfo()
                info.shouldSendContentAvailable = true
                subscription.notificationInfo = info
                do {
                    try await save(scope, subscription)
                } catch {
                    failure = error
                }
            }
            if let failure { throw failure }
        }
    }
#endif
