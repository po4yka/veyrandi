#if canImport(CloudKit)
    import CloudKit
    public import Foundation
    public import VeyrandiApplication
    public import VeyrandiCore

    extension CloudKitSyncTransport: NativeRelatedTransport {
        private static var relatedAssetLimit: Int { 64 * 1024 * 1024 }

        private func location(
            _ object: NativeRelatedObject, _ space: SpaceID
        ) async throws -> (CKDatabase, CKRecord.ID) {
            let zone = try await dataZone(space, salt: relatedSalt)
            let id = Self.relatedID(object, zone: zone)
            return (object.personal ? container.privateCloudDatabase : database, id)
        }

        static func relatedID(_ object: NativeRelatedObject, zone: CKRecordZone.ID) -> CKRecord.ID {
            let name = "related-" + object.name
            if object.personal { return .init(recordName: zone.zoneName + "-" + name) }
            return .init(recordName: name, zoneID: zone)
        }

        static func personalRecords(in database: CKDatabase, zone: CKRecordZone.ID) async throws -> [CKRecord.ID] {
            let ids = [NativeRelatedObject.overview, .purchases].map { relatedID($0, zone: zone) }
            let results = try await database.records(for: ids, desiredKeys: [])
            return try presentRelatedIDs(ids, in: results)
        }

        static func presentRelatedIDs(
            _ ids: [CKRecord.ID], in results: [CKRecord.ID: Result<CKRecord, any Error>]
        ) throws -> [CKRecord.ID] {
            try ids.filter { id in
                guard let result = results[id] else { throw NativeSyncError.transport }
                do { _ = try result.get(); return true } catch  where isAbsent(error) { return false }
            }
        }

        static func deletePersonalRecords(in database: CKDatabase, zone: CKRecordZone.ID) async throws {
            try await CloudKitSharingAuthority.deleteReplies(in: database, of: zone)
            let ids = try await personalRecords(in: database, zone: zone)
            guard !ids.isEmpty else { return }
            let result = try await database.modifyRecords(saving: [], deleting: ids, atomically: false)
            for id in ids {
                guard let removal = result.deleteResults[id] else { throw NativeSyncError.transport }
                do { _ = try removal.get() } catch  where isAbsent(error) { continue }
            }
        }

        private func relatedRecord(
            _ object: NativeRelatedObject, space: SpaceID, includeContent: Bool
        ) async throws -> (CKDatabase, CKRecord.ID, CKRecord?) {
            let (database, id) = try await location(object, space)
            let keys = includeContent ? ["keyEpoch", "relatedAsset"] : ["keyEpoch"]
            return try await Self.relatedRequest {
                let results = try await database.records(for: [id], desiredKeys: keys)
                return (database, id, try Self.relatedRecord(in: results[id]))
            }
        }

        static func relatedRecord(in result: Result<CKRecord, any Error>?) throws -> CKRecord? {
            guard let result else { throw NativeSyncError.transport }
            do {
                let record = try result.get()
                guard record.recordType == "RelatedLedgerData" else { throw NativeSyncError.damaged }
                return record
            } catch let error as CKError where error.code == .unknownItem { return nil }
        }

        private static func relatedVersion(_ record: CKRecord) throws -> NativeRelatedVersion {
            guard let tag = record.recordChangeTag, let epoch = record["keyEpoch"] as? NSNumber,
                epoch.intValue > 0
            else { throw NativeSyncError.damaged }
            return .init(tag: tag, epoch: epoch.intValue)
        }

        public func version(_ object: NativeRelatedObject, in space: SpaceID) async throws -> NativeRelatedVersion? {
            try await relatedRecord(object, space: space, includeContent: false).2.map(Self.relatedVersion)
        }

        public func content(
            _ object: NativeRelatedObject, in space: SpaceID, version: NativeRelatedVersion
        ) async throws -> Data {
            let (_, _, record) = try await relatedRecord(object, space: space, includeContent: true)
            guard let record, try Self.relatedVersion(record) == version else {
                throw NativeSyncError.operationConflict
            }
            return try Self.relatedContent(in: record)
        }

        static func relatedContent(in record: CKRecord) throws -> Data {
            guard let asset = record["relatedAsset"] as? CKAsset, let url = asset.fileURL,
                let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size <= relatedAssetLimit
            else { throw NativeSyncError.damaged }
            let handle = try FileHandle(forReadingFrom: url)
            defer { NativeSyncTemporaryFile.close(handle) }
            var data = Data()
            while data.count <= size, let chunk = try handle.read(upToCount: min(1024 * 1024, size + 1 - data.count)),
                !chunk.isEmpty
            {
                data.append(chunk)
            }
            guard data.count == size else { throw NativeSyncError.damaged }
            return data
        }

        public func retireBlobs(
            _ ids: [UUID], in space: SpaceID, manifest: NativeRelatedVersion
        ) async throws -> NativeRelatedVersion {
            let (database, id, current) = try await relatedRecord(.attachments, space: space, includeContent: false)
            guard let current, try Self.relatedVersion(current) == manifest else {
                throw NativeSyncError.operationConflict
            }
            guard !ids.isEmpty, ids.count <= 100 else { throw NativeSyncError.damaged }
            let blobs = ids.map { Self.relatedID(.blob($0), zone: id.zoneID) }
            return try await Self.relatedRequest {
                let records = try await database.records(for: blobs, desiredKeys: [])
                let present = try Self.presentRelatedIDs(blobs, in: records)
                guard !present.isEmpty else { return manifest }
                current["cleanupStamp"] = UUID().uuidString
                let result = try await database.modifyRecords(
                    saving: [current], deleting: present, savePolicy: .ifServerRecordUnchanged, atomically: true)
                let version = try Self.savedRelatedVersion(result.saveResults[id])
                for id in present {
                    guard let deleted = result.deleteResults[id] else { throw NativeSyncError.transport }
                    _ = try deleted.get()
                }
                return version
            }
        }

        public func put(
            _ bytes: Data, object: NativeRelatedObject, in space: SpaceID, epoch: Int, replacing tag: String?
        ) async throws -> NativeRelatedVersion {
            guard bytes.count <= Self.relatedAssetLimit else { throw NativeSyncError.storageFull }
            let (database, id, previous) = try await relatedRecord(object, space: space, includeContent: false)
            guard previous?.recordChangeTag == tag else { throw NativeSyncError.operationConflict }
            let record = previous ?? CKRecord(recordType: "RelatedLedgerData", recordID: id)
            return try await Self.relatedRequest {
                try await Self.withRelatedAsset(bytes, epoch: epoch, on: record) {
                    let result = try await database.modifyRecords(
                        saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: false)
                    return try Self.savedRelatedVersion(result.saveResults[id])
                }
            }
        }

        private static func relatedRequest<Value>(_ request: () async throws -> Value) async throws -> Value {
            do {
                return try await request()
            } catch let error as CKError where error.code == .serverRecordChanged {
                throw NativeSyncError.operationConflict
            } catch let error as CKError {
                throw uploadError(error)
            }
        }

        static func withRelatedAsset<Value>(
            _ bytes: Data, epoch: Int, on record: CKRecord, save: () async throws -> Value
        ) async throws -> Value {
            guard epoch > 0 else { throw NativeSyncError.damaged }
            let file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
            defer { NativeSyncTemporaryFile.remove(file) }
            try bytes.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            record["keyEpoch"] = NSNumber(value: epoch)
            record["relatedAsset"] = CKAsset(fileURL: file)
            return try await save()
        }

        static func savedRelatedVersion(_ result: Result<CKRecord, any Error>?) throws -> NativeRelatedVersion {
            guard let result else { throw NativeSyncError.transport }
            do {
                return try relatedVersion(result.get())
            } catch let error as CKError where error.code == .serverRecordChanged {
                throw NativeSyncError.operationConflict
            } catch let error as CKError {
                throw uploadError(error)
            }
        }
    }
#endif
