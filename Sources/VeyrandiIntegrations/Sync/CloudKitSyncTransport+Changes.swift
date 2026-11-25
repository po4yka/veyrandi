#if canImport(CloudKit)
    import CloudKit
    import VeyrandiApplication

    extension CloudKitSyncTransport {
        static func uploadFailure(codes: [CKError.Code]) -> NativeSyncError? {
            codes.contains(.quotaExceeded) ? .storageFull : nil
        }

        public func subscribeToChanges() async throws {
            let subscription = CKDatabaseSubscription(subscriptionID: "veyrandi-sync-changes")
            let info = CKSubscription.NotificationInfo()
            info.shouldSendContentAvailable = true
            subscription.notificationInfo = info
            _ = try await database.save(subscription)
        }
    }
#endif
