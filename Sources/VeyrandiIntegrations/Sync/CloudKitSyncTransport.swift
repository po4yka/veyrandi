#if canImport(CloudKit)
    import CloudKit
    public import Foundation
    import Synchronization
    public import VeyrandiApplication
    public import VeyrandiCore

    public struct CloudKitSyncTransport: NativeSyncTransport {
        public static let containerIdentifier = "iCloud.dev.po4yka.veyrandi"
        static let envelopeType = "SyncEnvelope"
        static let grantType = "SyncGrant"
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
        public func accountKeyRecord(spaceID: SpaceID) async throws -> NativeSyncAccountRecord? {
            do {
                return try await Self.entry(spaceID, in: database).map(Self.account)
            } catch let error as NativeSyncError {
                throw error
            } catch { throw NativeSyncError.transport }
        }

        public func saveAccountKeyRecord(
            _ key: NativeSyncKeyRecord, phase: NativeSyncPhase, over read: NativeSyncAccountRecord?, spaceID: SpaceID
        ) async throws {
            do {
                let entry =
                    try read.map { try Self.restored($0.version) }
                    ?? CKRecord(recordType: Self.keyType, recordID: Self.entryID(spaceID))
                entry["salt"] = key.salt
                entry["sealed"] = key.sealed
                entry["phase"] = phase.rawValue
                let response = try await database.modifyRecords(
                    saving: [entry], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: false)
                try Self.keySave(response.saveResults[entry.recordID])
            } catch let error as NativeSyncError {
                throw error
            } catch where Self.zoneError(error)?.code == .serverRecordChanged {
                throw NativeSyncError.keyRecordChanged
            } catch { throw NativeSyncError.transport }
        }

        public func zoneSalts(spaceID: SpaceID) async throws -> [Data] {
            do {
                return try await database.allRecordZones().compactMap { Self.salt(of: $0.zoneID, spaceID: spaceID) }
            } catch { throw NativeSyncError.transport }
        }

        public func makeZone(salt: Data, spaceID: SpaceID) async throws {
            do {
                _ = try await database.save(CKRecordZone(zoneID: Self.zone(spaceID, salt: salt)))
            } catch { throw NativeSyncError.transport }
        }

        public func zoneKeyRecord(salt: Data, spaceID: SpaceID) async throws -> NativeSyncZoneRead {
            let zone = Self.zone(spaceID, salt: salt)
            do {
                let record = try await database.record(for: .init(recordName: Self.zoneKeyName, zoneID: zone))
                return .record(try Self.zoneKey(in: record, salt: salt))
            } catch let error as NativeSyncError {
                throw error
            } catch where Self.zoneError(error)?.code == .unknownItem {
                return .noRecord
            } catch where Self.isAbsent(error) {
                return .noZone
            } catch { throw NativeSyncError.transport }
        }

        public func writeZoneKeyRecord(_ value: NativeSyncZoneKeyRecord, spaceID: SpaceID) async throws {
            let record = CKRecord(
                recordType: Self.zoneKeyType,
                recordID: .init(recordName: Self.zoneKeyName, zoneID: Self.zone(spaceID, salt: value.salt)))
            record["format"] = NativeSyncKeyRecord.zoneFormat
            record["value"] = try JSONEncoder().encode(value)
            do {
                let response = try await database.modifyRecords(
                    saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: false)
                try Self.keySave(response.saveResults[record.recordID])
            } catch let error as NativeSyncError {
                throw error
            } catch where Self.zoneError(error)?.code == .serverRecordChanged {
                throw NativeSyncError.keyRecordChanged
            } catch where Self.isAbsent(error) {
                throw NativeSyncError.cloudCopyRemoved
            } catch { throw NativeSyncError.transport }
        }

        public func grant(for syncID: NativeSyncID, salt: Data, spaceID: SpaceID) async throws -> NativeSyncGrant? {
            let id = CKRecord.ID(
                recordName: syncID.grantName, zoneID: Self.zone(spaceID, salt: salt))
            do {
                let record = try await database.record(for: id)
                guard let value = record["value"] as? Data else { throw NativeSyncError.damaged }
                return try JSONDecoder().decode(NativeSyncGrant.self, from: value)
            } catch let error as NativeSyncError {
                throw error
            } catch is DecodingError {
                throw NativeSyncError.damaged
            } catch where Self.isAbsent(error) {
                return nil
            } catch { throw NativeSyncError.transport }
        }

        public func deleteZones(salts: [Data], spaceID: SpaceID) async throws {
            guard !salts.isEmpty else { return }
            let zones = salts.map { Self.zone(spaceID, salt: $0) }
            do {
                for zone in zones { try await Self.deletePersonalRecords(in: database, zone: zone) }
                let result = try await database.modifyRecordZones(saving: [], deleting: zones)
                for zone in zones {
                    guard let outcome = result.deleteResults[zone] else { throw NativeSyncError.transport }
                    do { _ = try outcome.get() } catch where Self.isAbsent(error) {}
                }
                verified.values.withLock { verified in
                    if let zone = verified[spaceID], zones.contains(zone) { verified[spaceID] = nil }
                }
            } catch let error as NativeSyncError {
                throw error
            } catch { throw NativeSyncError.transport }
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

        static let zoneKeyName = "key"
        static let zoneKeyType = "SyncZoneKey"

        static func account(_ entry: CKRecord) throws -> NativeSyncAccountRecord {
            guard let raw = entry["phase"] as? String, let phase = NativeSyncPhase(rawValue: raw) else {
                throw NativeSyncError.damaged
            }
            return .init(key: try key(in: entry), phase: phase, version: systemFields(entry))
        }

        static func systemFields(_ record: CKRecord) -> Data {
            let coder = NSKeyedArchiver(requiringSecureCoding: true)
            record.encodeSystemFields(with: coder)
            coder.finishEncoding()
            return coder.encodedData
        }

        static func restored(_ version: Data) throws -> CKRecord {
            let coder = try NSKeyedUnarchiver(forReadingFrom: version)
            coder.requiresSecureCoding = true
            defer { coder.finishDecoding() }
            guard let record = CKRecord(coder: coder) else { throw NativeSyncError.damaged }
            return record
        }

        static func zoneKey(in record: CKRecord, salt: Data) throws -> NativeSyncZoneKeyRecord {
            guard record["format"] as? String == NativeSyncKeyRecord.zoneFormat, let value = record["value"] as? Data
            else { throw NativeSyncError.damaged }
            let decoded: NativeSyncZoneKeyRecord
            do { decoded = try JSONDecoder().decode(NativeSyncZoneKeyRecord.self, from: value) } catch {
                throw NativeSyncError.damaged
            }
            guard decoded.salt == salt else { throw NativeSyncError.damaged }
            return decoded
        }

        static func zone(_ spaceID: SpaceID, salt: Data) -> CKRecordZone.ID {
            zone(spaceID, generation: NativeSyncKeyRecord(salt: salt, sealed: Data()).generation)
        }

        static func salt(of zone: CKRecordZone.ID, spaceID: SpaceID) -> Data? {
            let prefix = "book-" + spaceID.rawValue.uuidString + "-"
            guard zone.zoneName.hasPrefix(prefix) else { return nil }
            let hex = Array(zone.zoneName.dropFirst(prefix.count).utf8)
            guard hex.count == 64 else { return nil }
            var bytes = Data()
            for index in stride(from: 0, to: 64, by: 2) {
                guard let byte = UInt8(String(decoding: hex[index..<index + 2], as: UTF8.self), radix: 16) else {
                    return nil
                }
                bytes.append(byte)
            }
            return Self.zone(spaceID, salt: bytes).zoneName == zone.zoneName ? bytes : nil
        }

        static func retire(_ entry: CKRecord, generation: String) throws -> Bool {
            guard try key(in: entry)?.generation == generation else { return false }
            entry["phase"] = NativeSyncPhase.retired.rawValue
            entry["salt"] = nil
            entry["sealed"] = nil
            return true
        }

        static func key(in entry: CKRecord) throws -> NativeSyncKeyRecord? {
            guard let raw = entry["phase"] as? String, let phase = NativeSyncPhase(rawValue: raw) else {
                throw NativeSyncError.damaged
            }
            if phase == .retired { return nil }
            guard let salt = entry["salt"] as? Data, salt.count == 32, let sealed = entry["sealed"] as? Data
            else { throw NativeSyncError.damaged }
            return .init(salt: salt, sealed: sealed)
        }

    }

    extension CloudKitSyncTransport {
        public func upload(_ envelopes: [NativeSyncEnvelope], salt: Data?, spaceID: SpaceID) async throws
            -> NativeSyncUpload
        {
            guard let first = envelopes.first else { return .init(written: []) }
            let immutable = first.header.format == NativeSyncHeader.format
            guard envelopes.allSatisfy({ ($0.header.format == NativeSyncHeader.format) == immutable }) else {
                throw NativeSyncError.damaged
            }
            let staging = FileManager.default.temporaryDirectory.appending(
                path: UUID().uuidString, directoryHint: .isDirectory)
            defer { NativeSyncTemporaryFile.remove(staging) }
            let zoneID = try await dataZone(spaceID, salt: salt)
            let records = try envelopes.map { envelope in
                let record = CKRecord(
                    recordType: Self.envelopeType,
                    recordID: .init(recordName: envelope.header.objectID.uuidString, zoneID: zoneID))
                try Self.fill(record, with: envelope, staging: staging)
                return record
            }
            do {
                let result = try await database.modifyRecords(
                    saving: records, deleting: [], savePolicy: immutable ? .ifServerRecordUnchanged : .allKeys,
                    atomically: false)
                return try Self.acknowledged(result.saveResults)
            } catch { throw Self.uploadError(error) }
        }

        public func stored(_ objectID: UUID, salt: Data?, spaceID: SpaceID) async throws -> NativeSyncStored? {
            let id = CKRecord.ID(recordName: objectID.uuidString, zoneID: try await dataZone(spaceID, salt: salt))
            do {
                let record = try await database.record(for: id)
                let envelope = try Self.envelope(
                    record, object: objectID, spaceID: spaceID, creator: nil, writer: nil)
                return .init(envelope: envelope.sealed.isEmpty ? nil : envelope, version: Self.systemFields(record))
            } catch let error as NativeSyncError {
                throw error
            } catch where Self.isAbsent(error) {
                return nil
            } catch { throw NativeSyncError.transport }
        }

        public func replace(
            _ envelope: NativeSyncEnvelope, over stored: NativeSyncStored?, salt: Data?, spaceID: SpaceID
        ) async throws -> Bool {
            let zoneID = try await dataZone(spaceID, salt: salt)
            let staging = FileManager.default.temporaryDirectory.appending(
                path: UUID().uuidString, directoryHint: .isDirectory)
            defer { NativeSyncTemporaryFile.remove(staging) }
            let record =
                try stored.map { try Self.restored($0.version) }
                ?? CKRecord(
                    recordType: Self.envelopeType,
                    recordID: .init(recordName: envelope.header.objectID.uuidString, zoneID: zoneID))
            record["sealed"] = nil
            record["sealedAsset"] = nil
            try Self.fill(record, with: envelope, staging: staging)
            do {
                let result = try await database.modifyRecords(
                    saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: false)
                return try Self.acknowledged(result.saveResults).written.contains(envelope.header.objectID)
            } catch { throw Self.uploadError(error) }
        }

        public func writeGrant(_ grant: NativeSyncGrant, for syncID: NativeSyncID, salt: Data, spaceID: SpaceID)
            async throws
        {
            let id = CKRecord.ID(recordName: syncID.grantName, zoneID: Self.zone(spaceID, salt: salt))
            let record = CKRecord(recordType: Self.grantType, recordID: id)
            record["value"] = try JSONEncoder().encode(grant)
            do {
                let result = try await database.modifyRecords(
                    saving: [record], deleting: [], savePolicy: .allKeys, atomically: false)
                guard let outcome = result.saveResults[record.recordID] else { throw NativeSyncError.transport }
                _ = try outcome.get()
            } catch { throw Self.uploadError(error) }
        }

        public func fetch(
            salt: Data?, spaceID: SpaceID, after token: Data?
        ) async throws -> (envelopes: [NativeSyncEnvelope], deleted: Set<UUID>, token: Data?) {
            var decoded: CKServerChangeToken?
            if let token {
                do {
                    decoded = try Self.decodeToken(token)
                } catch {
                    NativeFailureLog.record("sync change token decode", error)
                }
            }
            let zoneID = try await dataZone(spaceID, salt: salt)
            return try await Self.restarting(after: decoded) {
                try await changes(spaceID: spaceID, zoneID: zoneID, after: $0)
            }
        }

        private static func fill(_ record: CKRecord, with envelope: NativeSyncEnvelope, staging: URL) throws {
            record["format"] = envelope.header.format
            record["epoch"] = envelope.header.epoch
            try setCiphertext(envelope.sealed, on: record, staging: staging)
        }

        private func dataZone(_ spaceID: SpaceID, salt: Data?) async throws -> CKRecordZone.ID {
            guard sharedZone == nil, let salt else { return try await activeZone(spaceID) }
            let zone = Self.zone(spaceID, salt: salt)
            verified.values.withLock { $0[spaceID] = zone }
            return zone
        }

        public func deleteCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget) async throws {
            let zoneID = Self.zone(spaceID, generation: target.generation, owner: target.account)
            do {
                try await database.configuredWith(configuration: Self.boundedRequest) { database in
                    guard try await accountIdentity() == target.account else { throw NativeSyncCopyFailure.denied }
                    if let entry = try await Self.entry(spaceID, in: database),
                        try Self.retire(entry, generation: target.generation)
                    {
                        let response = try await database.modifyRecords(
                            saving: [entry], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: false)
                        try Self.keySave(response.saveResults[entry.recordID])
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
            spaceID: SpaceID, zoneID: CKRecordZone.ID, after token: CKServerChangeToken?
        ) async throws -> (envelopes: [NativeSyncEnvelope], deleted: Set<UUID>, token: Data?) {
            var own: String?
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
            do {
                guard let key = try await accountKeyRecord(spaceID: spaceID)?.activeKey else {
                    throw NativeSyncError.cloudCopyRemoved
                }
                let zone = Self.zone(spaceID, salt: key.salt)
                _ = try await database.recordZone(for: zone)
                verified.values.withLock { $0[spaceID] = zone }
                return zone
            } catch let error as NativeSyncError {
                throw error
            } catch where Self.isAbsent(error) {
                throw NativeSyncError.cloudCopyRemoved
            } catch { throw NativeSyncError.transport }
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
