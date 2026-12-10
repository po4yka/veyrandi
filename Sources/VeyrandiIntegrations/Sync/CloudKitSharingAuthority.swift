#if canImport(CloudKit)
    import CloudKit
    public import Foundation
    public import VeyrandiApplication
    public import VeyrandiCore

    public struct CloudKitSharingAuthority: NativeSharingAuthority {
        private static let directoryType = "ShareDirectory"
        private static let directoryName = "share-directory"
        private let identifier: String

        public init(containerIdentifier: String = CloudKitSyncTransport.containerIdentifier) {
            identifier = containerIdentifier
        }

        private var container: CKContainer { CKContainer(identifier: identifier) }

        private func database(sharedZone: NativeSharedZone?) -> CKDatabase {
            sharedZone == nil ? container.privateCloudDatabase : container.sharedCloudDatabase
        }

        private func zone(_ spaceID: SpaceID, owner: NativeSharedZone?) async throws -> CKRecordZone.ID {
            if let owner { return .init(zoneName: owner.name, ownerName: owner.owner) }
            guard let entry = try await CloudKitSyncTransport.entry(spaceID, in: container.privateCloudDatabase),
                let key = try CloudKitSyncTransport.key(in: entry)
            else { throw CKError(.zoneNotFound) }
            return CloudKitSyncTransport.zone(spaceID, generation: key.generation)
        }

        private func shareID(_ spaceID: SpaceID, owner: NativeSharedZone?) async throws -> CKRecord.ID {
            try await .init(recordName: CKRecordNameZoneWideShare, zoneID: zone(spaceID, owner: owner))
        }

        private func share(spaceID: SpaceID, sharedZone: NativeSharedZone? = nil) async throws -> CKShare? {
            do {
                return try await database(sharedZone: sharedZone).record(for: shareID(spaceID, owner: sharedZone))
                    as? CKShare
            } catch  where CloudKitSyncTransport.isAbsent(error) {
                return nil
            }
        }

        private func save(_ share: CKShare) async throws -> CKShare {
            let result = try await container.privateCloudDatabase.modifyRecords(
                saving: [share], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true)
            guard let saved = try result.saveResults[share.recordID]?.get() as? CKShare else {
                throw NativeSharingError.transport
            }
            return saved
        }

        public func participants(spaceID: SpaceID, sharedZone: NativeSharedZone?) async throws
            -> [NativeShareParticipant]
        {
            try await mapped {
                guard let share = try await share(spaceID: spaceID, sharedZone: sharedZone) else { return [] }
                let current =
                    sharedZone == nil ? share.owner.participantID : share.currentUserParticipant?.participantID
                return share.participants.compactMap { Self.person($0, current: current) }
            }
        }

        public func addParticipant(
            _ contact: NativeSharingContact, role: NativeSpaceRole, spaceID: SpaceID
        ) async throws -> (participantID: String, shareURL: URL) {
            try await mapped {
                let person: CKShare.Participant
                do {
                    switch contact.kind {
                    case .email: person = try await container.shareParticipant(forEmailAddress: contact.value)
                    case .phone: person = try await container.shareParticipant(forPhoneNumber: contact.value)
                    }
                } catch let error as CKError where error.code == .unknownItem {
                    throw NativeSharingError.contactNotFound
                }
                let current: CKShare
                if let existing = try await share(spaceID: spaceID) {
                    current = existing
                } else {
                    current = try await CKShare(recordZoneID: zone(spaceID, owner: nil))
                }
                current.publicPermission = .none
                guard !current.participants.contains(where: { Self.isSamePerson($0, person) }) else {
                    throw NativeSharingError.alreadyOnShare
                }
                person.role = .privateUser
                person.permission = Self.permission(role)
                current.addParticipant(person)
                let saved = try await save(current)
                guard let url = saved.url,
                    let added = saved.participants.first(where: { Self.isSamePerson($0, person) })
                else { throw NativeSharingError.transport }
                return (added.participantID, url)
            }
        }

        private static func isSamePerson(_ lhs: CKShare.Participant, _ rhs: CKShare.Participant) -> Bool {
            if let left = lhs.userIdentity.userRecordID, let right = rhs.userIdentity.userRecordID {
                return left == right
            }
            guard let left = lhs.userIdentity.lookupInfo, let right = rhs.userIdentity.lookupInfo else { return false }
            return (left.emailAddress != nil && left.emailAddress == right.emailAddress)
                || (left.phoneNumber != nil && left.phoneNumber == right.phoneNumber)
        }

        public func setRole(_ role: NativeSpaceRole, participantID: String, spaceID: SpaceID) async throws {
            try await mapped {
                guard let share = try await share(spaceID: spaceID),
                    let person = share.participants.first(where: { $0.participantID == participantID })
                else { throw NativeSharingError.transport }
                person.permission = Self.permission(role)
                _ = try await save(share)
            }
        }

        public func removeParticipant(_ participantID: String, spaceID: SpaceID) async throws {
            try await mapped {
                guard let share = try await share(spaceID: spaceID),
                    let person = share.participants.first(where: { $0.participantID == participantID })
                else { return }
                share.removeParticipant(person)
                _ = try await save(share)
            }
        }

        public func directory(spaceID: SpaceID, sharedZone: NativeSharedZone?) async throws -> NativeShareDirectory? {
            return try await mapped {
                do {
                    let id = try await CKRecord.ID(
                        recordName: Self.directoryName, zoneID: zone(spaceID, owner: sharedZone))
                    let record = try await database(sharedZone: sharedZone).record(for: id)
                    guard let body = record["body"] as? Data else { throw NativeSharingError.transport }
                    var directory = try JSONDecoder().decode(NativeShareDirectory.self, from: body)
                    directory.serverVersion = Self.version(of: record)
                    return directory
                } catch  where CloudKitSyncTransport.isAbsent(error) {
                    return nil
                }
            }
        }

        public func saveDirectory(_ directory: NativeShareDirectory, spaceID: SpaceID) async throws {
            try await mapped {
                let id = try await CKRecord.ID(recordName: Self.directoryName, zoneID: zone(spaceID, owner: nil))
                let record =
                    try directory.serverVersion.map(Self.record(version:))
                    ?? CKRecord(recordType: Self.directoryType, recordID: id)
                record["body"] = try JSONEncoder().encode(directory)
                let result = try await container.privateCloudDatabase.modifyRecords(
                    saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true)
                try Self.directorySave(result.saveResults[record.recordID])
            }
        }

        private static func version(of record: CKRecord) -> Data {
            let coder = NSKeyedArchiver(requiringSecureCoding: true)
            record.encodeSystemFields(with: coder)
            coder.finishEncoding()
            return coder.encodedData
        }

        private static func record(version: Data) throws -> CKRecord {
            let coder = try NSKeyedUnarchiver(forReadingFrom: version)
            coder.requiresSecureCoding = true
            defer { coder.finishDecoding() }
            guard let record = CKRecord(coder: coder) else { throw NativeSharingError.transport }
            return record
        }

        public func preview(shareURL: URL) async throws -> NativeSharePreview {
            try await mapped {
                let metadata = try await metadata(shareURL)
                let invitation = try Self.invited(
                    role: metadata.participantRole, status: metadata.participantStatus,
                    permission: metadata.participantPermission)
                let name = metadata.ownerIdentity.nameComponents.map {
                    PersonNameComponentsFormatter.localizedString(from: $0, style: .default)
                }
                return .init(role: invitation.role, accepted: invitation.accepted, ownerName: name)
            }
        }

        public func accept(shareURL: URL) async throws -> NativeSharedZone {
            try await mapped {
                let share = try await container.accept(try await metadata(shareURL))
                let zone = share.recordID.zoneID
                return .init(owner: zone.ownerName, name: zone.zoneName)
            }
        }

        public func currentRole(spaceID: SpaceID, sharedZone: NativeSharedZone) async throws -> NativeSpaceRole? {
            try await mapped {
                do {
                    let share = try await container.sharedCloudDatabase.record(for: shareID(spaceID, owner: sharedZone))
                    guard let person = (share as? CKShare)?.currentUserParticipant else { return nil }
                    return Self.held(status: person.acceptanceStatus, permission: person.permission)
                } catch  where CloudKitSyncTransport.isAbsent(error) {
                    return nil
                }
            }
        }

        public func leave(spaceID: SpaceID, sharedZone: NativeSharedZone) async throws {
            try await mapped {
                do {
                    _ = try await container.sharedCloudDatabase.deleteRecord(
                        withID: shareID(spaceID, owner: sharedZone))
                } catch  where CloudKitSyncTransport.isAbsent(error) {
                    return
                }
            }
        }

    }

    extension CloudKitSharingAuthority {
        private func metadata(_ url: URL) async throws -> CKShare.Metadata {
            do {
                return try await container.shareMetadata(for: url)
            } catch  where CloudKitSyncTransport.isAbsent(error) {
                throw NativeSharingError.revoked
            }
        }

        private func mapped<Value>(_ work: () async throws -> Value) async throws -> Value {
            do { return try await work() } catch { throw Self.failure(error) }
        }

        static func failure(_ error: any Error) -> any Error {
            if error is NativeSharingError || error is CancellationError { return error }
            switch CloudKitSyncTransport.zoneError(error)?.code {
            case .serverRecordChanged: return NativeSharingError.directoryChanged
            case .notAuthenticated, .managedAccountRestricted, .accountTemporarilyUnavailable:
                return NativeSharingError.accountUnavailable
            case .permissionFailure, .tooManyParticipants: return NativeSharingError.notAllowed
            default: return NativeSharingError.transport
            }
        }

        private static func person(_ participant: CKShare.Participant, current: String?) -> NativeShareParticipant? {
            guard
                let listed = listed(
                    role: participant.role, status: participant.acceptanceStatus, permission: participant.permission)
            else { return nil }
            let lookup = participant.userIdentity.lookupInfo
            let name =
                participant.userIdentity.nameComponents.map {
                    PersonNameComponentsFormatter.localizedString(from: $0, style: .default)
                } ?? lookup?.emailAddress ?? lookup?.phoneNumber
            return .init(
                id: participant.participantID, name: name, role: listed.role, accepted: listed.accepted,
                isCurrentUser: participant.participantID == current)
        }
    }
#endif
