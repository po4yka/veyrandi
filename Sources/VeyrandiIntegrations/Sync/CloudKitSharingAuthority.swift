#if canImport(CloudKit)
    import CloudKit
    public import Foundation
    public import VeyrandiApplication
    public import VeyrandiCore

    /// One zone-wide `CKShare` per shared book. The share has no public permission: iCloud admits only people that the
    /// owner named, with read-only or read-write permission, and enforces this for every client. The directory record
    /// holds only sealed keys and terms. iCloud sees who is on the share, as it must, and no financial content.
    public struct CloudKitSharingAuthority: NativeSharingAuthority {
        private static let directoryType = "ShareDirectory"
        private static let directoryName = "share-directory"
        private let identifier: String

        public init(containerIdentifier: String = CloudKitSyncTransport.containerIdentifier) {
            identifier = containerIdentifier
        }

        private var container: CKContainer { CKContainer(identifier: identifier) }

        private func database(zoneOwner: String?) -> CKDatabase {
            zoneOwner == nil ? container.privateCloudDatabase : container.sharedCloudDatabase
        }

        private func zone(_ spaceID: SpaceID, owner: String?) -> CKRecordZone.ID {
            .init(zoneName: "book-" + spaceID.rawValue.uuidString, ownerName: owner ?? CKCurrentUserDefaultName)
        }

        private func shareID(_ spaceID: SpaceID, owner: String?) -> CKRecord.ID {
            .init(recordName: CKRecordNameZoneWideShare, zoneID: zone(spaceID, owner: owner))
        }

        private func share(spaceID: SpaceID) async throws -> CKShare? {
            do {
                return try await container.privateCloudDatabase.record(for: shareID(spaceID, owner: nil)) as? CKShare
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

        public func participants(spaceID: SpaceID) async throws -> [NativeShareParticipant] {
            try await mapped {
                guard let share = try await share(spaceID: spaceID) else { return [] }
                return share.participants.compactMap(Self.person)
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
                    current = CKShare(recordZoneID: zone(spaceID, owner: nil))
                }
                current.publicPermission = .none
                guard !current.participants.contains(where: { Self.isSamePerson($0, person) }) else {
                    throw NativeSharingError.alreadyOnShare
                }
                person.role = .privateUser
                person.permission = Self.permission(role)
                current.addParticipant(person)
                let saved = try await save(current)
                // The saved share is the one that names this person for later requests.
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

        public func directory(spaceID: SpaceID, zoneOwner: String?) async throws -> NativeShareDirectory? {
            let id = CKRecord.ID(recordName: Self.directoryName, zoneID: zone(spaceID, owner: zoneOwner))
            return try await mapped {
                do {
                    let record = try await database(zoneOwner: zoneOwner).record(for: id)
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
            let id = CKRecord.ID(recordName: Self.directoryName, zoneID: zone(spaceID, owner: nil))
            try await mapped {
                let record =
                    try directory.serverVersion.map(Self.record(version:))
                    ?? CKRecord(recordType: Self.directoryType, recordID: id)
                record["body"] = try JSONEncoder().encode(directory)
                let result = try await container.privateCloudDatabase.modifyRecords(
                    saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true)
                // No result for the record means that the save is not confirmed.
                guard let saved = result.saveResults[record.recordID] else { throw NativeSharingError.transport }
                do {
                    _ = try saved.get()
                } catch let error as CKError where error.code == .serverRecordChanged {
                    throw NativeSharingError.directoryChanged
                }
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
                guard let role = Self.role(metadata.participantPermission), metadata.participantRole != .owner else {
                    throw NativeSharingError.revoked
                }
                let name = metadata.ownerIdentity.nameComponents.map {
                    PersonNameComponentsFormatter.localizedString(from: $0, style: .default)
                }
                return .init(role: role, accepted: metadata.participantStatus == .accepted, ownerName: name)
            }
        }

        public func accept(shareURL: URL) async throws -> String {
            try await mapped {
                let share = try await container.accept(try await metadata(shareURL))
                return share.recordID.zoneID.ownerName
            }
        }

        public func currentRole(spaceID: SpaceID, zoneOwner: String) async throws -> NativeSpaceRole? {
            try await mapped {
                do {
                    let share = try await container.sharedCloudDatabase.record(for: shareID(spaceID, owner: zoneOwner))
                    guard let person = (share as? CKShare)?.currentUserParticipant,
                        person.acceptanceStatus == .accepted
                    else { return nil }
                    return Self.role(person.permission)
                } catch  where CloudKitSyncTransport.isAbsent(error) {
                    return nil
                }
            }
        }

        /// A participant leaves by deleting the share from their own shared database. The owner's zone stays.
        public func leave(spaceID: SpaceID, zoneOwner: String) async throws {
            try await mapped {
                do {
                    _ = try await container.sharedCloudDatabase.deleteRecord(withID: shareID(spaceID, owner: zoneOwner))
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

        private static func permission(_ role: NativeSpaceRole) -> CKShare.ParticipantPermission {
            role == .viewer ? .readOnly : .readWrite
        }

        private static func role(_ permission: CKShare.ParticipantPermission) -> NativeSpaceRole? {
            switch permission {
            case .readOnly: .viewer
            case .readWrite: .editor
            default: nil
            }
        }

        /// A removed person and the owner are not on the list. A pending invitation has no name until it is accepted,
        /// unless iCloud found one.
        private static func person(_ participant: CKShare.Participant) -> NativeShareParticipant? {
            guard participant.role != .owner, participant.acceptanceStatus != .removed,
                let role = role(participant.permission)
            else { return nil }
            let lookup = participant.userIdentity.lookupInfo
            let name =
                participant.userIdentity.nameComponents.map {
                    PersonNameComponentsFormatter.localizedString(from: $0, style: .default)
                } ?? lookup?.emailAddress ?? lookup?.phoneNumber
            return .init(
                id: participant.participantID, name: name, role: role,
                accepted: participant.acceptanceStatus == .accepted)
        }
    }
#endif
