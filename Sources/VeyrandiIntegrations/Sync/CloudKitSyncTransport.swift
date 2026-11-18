#if canImport(CloudKit)
    import CloudKit
    public import Foundation
    public import VeyrandiApplication
    public import VeyrandiCore

    /// The private CloudKit database of the person, or the shared database for a book that another person shared.
    /// Each book has its own zone with one key record and one record per command. Records hold the authenticated
    /// header fields and ciphertext; CloudKit sees record counts, sizes, and timing, but no financial content.
    public struct CloudKitSyncTransport: NativeSyncTransport {
        public static let containerIdentifier = "iCloud.dev.po4yka.veyrandi"
        static let envelopeType = "SyncEnvelope"
        private static let keyType = "SyncKey"
        private static let keyName = "book-key"
        private let identifier: String
        /// The account that owns the zone of a shared book. Nil for the person's own books.
        private let zoneOwner: String?

        public init(containerIdentifier: String = Self.containerIdentifier, zoneOwner: String? = nil) {
            identifier = containerIdentifier
            self.zoneOwner = zoneOwner
        }

        /// Made on use, so a book with sync off never touches CloudKit.
        private var container: CKContainer { CKContainer(identifier: identifier) }

        var database: CKDatabase {
            zoneOwner == nil ? container.privateCloudDatabase : container.sharedCloudDatabase
        }

        public func accountAvailable() async throws -> Bool {
            do { return try await container.accountStatus() == .available } catch {
                throw NativeSyncError.transport
            }
        }

        public func accountIdentity() async throws -> String? {
            do {
                guard try await container.accountStatus() == .available else { return nil }
                return try await container.configuredWith(configuration: Self.boundedRequest) { container in
                    try await container.userRecordID().recordName
                }
            } catch { throw NativeSyncError.transport }
        }

        public func keyRecord(spaceID: SpaceID) async throws -> NativeSyncKeyRecord? {
            do {
                let record = try await database.record(for: keyID(spaceID))
                guard let salt = record["salt"] as? Data, let sealed = record["sealed"] as? Data else {
                    throw NativeSyncError.damaged
                }
                return .init(salt: salt, sealed: sealed)
            } catch  where Self.isAbsent(error) {
                return nil
            } catch let error as NativeSyncError {
                throw error
            } catch { throw NativeSyncError.transport }
        }

        public func createKeyRecord(_ value: NativeSyncKeyRecord, spaceID: SpaceID) async throws {
            let record = CKRecord(recordType: Self.keyType, recordID: keyID(spaceID))
            record["salt"] = value.salt
            record["sealed"] = value.sealed
            do {
                _ = try await database.modifyRecordZones(saving: [CKRecordZone(zoneID: zone(spaceID))], deleting: [])
                // A new record with this policy fails when another device already created the key.
                let result = try await database.modifyRecords(
                    saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true)
                try Self.keyCreation(result.saveResults[record.recordID])
            } catch let error as NativeSyncError {
                throw error
            } catch { throw NativeSyncError.transport }
        }

        public func upload(_ envelopes: [NativeSyncEnvelope], spaceID: SpaceID) async throws -> Set<UUID> {
            let records = envelopes.map { envelope in
                let record = CKRecord(
                    recordType: Self.envelopeType,
                    recordID: .init(recordName: envelope.header.objectID.uuidString, zoneID: zone(spaceID)))
                record["format"] = envelope.header.format
                record["epoch"] = envelope.header.epoch
                record["sealed"] = envelope.sealed
                return record
            }
            do {
                let result = try await database.modifyRecords(
                    saving: records, deleting: [], savePolicy: .allKeys, atomically: false)
                return try Self.acknowledged(result.saveResults)
            } catch { throw Self.uploadError(error) }
        }

        public func fetch(
            spaceID: SpaceID, after token: Data?
        ) async throws -> (envelopes: [NativeSyncEnvelope], token: Data?) {
            // An expired or unreadable token starts again from the beginning; the merge skips known commands.
            try await Self.restarting(after: token.flatMap { try? Self.decodeToken($0) }) {
                try await changes(spaceID: spaceID, after: $0)
            }
        }

        public func deleteCloudCopy(spaceID: SpaceID) async throws {
            let zoneID = zone(spaceID)
            do {
                try await database.configuredWith(configuration: Self.boundedRequest) { database in
                    let result = try await database.modifyRecordZones(saving: [], deleting: [zoneID])
                    switch result.deleteResults[zoneID] {
                    case .success: return
                    case .failure(let error): throw error
                    case nil: throw NativeSyncCopyFailure.unknown
                    }
                }
            } catch  where Self.isAbsent(error) {
                return
            } catch { throw Self.copyFailure(for: error) }
        }

        public func holdsCloudCopy(spaceID: SpaceID) async throws -> Bool {
            let zoneID = zone(spaceID)
            do {
                try await database.configuredWith(configuration: Self.boundedRequest) { database in
                    _ = try await database.recordZone(for: zoneID)
                }
                return true
            } catch  where Self.isAbsent(error) {
                return false
            } catch { throw Self.copyFailure(for: error) }
        }

        /// The person waits on the result screen, so a request ends instead of waiting for the network to return.
        private static var boundedRequest: CKOperation.Configuration {
            let configuration = CKOperation.Configuration()
            configuration.qualityOfService = .userInitiated
            configuration.timeoutIntervalForRequest = 30
            configuration.timeoutIntervalForResource = 60
            return configuration
        }

        private func changes(
            spaceID: SpaceID, after token: CKServerChangeToken?
        ) async throws -> (envelopes: [NativeSyncEnvelope], token: Data?) {
            var own: String?
            let zoneID = zone(spaceID)
            let result = try await Self.collect(after: token) { current in
                let changes = try await database.recordZoneChanges(inZoneWith: zoneID, since: current)
                return ZonePage(
                    records: changes.modificationResultsByID.mapValues { $0.map(\.record) },
                    token: changes.changeToken, moreComing: changes.moreComing)
            } envelope: { record, object in
                let creator = record.creatorUserRecordID?.recordName
                let writer = record.lastModifiedUserRecordID?.recordName
                if own == nil, [creator, writer].contains(CKCurrentUserDefaultName) {
                    own = try await container.userRecordID().recordName
                }
                let accounts = Self.accounts(creator: creator, writer: writer, own: own)
                return Self.envelope(
                    record, object: object, spaceID: spaceID, creator: accounts.creator, writer: accounts.writer)
            }
            return (result.envelopes, try result.token.map(Self.encodeToken))
        }

        private func zone(_ spaceID: SpaceID) -> CKRecordZone.ID {
            .init(zoneName: "book-" + spaceID.rawValue.uuidString, ownerName: zoneOwner ?? CKCurrentUserDefaultName)
        }

        private func keyID(_ spaceID: SpaceID) -> CKRecord.ID { .init(recordName: Self.keyName, zoneID: zone(spaceID)) }

        private static func encodeToken(_ token: CKServerChangeToken) throws -> Data {
            try NSKeyedArchiver.archivedData(withRootObject: token, requiringSecureCoding: true)
        }

        private static func decodeToken(_ data: Data) throws -> CKServerChangeToken {
            guard
                let token = try NSKeyedUnarchiver.unarchivedObject(ofClass: CKServerChangeToken.self, from: data)
            else { throw NativeSyncError.damaged }
            return token
        }
    }

    extension CloudKitSyncTransport {
        /// The error of the zone itself when CloudKit reports a partial failure. Items that failed for different
        /// reasons name no single cause, so the partial failure itself is the result.
        static func zoneError(_ error: any Error) -> CKError? {
            guard let error = error as? CKError else { return nil }
            guard error.code == .partialFailure, let items = error.partialErrorsByItemID?.values,
                let inner = items.first as? CKError,
                items.allSatisfy({ ($0 as? CKError)?.code == inner.code })
            else { return error }
            return inner
        }

        /// The zone is gone: this code deleted it, or the person deleted the data in Settings.
        static func isAbsent(_ error: any Error) -> Bool {
            switch zoneError(error)?.code {
            case .zoneNotFound, .userDeletedZone, .unknownItem: true
            default: false
            }
        }

        /// The outcome of a request that did not confirm the deletion. An error that does not prove that the request
        /// stayed on this device reads as unknown.
        static func copyFailure(for error: any Error) -> NativeSyncCopyFailure {
            if let failure = error as? NativeSyncCopyFailure { return failure }
            switch zoneError(error)?.code {
            case .networkUnavailable, .serviceUnavailable, .requestRateLimited, .zoneBusy: return .waiting
            case .notAuthenticated, .managedAccountRestricted, .permissionFailure, .accountTemporarilyUnavailable:
                return .denied
            case nil, .networkFailure, .serverResponseLost, .operationCancelled, .internalError, .partialFailure:
                return .unknown
            default: return .failed
            }
        }
    }
#endif
