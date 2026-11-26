#if canImport(CloudKit)
    import CloudKit
    public import Foundation
    public import VeyrandiApplication
    public import VeyrandiCore

    public struct CloudKitSyncTransport: NativeSyncTransport {
        public static let containerIdentifier = "iCloud.dev.po4yka.veyrandi"
        static let envelopeType = "SyncEnvelope"
        private static let keyType = "SyncKey"
        private static let keyName = "book-key"
        private let identifier: String
        private let zoneOwner: String?

        public init(containerIdentifier: String = Self.containerIdentifier, zoneOwner: String? = nil) {
            identifier = containerIdentifier
            self.zoneOwner = zoneOwner
        }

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
                let result = try await database.modifyRecords(
                    saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true)
                try Self.keyCreation(result.saveResults[record.recordID])
            } catch let error as NativeSyncError {
                throw error
            } catch { throw NativeSyncError.transport }
        }

        public func upload(_ envelopes: [NativeSyncEnvelope], spaceID: SpaceID) async throws -> Set<UUID> {
            guard let first = envelopes.first else { return [] }
            let immutable = first.header.format == NativeSyncHeader.format
            guard envelopes.allSatisfy({ ($0.header.format == NativeSyncHeader.format) == immutable }) else {
                throw NativeSyncError.damaged
            }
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
                    saving: records, deleting: [], savePolicy: immutable ? .ifServerRecordUnchanged : .allKeys,
                    atomically: false)
                return try Self.acknowledged(result.saveResults)
            } catch { throw Self.uploadError(error) }
        }

        public func fetch(
            spaceID: SpaceID, after token: Data?
        ) async throws -> (envelopes: [NativeSyncEnvelope], token: Data?) {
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
        static func zoneError(_ error: any Error) -> CKError? {
            guard let error = error as? CKError else { return nil }
            guard error.code == .partialFailure, let items = error.partialErrorsByItemID?.values,
                let inner = items.first as? CKError,
                items.allSatisfy({ ($0 as? CKError)?.code == inner.code })
            else { return error }
            return inner
        }

        static func isAbsent(_ error: any Error) -> Bool {
            switch zoneError(error)?.code {
            case .zoneNotFound, .userDeletedZone, .unknownItem: true
            default: false
            }
        }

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
