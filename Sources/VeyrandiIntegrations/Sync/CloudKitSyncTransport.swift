#if canImport(CloudKit)
    import CloudKit
    public import Foundation
    import Synchronization
    public import VeyrandiApplication
    public import VeyrandiCore

    public struct CloudKitSyncTransport: NativeSyncTransport {
        public static let containerIdentifier = "iCloud.dev.po4yka.veyrandi"
        static let envelopeType = "SyncEnvelope"
        private static let keyType = "SyncKey"
        private final class VerifiedZones: Sendable { let values = Mutex<[SpaceID: CKRecordZone.ID]>([:]) }
        private let verified = VerifiedZones()
        private let identifier: String
        private let sharedZone: NativeSharedZone?

        public init(containerIdentifier: String = Self.containerIdentifier, sharedZone: NativeSharedZone? = nil) {
            identifier = containerIdentifier
            self.sharedZone = sharedZone
        }

        var container: CKContainer { CKContainer(identifier: identifier) }

        var database: CKDatabase {
            sharedZone == nil ? container.privateCloudDatabase : container.sharedCloudDatabase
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

    }

    extension CloudKitSyncTransport {
        public func keyRecord(spaceID: SpaceID) async throws -> NativeSyncKeyRecord? {
            do {
                guard let entry = try await Self.entry(spaceID, in: database),
                    let key = try Self.key(in: entry)
                else { return nil }
                let zone = Self.zone(spaceID, generation: key.generation)
                if entry["phase"] as? String == Phase.preparing.rawValue {
                    try await provision(entry, zone: zone)
                } else {
                    _ = try await database.recordZone(for: zone)
                }
                verified.values.withLock { $0[spaceID] = zone }
                return key
            } catch  where Self.isAbsent(error) {
                return nil
            } catch let error as NativeSyncError {
                throw error
            } catch { throw NativeSyncError.transport }
        }

        public func createKeyRecord(_ value: NativeSyncKeyRecord, spaceID: SpaceID) async throws {
            do {
                let existing = try await Self.entry(spaceID, in: database)
                if let existing, let previous = try Self.key(in: existing) {
                    guard existing["phase"] as? String == Phase.active.rawValue else {
                        throw NativeSyncError.alreadyEnabled
                    }
                    do {
                        _ = try await database.recordZone(for: Self.zone(spaceID, generation: previous.generation))
                        throw NativeSyncError.alreadyEnabled
                    } catch  where Self.isAbsent(error) {}
                }
                let entry = existing ?? CKRecord(recordType: Self.keyType, recordID: Self.entryID(spaceID))
                entry["salt"] = value.salt
                entry["sealed"] = value.sealed
                entry["phase"] = Phase.preparing.rawValue
                let response = try await database.modifyRecords(
                    saving: [entry], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: false)
                let reserved = try Self.keyCreation(response.saveResults[entry.recordID])
                let zone = Self.zone(spaceID, generation: value.generation)
                try await provision(reserved, zone: zone)
                verified.values.withLock { $0[spaceID] = zone }
            } catch let error as NativeSyncError {
                throw error
            } catch  where Self.zoneError(error)?.code == .serverRecordChanged {
                throw NativeSyncError.alreadyEnabled
            } catch { throw NativeSyncError.transport }
        }

        private func provision(_ entry: CKRecord, zone: CKRecordZone.ID) async throws {
            _ = try await database.save(CKRecordZone(zoneID: zone))
            entry["phase"] = Phase.active.rawValue
            do { _ = try await database.save(entry) } catch  where Self.zoneError(error)?.code == .serverRecordChanged {
                let latest = try await database.record(for: entry.recordID)
                guard let original = try Self.key(in: entry), try Self.key(in: latest) == original,
                    latest["phase"] as? String == Phase.active.rawValue
                else { throw NativeSyncError.keyReplaced }
            }
        }

        static func entryID(_ spaceID: SpaceID) -> CKRecord.ID {
            .init(recordName: "book-" + spaceID.rawValue.uuidString)
        }

        static func entry(_ spaceID: SpaceID, in database: CKDatabase) async throws -> CKRecord? {
            do {
                return try await database.record(for: entryID(spaceID))
            } catch  where zoneError(error)?.code == .unknownItem {
                return nil
            }
        }

        enum Phase: String { case preparing, active, retired }

        static func retire(_ entry: CKRecord, generation: String) throws -> Bool {
            guard try key(in: entry)?.generation == generation else { return false }
            entry["phase"] = Phase.retired.rawValue
            entry["salt"] = nil
            entry["sealed"] = nil
            return true
        }

        static func key(in entry: CKRecord) throws -> NativeSyncKeyRecord? {
            guard let raw = entry["phase"] as? String, let phase = Phase(rawValue: raw) else {
                throw NativeSyncError.damaged
            }
            if phase == .retired { return nil }
            guard let salt = entry["salt"] as? Data, salt.count == 32, let sealed = entry["sealed"] as? Data
            else { throw NativeSyncError.damaged }
            return .init(salt: salt, sealed: sealed)
        }

    }

    extension CloudKitSyncTransport {
        public func upload(_ envelopes: [NativeSyncEnvelope], spaceID: SpaceID) async throws -> Set<UUID> {
            guard let first = envelopes.first else { return [] }
            let immutable = first.header.format == NativeSyncHeader.format
            guard envelopes.allSatisfy({ ($0.header.format == NativeSyncHeader.format) == immutable }) else {
                throw NativeSyncError.damaged
            }
            let staging = FileManager.default.temporaryDirectory.appending(
                path: UUID().uuidString, directoryHint: .isDirectory)
            defer { NativeSyncTemporaryFile.remove(staging) }
            let zoneID = try await activeZone(spaceID)
            let records = try envelopes.map { envelope in
                let record = CKRecord(
                    recordType: Self.envelopeType,
                    recordID: .init(recordName: envelope.header.objectID.uuidString, zoneID: zoneID))
                record["format"] = envelope.header.format
                record["epoch"] = envelope.header.epoch
                try Self.setCiphertext(envelope.sealed, on: record, staging: staging)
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
        ) async throws -> (envelopes: [NativeSyncEnvelope], deleted: Set<UUID>, token: Data?) {
            var decoded: CKServerChangeToken?
            if let token {
                do {
                    decoded = try Self.decodeToken(token)
                } catch {
                    NativeFailureLog.record("sync change token decode", error)
                }
            }
            return try await Self.restarting(after: decoded) {
                try await changes(spaceID: spaceID, after: $0)
            }
        }

        public func deleteCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget) async throws {
            let zoneID = Self.zone(spaceID, generation: target.generation, owner: target.account)
            do {
                try await database.configuredWith(configuration: Self.boundedRequest) { database in
                    guard try await accountIdentity() == target.account else { throw NativeSyncCopyFailure.denied }
                    if let entry = try await Self.entry(spaceID, in: database),
                        try Self.retire(entry, generation: target.generation)
                    {
                        _ = try await database.save(entry)
                    }
                    try await Self.deletePersonalRecords(in: database, zone: zoneID)
                    do {
                        let result = try await database.modifyRecordZones(saving: [], deleting: [zoneID])
                        guard let outcome = result.deleteResults[zoneID] else { throw NativeSyncCopyFailure.unknown }
                        _ = try outcome.get()
                    } catch  where Self.isAbsent(error) {
                        return
                    }
                }
            } catch { throw Self.copyFailure(for: error) }
        }

        public func holdsCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget, includingRecoveryKey: Bool)
            async throws -> Bool
        {
            let zoneID = Self.zone(spaceID, generation: target.generation, owner: target.account)
            do {
                return try await database.configuredWith(configuration: Self.boundedRequest) { database in
                    guard try await accountIdentity() == target.account else { throw NativeSyncCopyFailure.denied }
                    if includingRecoveryKey, let entry = try await Self.entry(spaceID, in: database),
                        try Self.key(in: entry)?.generation == target.generation
                    {
                        return true
                    }
                    do {
                        _ = try await database.recordZone(for: zoneID)
                        return true
                    } catch  where Self.isAbsent(error) {
                        return try await !Self.personalRecords(in: database, zone: zoneID).isEmpty
                    }
                }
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
        ) async throws -> (envelopes: [NativeSyncEnvelope], deleted: Set<UUID>, token: Data?) {
            var own: String?
            let zoneID = try await activeZone(spaceID)
            let result = try await Self.collect(after: token) { current in
                let changes = try await database.recordZoneChanges(
                    inZoneWith: zoneID, since: current, desiredKeys: ["epoch", "format", "sealed", "sealedAsset"])
                return ZonePage(
                    records: changes.modificationResultsByID.mapValues { $0.map(\.record) },
                    token: changes.changeToken, moreComing: changes.moreComing,
                    deleted: changes.deletions.map(\.recordID))
            } envelope: { record, object in
                let creator = record.creatorUserRecordID?.recordName
                let writer = record.lastModifiedUserRecordID?.recordName
                if own == nil, [creator, writer].contains(CKCurrentUserDefaultName) {
                    own = try await container.userRecordID().recordName
                }
                let accounts = Self.accounts(creator: creator, writer: writer, own: own)
                return try Self.envelope(
                    record, object: object, spaceID: spaceID, creator: accounts.creator, writer: accounts.writer)
            }
            return (result.envelopes, result.deleted, try result.token.map(Self.encodeToken))
        }

        static func zone(_ spaceID: SpaceID, generation: String, owner: String = CKCurrentUserDefaultName)
            -> CKRecordZone.ID
        {
            .init(
                zoneName: "book-" + spaceID.rawValue.uuidString + "-" + generation, ownerName: owner)
        }

        func activeZone(_ spaceID: SpaceID) async throws -> CKRecordZone.ID {
            if let sharedZone { return .init(zoneName: sharedZone.name, ownerName: sharedZone.owner) }
            if let zone = verified.values.withLock({ $0[spaceID] }) { return zone }
            guard try await keyRecord(spaceID: spaceID) != nil, let zone = verified.values.withLock({ $0[spaceID] })
            else { throw NativeSyncError.cloudCopyRemoved }
            return zone
        }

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
