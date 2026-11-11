#if canImport(CloudKit)
    import CloudKit
    public import VeyrandiApplication

    extension CloudKitSyncTransport {
        /// A record that iCloud refused for lack of space makes the whole upload a storage-full state: the waiting
        /// changes stay on this device. Nil when no record failed for that reason.
        static func uploadFailure(codes: [CKError.Code]) -> NativeSyncError? {
            codes.contains(.quotaExceeded) ? .storageFull : nil
        }

        /// One subscription for the whole private database. The push has no alert and no content, only the hint
        /// that a zone changed; the app then fetches and decrypts on the device.
        public func subscribeToChanges() async throws {
            let subscription = CKDatabaseSubscription(subscriptionID: "veyrandi-sync-changes")
            let info = CKSubscription.NotificationInfo()
            info.shouldSendContentAvailable = true
            subscription.notificationInfo = info
            _ = try await database.save(subscription)
        }
    }
#endif
