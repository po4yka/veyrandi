#if canImport(CloudKit)
    import CloudKit
    import Foundation
    import Testing
    import VeyrandiApplication
    import VeyrandiCore

    @testable import VeyrandiIntegrations

    struct CloudKitSyncDecisionTests {
        private typealias Transport = CloudKitSyncTransport
        private typealias Page = CloudKitSyncTransport.ZonePage<Int>

        @Test(arguments: [CKDatabase.Scope.private, .shared])
        func bothDatabasesRequestSilentChangesEvenIfOneSaveFails(failing: CKDatabase.Scope) async {
            var requested: [CKDatabase.Scope: String] = [:]
            await #expect(throws: NativeSyncError.transport) {
                try await Transport.registerSubscriptions { scope, subscription in
                    requested[scope] = subscription.subscriptionID
                    #expect(subscription.notificationInfo?.shouldSendContentAvailable == true)
                    #expect(subscription.notificationInfo?.alertBody == nil)
                    if scope == failing { throw NativeSyncError.transport }
                }
            }
            #expect(requested == [.private: "veyrandi-sync-changes", .shared: "veyrandi-shared-changes"])
        }

        private let space = SpaceID(UUID())
        private let zone = CKRecordZone.ID(zoneName: "book-test", ownerName: CKCurrentUserDefaultName)

        private func record(_ name: String = UUID().uuidString, type: String = "SyncEnvelope") -> CKRecord {
            let record = CKRecord(recordType: type, recordID: .init(recordName: name, zoneID: zone))
            record["format"] = "command-1"
            record["epoch"] = 3
            record["sealed"] = Data([1, 2, 3])
            return record
        }

        private func partial(_ codes: [CKError.Code]) -> CKError {
            var items: [AnyHashable: any Error] = [:]
            for (index, code) in codes.enumerated() {
                items[CKRecord.ID(recordName: "item-\(index)", zoneID: zone)] = CKError(code)
            }
            return CKError(.partialFailure, userInfo: [CKPartialErrorsByItemIDKey: items])
        }

        private func envelope(_ record: CKRecord, _ object: UUID) throws -> NativeSyncEnvelope {
            try Transport.envelope(record, object: object, spaceID: space, creator: nil, writer: nil)
        }

        @Test func privateDocumentsUseTheAccountDefaultZoneEvenForASharedBook() {
            for object in [NativeRelatedObject.purchases, .overview] {
                let id = Transport.relatedID(object, zone: zone)
                #expect(id.zoneID == CKRecordZone.default().zoneID)
                #expect(id.recordName.contains(zone.zoneName))
            }
            for object in [NativeRelatedObject.life, .attachments, .blob(UUID())] {
                #expect(Transport.relatedID(object, zone: zone).zoneID == zone)
            }
        }

        @Test func explicitCopySaltsDoNotChangeTheBookOrTheShareIdentity() async throws {
            let transport = Transport()
            let oldSalt = Data(repeating: 1, count: 32)
            let newSalt = Data(repeating: 2, count: 32)
            let oldCopy = try #require(transport.scoped(to: oldSalt) as? Transport)
            let newCopy = try #require(transport.scoped(to: newSalt) as? Transport)
            let old = try await oldCopy.dataZone(space, salt: oldCopy.relatedSalt)
            let next = try await newCopy.dataZone(space, salt: newCopy.relatedSalt)
            #expect(old.ownerName == CKCurrentUserDefaultName)
            #expect(next.ownerName == old.ownerName)
            #expect(next != old)
            #expect(try await oldCopy.dataZone(space, salt: oldCopy.relatedSalt) == old)
            let share = NativeSharedZone(owner: "synthetic-owner", name: "synthetic-book")
            let member = Transport(sharedZone: share)
            let sharedZone = try await member.dataZone(space, salt: newSalt)
            #expect(sharedZone == CKRecordZone.ID(zoneName: share.name, ownerName: share.owner))
        }

        @Test func aRecordThatChangedOnTheServerIsReportedAndNotAcknowledged() throws {
            let saved = record()
            let known = record()
            let acknowledged = try Transport.acknowledged([
                saved.recordID: .success(saved),
                known.recordID: .failure(CKError(.serverRecordChanged)),
            ])
            #expect(acknowledged.written == [try #require(UUID(uuidString: saved.recordID.recordName))])
            #expect(acknowledged.changed == [try #require(UUID(uuidString: known.recordID.recordName))])
        }

        @Test(arguments: [CKError.Code.zoneBusy, .requestRateLimited, .permissionFailure, .networkFailure])
        func aRecordFailureStopsTheUpload(code: CKError.Code) {
            let saved = record()
            let refused = record()
            #expect(throws: NativeSyncError.transport) {
                try Transport.acknowledged([
                    saved.recordID: .success(saved), refused.recordID: .failure(CKError(code)),
                ])
            }
        }

        @Test func oneRecordOverTheQuotaMakesTheWholeUploadStorageFull() {
            let saved = record()
            let refused = record()
            #expect(throws: NativeSyncError.storageFull) {
                try Transport.acknowledged([
                    saved.recordID: .success(saved), refused.recordID: .failure(CKError(.quotaExceeded)),
                ])
            }
        }

        @Test func aSavedRecordWithANameThatIsNoCommandIsNotAcknowledged() throws {
            let key = record("book-key", type: "SyncKey")
            #expect(try Transport.acknowledged([key.recordID: .success(key)]).written.isEmpty)
        }

        @Test(arguments: [CKError.Code.zoneNotFound, .userDeletedZone])
        func recordsRefusedBecauseTheZoneIsGoneReportTheRemovedCopy(code: CKError.Code) {
            let first = record()
            let second = record()
            #expect(throws: NativeSyncError.cloudCopyRemoved) {
                try Transport.acknowledged([
                    first.recordID: .failure(CKError(code)), second.recordID: .failure(CKError(code)),
                ])
            }
        }

        @Test func aFailedUploadRequestMapsToTheStateOfTheEngine() {
            #expect(Transport.uploadError(NativeSyncError.storageFull) == .storageFull)
            #expect(Transport.uploadError(CKError(.zoneNotFound)) == .cloudCopyRemoved)
            #expect(Transport.uploadError(CKError(.userDeletedZone)) == .cloudCopyRemoved)
            #expect(Transport.uploadError(partial([.zoneNotFound])) == .cloudCopyRemoved)
            #expect(Transport.uploadError(CKError(.quotaExceeded)) == .storageFull)
            #expect(Transport.uploadError(CKError(.networkUnavailable)) == .transport)
            #expect(Transport.uploadError(CKError(.limitExceeded)) == .transport)
            #expect(Transport.uploadError(URLError(.timedOut)) == .transport)
        }

        @Test func aKeyRecordThatChangedAfterTheReadIsNotSaved() {
            #expect(throws: NativeSyncError.keyRecordChanged) {
                try Transport.keySave(.failure(CKError(.serverRecordChanged)))
            }
            #expect(throws: NativeSyncError.transport) { try Transport.keySave(.failure(CKError(.networkFailure))) }
            #expect(throws: Never.self) { try Transport.keySave(.success(record("book-key", type: "SyncKey"))) }
        }

        @Test func deletingAnOldGenerationKeepsTheReplacementZoneAndKey() throws {
            let entry = CKRecord(recordType: "SyncKey", recordID: Transport.entryID(space))
            entry["phase"] = "active"
            entry["salt"] = Data(repeating: 3, count: 32)
            entry["sealed"] = Data(repeating: 7, count: 60)
            let storedKey = try Transport.key(in: entry)
            let current = try #require(storedKey)
            let old = NativeSyncKeyRecord(salt: Data(repeating: 2, count: 32), sealed: Data())
            #expect(
                Transport.zone(space, generation: old.generation)
                    != Transport.zone(space, generation: current.generation))
            #expect(Transport.zone(space, generation: current.generation, owner: "account-a").ownerName == "account-a")
            #expect(try !Transport.retire(entry, generation: old.generation))
            #expect(try Transport.key(in: entry) == current)
            #expect(try Transport.retire(entry, generation: current.generation))
            #expect(try Transport.key(in: entry) == nil)
            #expect(entry["sealed"] == nil && entry["salt"] == nil)
        }

        @Test func aKeySaveWithNoResultIsNotConfirmed() {
            #expect(throws: NativeSyncError.transport) { try Transport.keySave(nil) }
        }

        @Test func pagesAreReadUntilNoMoreComeAndTheLastTokenIsKept() async throws {
            let first = record()
            let second = record()
            var asked: [Int?] = []
            let result = try await Transport.collect(after: 7) { token in
                asked.append(token)
                return token == 7
                    ? Page(records: [first.recordID: .success(first)], token: 8, moreComing: true)
                    : Page(records: [second.recordID: .success(second)], token: 9, moreComing: false)
            } envelope: {
                try envelope($0, $1)
            }
            #expect(asked == [7, 8])
            #expect(result.token == 9)
            #expect(
                Set(result.envelopes.map(\.header.objectID.uuidString)) == [
                    first.recordID.recordName, second.recordID.recordName,
                ])
        }

        @Test func theKeyRecordAndOtherRecordTypesAreNotCommands() async throws {
            let key = record("book-key", type: "SyncKey")
            let other = record(type: "ShareDirectory")
            let result = try await Transport.collect(after: nil as Int?) { _ in
                Page(
                    records: [key.recordID: .success(key), other.recordID: .success(other)], token: 1,
                    moreComing: false)
            } envelope: {
                try envelope($0, $1)
            }
            #expect(result.envelopes.isEmpty)
            #expect(result.token == 1)
        }

        @Test func aRecordThatFailedToArriveStopsTheFetchBeforeTheTokenMoves() async {
            let good = record()
            let lost = record()
            await #expect(throws: NativeSyncError.transport) {
                _ = try await Transport.collect(after: 1) { _ in
                    Page(
                        records: [good.recordID: .success(good), lost.recordID: .failure(CKError(.networkFailure))],
                        token: 2, moreComing: false)
                } envelope: {
                    try envelope($0, $1)
                }
            }
        }

        @Test func aFailureOnALaterPageGivesNoPartResult() async {
            let first = record()
            await #expect(throws: NativeSyncError.transport) {
                _ = try await Transport.collect(after: 1) { token -> Page in
                    guard token == 1 else { throw CKError(.networkUnavailable) }
                    return Page(records: [first.recordID: .success(first)], token: 2, moreComing: true)
                } envelope: {
                    try envelope($0, $1)
                }
            }
        }

        @Test(arguments: [CKError.Code.zoneNotFound, .userDeletedZone])
        func aZoneThatIsGoneReportsTheRemovedCopy(code: CKError.Code) async {
            await #expect(throws: NativeSyncError.cloudCopyRemoved) {
                _ = try await Transport.collect(after: 1) { _ -> Page in
                    throw CKError(code)
                } envelope: {
                    try envelope($0, $1)
                }
            }
        }

        @Test func aFailedAccountLookupIsATransportFailure() async {
            let first = record()
            await #expect(throws: NativeSyncError.transport) {
                _ = try await Transport.collect(after: 1) { _ in
                    Page(records: [first.recordID: .success(first)], token: 2, moreComing: false)
                } envelope: { _, _ in
                    throw CKError(.notAuthenticated)
                }
            }
        }

        @Test func anExpiredTokenStartsOnceFromTheBeginning() async throws {
            var asked: [Int?] = []
            let value = try await Transport.restarting(after: 5) { token -> String in
                asked.append(token)
                return try await Transport.collect(after: token) { token -> Page in
                    if token != nil { throw CKError(.changeTokenExpired) }
                    return Page(records: [:], token: 1, moreComing: false)
                } envelope: {
                    try envelope($0, $1)
                }.token.map(String.init) ?? "none"
            }
            #expect(asked == [5, nil])
            #expect(value == "1")
        }

        @Test func aTokenThatExpiresAgainIsATransportFailure() async {
            var runs = 0
            await #expect(throws: NativeSyncError.transport) {
                try await Transport.restarting(after: 5) { _ -> Int in
                    runs += 1
                    throw CKError(.changeTokenExpired)
                }
            }
            #expect(runs == 2)
        }

        @Test func anotherFailureDoesNotStartAgain() async {
            var runs = 0
            await #expect(throws: NativeSyncError.cloudCopyRemoved) {
                try await Transport.restarting(after: 5) { _ -> Int in
                    runs += 1
                    throw NativeSyncError.cloudCopyRemoved
                }
            }
            #expect(runs == 1)
        }

        @Test func aRecordBecomesAnEnvelopeWithItsHeaderFields() throws {
            let source = record()
            let object = UUID()
            let result = try Transport.envelope(source, object: object, spaceID: space, creator: "a", writer: "b")
            #expect(result.header == NativeSyncHeader(spaceID: space, objectID: object, epoch: 3, format: "command-1"))
            #expect(result.sealed == Data([1, 2, 3]))
            #expect(result.creator == "a")
            #expect(result.writer == "b")
        }

        @Test func largeCiphertextUsesOneAssetAndAnUnavailableFileCanRetry() throws {
            let id = UUID()
            let source = record(id.uuidString)
            source["format"] = NativeSyncHeader.format
            source["sealed"] = nil
            let bytes = Data(repeating: 9, count: NativeSyncEnvelope.inlineLimit + 1)
            let staging = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: staging) }
            try Transport.setCiphertext(bytes, on: source, staging: staging)
            #expect(source["sealed"] == nil)
            #expect(try envelope(source, id).sealed == bytes)
            let asset = try #require(source["sealedAsset"] as? CKAsset)
            try FileManager.default.removeItem(at: #require(asset.fileURL))
            #expect(throws: (any Error).self) { try envelope(source, id) }
        }

        @Test func anOversizedAssetIsUnreadableWithoutBeingRead() throws {
            let id = UUID()
            let source = record(id.uuidString)
            source["format"] = NativeSyncHeader.format
            source["sealed"] = nil
            let staging = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: staging) }
            try FileManager.default.createDirectory(at: staging, withIntermediateDirectories: true)
            let url = staging.appending(path: "oversized")
            #expect(FileManager.default.createFile(atPath: url.path, contents: nil))
            let handle = try FileHandle(forWritingTo: url)
            try handle.truncate(atOffset: UInt64(NativeSyncEnvelope.assetLimit + 1))
            try handle.close()
            source["sealedAsset"] = CKAsset(fileURL: url)
            let header = NativeSyncHeader(spaceID: space, objectID: id, epoch: 3, format: NativeSyncHeader.format)
            #expect(try envelope(source, id) == .unreadable(header: header))
        }

        @Test func aRecordWithMissingOrOversizedFieldsIsUnreadableAndNotSkipped() throws {
            let object = UUID()
            let empty = CKRecord(
                recordType: "SyncEnvelope", recordID: .init(recordName: object.uuidString, zoneID: zone))
            let header = NativeSyncHeader(spaceID: space, objectID: object, epoch: 0, format: "")
            #expect(try envelope(empty, object) == .unreadable(header: header))

            let large = record(object.uuidString)
            large["sealed"] = Data(count: NativeSyncEnvelope.inlineLimit + 1)
            let largeHeader = NativeSyncHeader(spaceID: space, objectID: object, epoch: 3, format: "command-1")
            #expect(try envelope(large, object) == .unreadable(header: largeHeader))
        }

        @Test func thePlaceholderOfTheCurrentUserBecomesTheRealAccountName() {
            let mine = Transport.accounts(creator: CKCurrentUserDefaultName, writer: "_other", own: "_me")
            #expect(mine.creator == "_me")
            #expect(mine.writer == "_other")
            let unknown = Transport.accounts(creator: nil, writer: CKCurrentUserDefaultName, own: nil)
            #expect(unknown.creator == nil)
            #expect(unknown.writer == nil)
        }

        @Test func aPartialFailureReadsAsTheErrorOfItsItem() {
            #expect(Transport.zoneError(partial([.zoneNotFound]))?.code == .zoneNotFound)
            #expect(Transport.zoneError(CKError(.networkFailure))?.code == .networkFailure)
            #expect(Transport.zoneError(URLError(.timedOut)) == nil)
        }

        @Test func aPartialFailureWithDifferentItemErrorsIsNotAnAbsentZone() {
            for _ in 0..<20 {
                let mixed = partial([.unknownItem, .networkFailure, .serverRecordChanged, .zoneBusy])
                #expect(!Transport.isAbsent(mixed))
                #expect(Transport.copyFailure(for: mixed) == .unknown)
            }
        }

        @Test func absenceIsAZoneOrRecordThatIsGone() {
            for code in [CKError.Code.zoneNotFound, .userDeletedZone, .unknownItem] {
                #expect(Transport.isAbsent(CKError(code)))
            }
            for code in [CKError.Code.networkFailure, .notAuthenticated, .serverRecordChanged, .changeTokenExpired] {
                #expect(!Transport.isAbsent(CKError(code)))
            }
            #expect(!Transport.isAbsent(NativeSyncError.transport))
        }

        @Test func aDeletionThatWasNotConfirmedReadsByItsCause() {
            #expect(Transport.copyFailure(for: NativeSyncCopyFailure.denied) == .denied)
            for code in [CKError.Code.networkUnavailable, .serviceUnavailable, .requestRateLimited, .zoneBusy] {
                #expect(Transport.copyFailure(for: CKError(code)) == .waiting)
            }
            for code in [
                CKError.Code.notAuthenticated, .managedAccountRestricted, .permissionFailure,
                .accountTemporarilyUnavailable,
            ] { #expect(Transport.copyFailure(for: CKError(code)) == .denied) }
            for code in [CKError.Code.networkFailure, .serverResponseLost, .operationCancelled, .internalError] {
                #expect(Transport.copyFailure(for: CKError(code)) == .unknown)
            }
            #expect(Transport.copyFailure(for: URLError(.timedOut)) == .unknown)
            #expect(Transport.copyFailure(for: CKError(.quotaExceeded)) == .failed)
            #expect(Transport.copyFailure(for: partial([.zoneBusy])) == .waiting)
        }
    }
#endif
