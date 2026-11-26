#if canImport(CloudKit)
    import CloudKit
    import Foundation
    import Testing
    import VeyrandiApplication

    @testable import VeyrandiIntegrations

    struct CloudKitUploadFailureTests {
        @Test func fullICloudStorageIsItsOwnState() {
            #expect(CloudKitSyncTransport.uploadFailure(codes: [.quotaExceeded]) == .storageFull)
            #expect(CloudKitSyncTransport.uploadFailure(codes: [.serverRecordChanged, .quotaExceeded]) == .storageFull)
        }

        @Test func otherFailuresKeepTheirMeaning() {
            #expect(CloudKitSyncTransport.uploadFailure(codes: []) == nil)
            #expect(CloudKitSyncTransport.uploadFailure(codes: [.serverRecordChanged]) == nil)
            #expect(CloudKitSyncTransport.uploadFailure(codes: [.networkUnavailable]) == nil)
        }
    }

    struct CloudKitRelatedAssetTests {
        private typealias Transport = CloudKitSyncTransport

        @Test func assetsExistDuringUploadAndAreRemovedAfterEitherOutcome() async throws {
            let bytes = Data("sealed test content".utf8)
            for fail in [false, true] {
                let record = CKRecord(recordType: "RelatedLedgerData")
                var staged: URL?
                do {
                    try await Transport.withRelatedAsset(bytes, epoch: 2, on: record) {
                        let asset = try #require(record["relatedAsset"] as? CKAsset)
                        staged = asset.fileURL
                        #expect(try Transport.relatedContent(in: record) == bytes)
                        #expect(record["keyEpoch"] as? Int == 2)
                        if fail { throw NativeSyncError.storageFull }
                    }
                    #expect(!fail)
                } catch NativeSyncError.storageFull { #expect(fail) }
                let file = try #require(staged)
                #expect(!FileManager.default.fileExists(atPath: file.path))
            }
        }

        @Test func malformedAssetsAndUnversionedWritesCannotBecomeReceipts() async throws {
            let record = CKRecord(recordType: "RelatedLedgerData")
            #expect(throws: NativeSyncError.damaged) { try Transport.relatedContent(in: record) }
            await #expect(throws: NativeSyncError.damaged) {
                try await Transport.withRelatedAsset(Data(), epoch: 0, on: record) { Issue.record("Unexpected upload") }
            }
            let file = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: file) }
            try Data().write(to: file)
            let handle = try FileHandle(forWritingTo: file)
            try handle.truncate(atOffset: 64 * 1024 * 1024 + 1)
            try handle.close()
            record["relatedAsset"] = CKAsset(fileURL: file)
            #expect(throws: NativeSyncError.damaged) { try Transport.relatedContent(in: record) }
            #expect(throws: NativeSyncError.damaged) { try Transport.savedRelatedVersion(.success(record)) }
            #expect(throws: NativeSyncError.transport) { try Transport.savedRelatedVersion(nil) }
            #expect(throws: NativeSyncError.operationConflict) {
                try Transport.savedRelatedVersion(.failure(CKError(.serverRecordChanged)))
            }
            #expect(throws: NativeSyncError.storageFull) {
                try Transport.savedRelatedVersion(.failure(CKError(.quotaExceeded)))
            }
        }

        @Test func relatedDeletionsRequireAnOutcomeForEveryID() throws {
            let kept = CKRecord(recordType: "RelatedLedgerData")
            let absent = CKRecord.ID(recordName: "already-removed")
            let ids = [kept.recordID, absent]
            let rows: [CKRecord.ID: Result<CKRecord, any Error>] = [
                kept.recordID: .success(kept), absent: .failure(CKError(.unknownItem)),
            ]
            #expect(try Transport.presentRelatedIDs(ids, in: rows) == [kept.recordID])
            #expect(try Transport.relatedRecord(in: rows[kept.recordID])?.recordID == kept.recordID)
            #expect(try Transport.relatedRecord(in: rows[absent]) == nil)
            #expect(throws: NativeSyncError.transport) { try Transport.presentRelatedIDs(ids, in: [:]) }
            #expect(throws: NativeSyncError.transport) { try Transport.relatedRecord(in: nil) }
            #expect(throws: NativeSyncError.damaged) {
                try Transport.relatedRecord(in: .success(CKRecord(recordType: "SyncKey")))
            }
            #expect(throws: CKError.self) {
                try Transport.presentRelatedIDs([absent], in: [absent: .failure(CKError(.networkFailure))])
            }
        }
    }
#endif
