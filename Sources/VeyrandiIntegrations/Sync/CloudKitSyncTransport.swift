#if canImport(CloudKit)
    import CloudKit
    public import Foundation
    public import VeyrandiApplication
    public import VeyrandiCore

    public struct CloudKitSyncTransport: NativeSyncTransport {
        public static let containerIdentifier = "iCloud.dev.po4yka.veyrandi"
        static let envelopeType = "SyncEnvelope"
        static let grantType = "SyncGrant"
        static let keyType = "SyncKey"
        private let identifier: String
        let sharedZone: NativeSharedZone?
        let relatedSalt: Data?

        public init(containerIdentifier: String = Self.containerIdentifier, sharedZone: NativeSharedZone? = nil) {
            self.init(containerIdentifier: containerIdentifier, sharedZone: sharedZone, relatedSalt: nil)
        }

        private init(containerIdentifier: String, sharedZone: NativeSharedZone?, relatedSalt: Data?) {
            identifier = containerIdentifier
            self.sharedZone = sharedZone
            self.relatedSalt = relatedSalt
        }

        public func scoped(to salt: Data?) -> any NativeRelatedTransport {
            Self(containerIdentifier: identifier, sharedZone: sharedZone, relatedSalt: salt)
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
        public func deleteCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget) async throws {
            let zoneID = Self.zone(spaceID, generation: target.generation)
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
            let zoneID = Self.zone(spaceID, generation: target.generation)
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

        func changes(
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
            do {
                guard let key = try await accountKeyRecord(spaceID: spaceID)?.activeKey else {
                    throw NativeSyncError.cloudCopyRemoved
                }
                let zone = Self.zone(spaceID, salt: key.salt)
                _ = try await database.recordZone(for: zone)
                return zone
            } catch let error as NativeSyncError {
                throw error
            } catch let error where Self.isAbsent(error) {
                throw NativeSyncError.cloudCopyRemoved
            } catch { throw NativeSyncError.transport }
        }

        private static func encodeToken(_ token: CKServerChangeToken) throws -> Data {
            try NSKeyedArchiver.archivedData(withRootObject: token, requiringSecureCoding: true)
        }

        static func decodeToken(_ data: Data) throws -> CKServerChangeToken {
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
