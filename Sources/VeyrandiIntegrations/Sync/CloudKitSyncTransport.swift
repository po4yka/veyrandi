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
        private static let envelopeType = "SyncEnvelope"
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
                if case .failure(let error) = result.saveResults[record.recordID] {
                    if (error as? CKError)?.code == .serverRecordChanged { throw NativeSyncError.alreadyEnabled }
                    throw NativeSyncError.transport
                }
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
                if let failure = Self.uploadFailure(codes: result.saveResults.values.compactMap(\.failureCode)) {
                    throw failure
                }
                var acknowledged: Set<UUID> = []
                for (id, outcome) in result.saveResults {
                    let exists =
                        (try? outcome.get()) != nil
                        || (outcome.failureCode == .serverRecordChanged)
                    if exists, let operation = UUID(uuidString: id.recordName) { acknowledged.insert(operation) }
                }
                return acknowledged
            } catch let error as NativeSyncError {
                throw error
            } catch  where Self.isAbsent(error) {
                throw NativeSyncError.cloudCopyRemoved
            } catch let error as CKError where error.code == .quotaExceeded {
                throw NativeSyncError.storageFull
            } catch { throw NativeSyncError.transport }
        }

        public func fetch(
            spaceID: SpaceID, after token: Data?
        ) async throws -> (envelopes: [NativeSyncEnvelope], token: Data?) {
            do {
                return try await changes(spaceID: spaceID, after: token.flatMap { try? Self.decodeToken($0) })
            } catch let error as CKError where error.code == .changeTokenExpired {
                // An expired or unreadable token starts again from the beginning; the merge skips known commands.
                return try await changes(spaceID: spaceID, after: nil)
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
            var envelopes: [NativeSyncEnvelope] = []
            var current = token
            var own: String?
            do {
                while true {
                    let changes = try await database.recordZoneChanges(inZoneWith: zone(spaceID), since: current)
                    for (id, outcome) in changes.modificationResultsByID {
                        guard let object = UUID(uuidString: id.recordName) else { continue }
                        // A record that failed to arrive stops the fetch before the token moves past it. A skipped
                        // record would never come again, and this device would miss its command. The failure of one
                        // record says nothing about the zone, so it is a transport failure.
                        guard let record = try? outcome.get().record else { throw NativeSyncError.transport }
                        guard record.recordType == Self.envelopeType else { continue }
                        // iCloud names the current user with a placeholder; the engine compares real account names.
                        let names = [record.creatorUserRecordID, record.lastModifiedUserRecordID].map { $0?.recordName }
                        if own == nil, names.contains(CKCurrentUserDefaultName) {
                            own = try await container.userRecordID().recordName
                        }
                        let accounts = names.map { $0 == CKCurrentUserDefaultName ? own : $0 }
                        envelopes.append(
                            Self.envelope(
                                record, object: object, spaceID: spaceID, creator: accounts[0], writer: accounts[1]))
                    }
                    current = changes.changeToken
                    guard changes.moreComing else { break }
                }
            } catch let error as CKError where error.code == .changeTokenExpired {
                throw error
            } catch  where Self.isAbsent(error) {
                throw NativeSyncError.cloudCopyRemoved
            } catch { throw NativeSyncError.transport }
            return (envelopes, try current.map(Self.encodeToken))
        }

        /// A record with missing or oversized fields becomes an empty envelope, so the engine counts it as
        /// unreadable instead of skipping it without a trace.
        private static func envelope(
            _ record: CKRecord, object: UUID, spaceID: SpaceID, creator: String?, writer: String?
        ) -> NativeSyncEnvelope {
            let format = record["format"] as? String ?? ""
            let epoch = record["epoch"] as? Int ?? 0
            let header = NativeSyncHeader(spaceID: spaceID, objectID: object, epoch: epoch, format: format)
            guard let sealed = record["sealed"] as? Data,
                let envelope = try? NativeSyncEnvelope(header: header, sealed: sealed, creator: creator, writer: writer)
            else { return .unreadable(header: header) }
            return envelope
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

    extension Result where Failure == any Error {
        fileprivate var failureCode: CKError.Code? {
            if case .failure(let error) = self { return (error as? CKError)?.code }
            return nil
        }
    }

    extension CloudKitSyncTransport {
        /// The error of the zone itself when CloudKit reports a partial failure.
        static func zoneError(_ error: any Error) -> CKError? {
            guard let error = error as? CKError else { return nil }
            guard error.code == .partialFailure, let inner = error.partialErrorsByItemID?.values.first as? CKError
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
            case nil, .networkFailure, .serverResponseLost, .operationCancelled, .internalError: return .unknown
            default: return .failed
            }
        }
    }
#endif
