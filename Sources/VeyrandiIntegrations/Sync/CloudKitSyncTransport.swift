#if canImport(CloudKit)
    import CloudKit
    public import Foundation
    public import VeyrandiApplication
    public import VeyrandiCore

    /// The private CloudKit database of the person. Each book has its own zone with one key record and one record
    /// per command. Records hold the authenticated header fields and ciphertext; CloudKit sees record counts, sizes,
    /// and timing, but no financial content.
    public struct CloudKitSyncTransport: NativeSyncTransport {
        public static let containerIdentifier = "iCloud.dev.po4yka.veyrandi"
        private static let envelopeType = "SyncEnvelope"
        private static let keyType = "SyncKey"
        private static let keyName = "book-key"
        private let identifier: String

        public init(containerIdentifier: String = Self.containerIdentifier) {
            identifier = containerIdentifier
        }

        /// Made on use, so a book with sync off never touches CloudKit.
        private var container: CKContainer { CKContainer(identifier: identifier) }

        private var database: CKDatabase { container.privateCloudDatabase }

        public func accountAvailable() async throws -> Bool {
            do { return try await container.accountStatus() == .available } catch {
                throw NativeSyncError.transport
            }
        }

        public func keyRecord(spaceID: SpaceID) async throws -> NativeSyncKeyRecord? {
            do {
                let record = try await database.record(for: keyID(spaceID))
                guard let salt = record["salt"] as? Data, let sealed = record["sealed"] as? Data else {
                    throw NativeSyncError.damaged
                }
                return .init(salt: salt, sealed: sealed)
            } catch let error as CKError where error.code == .unknownItem || error.code == .zoneNotFound {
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
                var acknowledged: Set<UUID> = []
                for (id, outcome) in result.saveResults {
                    let exists =
                        (try? outcome.get()) != nil
                        || (outcome.failureCode == .serverRecordChanged)
                    if exists, let operation = UUID(uuidString: id.recordName) { acknowledged.insert(operation) }
                }
                return acknowledged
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

        private func changes(
            spaceID: SpaceID, after token: CKServerChangeToken?
        ) async throws -> (envelopes: [NativeSyncEnvelope], token: Data?) {
            var envelopes: [NativeSyncEnvelope] = []
            var current = token
            do {
                while true {
                    let changes = try await database.recordZoneChanges(inZoneWith: zone(spaceID), since: current)
                    for (id, outcome) in changes.modificationResultsByID {
                        guard let object = UUID(uuidString: id.recordName),
                            let record = try? outcome.get().record, record.recordType == Self.envelopeType
                        else { continue }
                        envelopes.append(Self.envelope(record, object: object, spaceID: spaceID))
                    }
                    current = changes.changeToken
                    guard changes.moreComing else { break }
                }
            } catch let error as CKError where error.code == .changeTokenExpired {
                throw error
            } catch let error as CKError where error.code == .zoneNotFound {
                throw NativeSyncError.notEnabled
            } catch { throw NativeSyncError.transport }
            return (envelopes, try current.map(Self.encodeToken))
        }

        /// A record with missing or oversized fields becomes an empty envelope, so the engine counts it as
        /// unreadable instead of skipping it without a trace.
        private static func envelope(_ record: CKRecord, object: UUID, spaceID: SpaceID) -> NativeSyncEnvelope {
            let format = record["format"] as? String ?? ""
            let epoch = record["epoch"] as? Int ?? 0
            let header = NativeSyncHeader(spaceID: spaceID, objectID: object, epoch: epoch, format: format)
            guard let sealed = record["sealed"] as? Data,
                let envelope = try? NativeSyncEnvelope(header: header, sealed: sealed)
            else { return .unreadable(header: header) }
            return envelope
        }

        private func zone(_ spaceID: SpaceID) -> CKRecordZone.ID {
            .init(zoneName: "book-" + spaceID.rawValue.uuidString, ownerName: CKCurrentUserDefaultName)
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
#endif
