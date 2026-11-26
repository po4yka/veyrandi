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
            let zone = try await activeZone(space)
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
            return try ids.filter { id in
                guard let result = results[id] else { throw NativeSyncError.transport }
                do { _ = try result.get(); return true } catch  where isAbsent(error) { return false }
            }
        }

        static func deletePersonalRecords(in database: CKDatabase, zone: CKRecordZone.ID) async throws {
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
            let results = try await database.records(for: [id], desiredKeys: keys)
            guard let result = results[id] else { throw NativeSyncError.transport }
            do {
                let record = try result.get()
                guard record.recordType == "RelatedLedgerData" else { throw NativeSyncError.damaged }
                return (database, id, record)
            } catch let error as CKError where error.code == .unknownItem { return (database, id, nil) }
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
            guard let asset = record["relatedAsset"] as? CKAsset, let url = asset.fileURL,
                let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size <= Self.relatedAssetLimit
            else { throw NativeSyncError.damaged }
            return try Data(contentsOf: url, options: .mappedIfSafe)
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
            let records = try await database.records(for: blobs, desiredKeys: [])
            let present = try blobs.filter { id in
                guard let result = records[id] else { throw NativeSyncError.transport }
                do { _ = try result.get(); return true } catch  where Self.isAbsent(error) { return false }
            }
            guard !present.isEmpty else { return manifest }
            current["cleanupStamp"] = UUID().uuidString
            let result = try await database.modifyRecords(
                saving: [current], deleting: present, savePolicy: .ifServerRecordUnchanged, atomically: true)
            guard let outcome = result.saveResults[id] else { throw NativeSyncError.transport }
            for id in present {
                guard let deleted = result.deleteResults[id] else { throw NativeSyncError.transport }
                _ = try deleted.get()
            }
            return try Self.relatedVersion(outcome.get())
        }

        public func put(
            _ bytes: Data, object: NativeRelatedObject, in space: SpaceID, epoch: Int, replacing tag: String?
        ) async throws -> NativeRelatedVersion {
            guard bytes.count <= Self.relatedAssetLimit else { throw NativeSyncError.storageFull }
            let (database, id, previous) = try await relatedRecord(object, space: space, includeContent: false)
            guard previous?.recordChangeTag == tag else { throw NativeSyncError.operationConflict }
            let record = previous ?? CKRecord(recordType: "RelatedLedgerData", recordID: id)
            let file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: file) }
            try bytes.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            record["keyEpoch"] = NSNumber(value: epoch)
            record["relatedAsset"] = CKAsset(fileURL: file)
            let result = try await database.modifyRecords(
                saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: false)
            guard let outcome = result.saveResults[id] else { throw NativeSyncError.transport }
            do {
                return try Self.relatedVersion(outcome.get())
            } catch let error as CKError where error.code == .serverRecordChanged {
                throw NativeSyncError.operationConflict
            }
        }
    }
#endif
