#if canImport(CloudKit)
    import CloudKit
    import Foundation
    import Testing
    import VeyrandiApplication
    import VeyrandiCore

    @testable import VeyrandiIntegrations

    struct CloudKitSharingDecisionTests {
        private typealias Authority = CloudKitSharingAuthority

        private func partial(_ code: CKError.Code) -> CKError {
            let id = CKRecord.ID(recordName: "share-directory")
            return CKError(.partialFailure, userInfo: [CKPartialErrorsByItemIDKey: [id: CKError(code)]])
        }

        private func mapped(_ error: any Error) -> NativeSharingError? {
            Authority.failure(error) as? NativeSharingError
        }

        @Test func ownErrorsAndCancellationPassUnchanged() {
            #expect(mapped(NativeSharingError.alreadyOnShare) == .alreadyOnShare)
            #expect(Authority.failure(CancellationError()) is CancellationError)
        }

        @Test func cloudErrorsMapToTheStatesThatTheScreenNames() {
            #expect(mapped(CKError(.serverRecordChanged)) == .directoryChanged)
            #expect(mapped(partial(.serverRecordChanged)) == .directoryChanged)
            for code in [CKError.Code.notAuthenticated, .managedAccountRestricted, .accountTemporarilyUnavailable] {
                #expect(mapped(CKError(code)) == .accountUnavailable)
            }
            for code in [CKError.Code.permissionFailure, .tooManyParticipants] {
                #expect(mapped(CKError(code)) == .notAllowed)
            }
            let transportCodes: [CKError.Code] = [
                .networkFailure, .networkUnavailable, .quotaExceeded, .zoneNotFound, .unknownItem,
            ]
            for code in transportCodes {
                #expect(mapped(CKError(code)) == .transport)
            }
            #expect(mapped(URLError(.timedOut)) == .transport)
        }

        @Test func aDirectorySaveIsConfirmedOnlyByItsResult() {
            let record = CKRecord(recordType: "ShareDirectory", recordID: .init(recordName: "share-directory"))
            #expect(throws: Never.self) { try Authority.directorySave(.success(record)) }
            #expect(throws: NativeSharingError.transport) { try Authority.directorySave(nil) }
            #expect(throws: NativeSharingError.directoryChanged) {
                try Authority.directorySave(.failure(CKError(.serverRecordChanged)))
            }
        }

        @Test func anotherDirectorySaveFailureKeepsItsCauseForTheMapping() {
            do {
                try Authority.directorySave(.failure(CKError(.notAuthenticated)))
                Issue.record("The save must fail")
            } catch {
                #expect(mapped(error) == .accountUnavailable)
            }
        }

        @Test func theListIncludesTheOwnerAndParticipantsWithAccess() {
            let editor = Authority.listed(role: .privateUser, status: .accepted, permission: .readWrite)
            #expect(editor?.role == .editor)
            #expect(editor?.accepted == true)
            let invited = Authority.listed(role: .privateUser, status: .pending, permission: .readOnly)
            #expect(invited?.role == .viewer)
            #expect(invited?.accepted == false)
            #expect(Authority.listed(role: .owner, status: .accepted, permission: .readWrite)?.role == .owner)
            #expect(Authority.listed(role: .privateUser, status: .removed, permission: .readWrite) == nil)
            #expect(Authority.listed(role: .privateUser, status: .accepted, permission: .none) == nil)
            #expect(Authority.listed(role: .privateUser, status: .accepted, permission: .unknown) == nil)
        }

        @Test func anInvitationWithNoAccessOrForTheOwnerReadsAsRevoked() throws {
            let viewer = try Authority.invited(role: .privateUser, status: .pending, permission: .readOnly)
            #expect(viewer.role == .viewer)
            #expect(!viewer.accepted)
            #expect(try Authority.invited(role: .privateUser, status: .accepted, permission: .readWrite).accepted)
            #expect(throws: NativeSharingError.revoked) {
                try Authority.invited(role: .privateUser, status: .pending, permission: .none)
            }
            #expect(throws: NativeSharingError.revoked) {
                try Authority.invited(role: .owner, status: .accepted, permission: .readWrite)
            }
        }

        @Test func theReplyAreaIsBesideItsBookZoneWithOneShareForEachInvitation() throws {
            let space = SpaceID()
            let book = CloudKitSyncTransport.zone(space, salt: Data(repeating: 7, count: 32))
            let zone = Authority.replyZone(of: book)
            #expect(zone.zoneName == "replies-" + book.zoneName)
            #expect(zone.ownerName == book.ownerName)
            #expect(CloudKitSyncTransport.salt(of: book, spaceID: space) != nil)
            #expect(CloudKitSyncTransport.salt(of: zone, spaceID: space) == nil)
            let invitation = UUID()
            let ids = Authority.replyIDs(invitation, in: zone)
            #expect(ids.root != ids.share)
            let shared = NativeSharedZone(owner: book.ownerName, name: book.zoneName)
            #expect(Authority.isReply(ids.share, invitationID: invitation, sharedZone: shared))
            #expect(!Authority.isReply(ids.root, invitationID: invitation, sharedZone: shared))
            #expect(!Authority.isReply(ids.share, invitationID: UUID(), sharedZone: shared))
            #expect(
                !Authority.isReply(
                    ids.share, invitationID: invitation, sharedZone: .init(owner: "other", name: book.zoneName)))
            let record = CKRecord(recordType: Authority.replyType, recordID: ids.root)
            #expect(Authority.reply(record) == .init(invitationID: invitation, sealedKey: nil, savedAt: nil))
            record["sealedKey"] = Data([1])
            #expect(Authority.reply(record) == .init(invitationID: invitation, sealedKey: Data([1]), savedAt: nil))
            #expect(Authority.reply(CKRecord(recordType: "Other", recordID: ids.root)) == nil)
            #expect(Authority.reply(CKShare(rootRecord: record, shareID: ids.share)) == nil)
        }

        @Test func aPersonWhoDidNotAcceptHoldsNoRole() {
            #expect(Authority.held(status: .accepted, permission: .readWrite) == .editor)
            #expect(Authority.held(status: .accepted, permission: .readOnly) == .viewer)
            #expect(Authority.held(status: .accepted, permission: .none) == nil)
            #expect(Authority.held(status: .pending, permission: .readWrite) == nil)
            #expect(Authority.held(status: .removed, permission: .readWrite) == nil)
        }

        @Test func aViewerReadsAndEveryOtherRoleWrites() {
            #expect(Authority.permission(.viewer) == .readOnly)
            #expect(Authority.permission(.editor) == .readWrite)
            #expect(Authority.role(.readOnly) == .viewer)
            #expect(Authority.role(.readWrite) == .editor)
        }
    }
#endif
