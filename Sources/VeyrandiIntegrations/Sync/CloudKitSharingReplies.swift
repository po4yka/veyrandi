#if canImport(CloudKit)
    import CloudKit
    public import Foundation
    public import VeyrandiApplication
    public import VeyrandiCore

    extension CloudKitSharingAuthority {
        static let replyType = "ShareReply"
        private static let replyKey = "sealedKey"

        static func replyZone(of book: CKRecordZone.ID) -> CKRecordZone.ID {
            .init(zoneName: "replies-" + book.zoneName, ownerName: book.ownerName)
        }

        static func replyIDs(
            _ invitationID: UUID, in zone: CKRecordZone.ID
        ) -> (root: CKRecord.ID, share: CKRecord.ID) {
            (
                .init(recordName: invitationID.uuidString, zoneID: zone),
                .init(recordName: "share-" + invitationID.uuidString, zoneID: zone)
            )
        }

        static func reply(_ record: CKRecord) -> NativeShareReply? {
            guard record.recordType == replyType, let id = UUID(uuidString: record.recordID.recordName) else {
                return nil
            }
            return .init(
                invitationID: id, sealedKey: record[replyKey] as? Data, savedAt: record.modificationDate)
        }

        static func deleteReplies(in database: CKDatabase, of book: CKRecordZone.ID) async throws {
            let zone = replyZone(of: book)
            do {
                let results = try await database.modifyRecordZones(saving: [], deleting: [zone]).deleteResults
                guard let result = results[zone] else { throw NativeSyncError.transport }
                _ = try result.get()
            } catch  where CloudKitSyncTransport.isAbsent(error) {
                return
            }
        }

        public func isCurrentCopy(salt: Data, spaceID: SpaceID) async throws -> Bool {
            try await mapped {
                guard let entry = try await CloudKitSyncTransport.entry(spaceID, in: container.privateCloudDatabase)
                else { return false }
                return try CloudKitSyncTransport.key(in: entry)?.salt == salt
            }
        }

        public func openReply(
            invitationID: UUID, participantID: String, spaceID: SpaceID
        ) async throws -> (shareURL: URL, replyURL: URL) {
            try await mapped {
                guard let share = try await share(spaceID: spaceID), let shareURL = share.url,
                    let member = share.participants.first(where: { $0.participantID == participantID })
                else { throw NativeSharingError.transport }
                let person = try await participant(for: member.userIdentity)
                person.role = .privateUser
                person.permission = .readWrite
                let database = container.privateCloudDatabase
                let zone = try await Self.replyZone(of: self.zone(spaceID, owner: nil))
                _ = try await database.save(CKRecordZone(zoneID: zone))
                let ids = Self.replyIDs(invitationID, in: zone)
                let root = CKRecord(recordType: Self.replyType, recordID: ids.root)
                let replyShare = CKShare(rootRecord: root, shareID: ids.share)
                replyShare.publicPermission = .none
                replyShare.addParticipant(person)
                let result = try await database.modifyRecords(
                    saving: [root, replyShare], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true)
                guard let replyURL = (try result.saveResults[ids.share]?.get() as? CKShare)?.url else {
                    throw NativeSharingError.transport
                }
                return (shareURL, replyURL)
            }
        }

        private func participant(for identity: CKUserIdentity) async throws -> CKShare.Participant {
            if let email = identity.lookupInfo?.emailAddress {
                return try await container.shareParticipant(forEmailAddress: email)
            }
            if let phone = identity.lookupInfo?.phoneNumber {
                return try await container.shareParticipant(forPhoneNumber: phone)
            }
            guard let user = identity.userRecordID else { throw NativeSharingError.contactNotFound }
            return try await container.shareParticipant(forUserRecordID: user)
        }

        public func replies(spaceID: SpaceID) async throws -> [NativeShareReply] {
            try await mapped {
                do {
                    let zone = try await Self.replyZone(of: self.zone(spaceID, owner: nil))
                    var found: [CKRecord.ID: NativeShareReply] = [:]
                    var token: CKServerChangeToken?
                    var moreComing = true
                    while moreComing {
                        let page = try await container.privateCloudDatabase.recordZoneChanges(
                            inZoneWith: zone, since: token, desiredKeys: [Self.replyKey])
                        for (id, change) in page.modificationResultsByID {
                            found[id] = Self.reply(try change.get().record)
                        }
                        for deletion in page.deletions { found[deletion.recordID] = nil }
                        token = page.changeToken
                        moreComing = page.moreComing
                    }
                    return Array(found.values)
                } catch  where CloudKitSyncTransport.isAbsent(error) {
                    return []
                }
            }
        }

        public func closeReplies(_ invitations: Set<UUID>, spaceID: SpaceID) async throws {
            try await mapped {
                let zone = try await Self.replyZone(of: self.zone(spaceID, owner: nil))
                let records = invitations.map { Self.replyIDs($0, in: zone) }.flatMap { [$0.share, $0.root] }
                let result = try await container.privateCloudDatabase.modifyRecords(
                    saving: [], deleting: records, atomically: false)
                for record in records {
                    guard let removal = result.deleteResults[record] else { throw NativeSharingError.transport }
                    do { _ = try removal.get() } catch  where CloudKitSyncTransport.isAbsent(error) { continue }
                }
            }
        }

        public func acceptReply(replyURL: URL, invitationID: UUID, sharedZone: NativeSharedZone) async throws {
            try await mapped {
                let metadata = try await metadata(replyURL)
                guard Self.isReply(metadata.share.recordID, invitationID: invitationID, sharedZone: sharedZone) else {
                    throw NativeSharingError.mismatch
                }
                _ = try await container.accept(metadata)
            }
        }

        static func isReply(_ share: CKRecord.ID, invitationID: UUID, sharedZone: NativeSharedZone) -> Bool {
            let zone = replyZone(of: .init(zoneName: sharedZone.name, ownerName: sharedZone.owner))
            return share == replyIDs(invitationID, in: zone).share
        }

        public func reply(
            invitationID: UUID, spaceID: SpaceID, sharedZone: NativeSharedZone
        ) async throws -> Data? {
            try await mapped { try await replyRecord(invitationID, sharedZone: sharedZone)[Self.replyKey] as? Data }
        }

        public func sendReply(
            _ sealedKey: Data, invitationID: UUID, spaceID: SpaceID, sharedZone: NativeSharedZone
        ) async throws {
            try await mapped {
                let record = try await replyRecord(invitationID, sharedZone: sharedZone)
                guard record[Self.replyKey] == nil else { throw NativeSharingError.directoryChanged }
                record[Self.replyKey] = sealedKey
                let result = try await container.sharedCloudDatabase.modifyRecords(
                    saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true)
                try Self.directorySave(result.saveResults[record.recordID])
            }
        }

        private func replyRecord(_ invitationID: UUID, sharedZone: NativeSharedZone) async throws -> CKRecord {
            let zone = Self.replyZone(of: .init(zoneName: sharedZone.name, ownerName: sharedZone.owner))
            do {
                return try await container.sharedCloudDatabase.record(for: Self.replyIDs(invitationID, in: zone).root)
            } catch  where CloudKitSyncTransport.isAbsent(error) {
                throw NativeSharingError.revoked
            }
        }
    }
#endif
