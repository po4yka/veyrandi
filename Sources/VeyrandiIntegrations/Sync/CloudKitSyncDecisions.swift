#if canImport(CloudKit)
    import CloudKit
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    /// The decisions of the CloudKit transport, apart from the requests. They take the results that CloudKit gives and
    /// return what the sync engine must see, so a package test can drive each of them without an iCloud account.
    extension CloudKitSyncTransport {
        /// One page of zone changes. The token type is free, because a test cannot make a `CKServerChangeToken`.
        struct ZonePage<Token> {
            var records: [CKRecord.ID: Result<CKRecord, any Error>]
            var token: Token?
            var moreComing: Bool
        }

        /// The commands that iCloud holds after one upload. A record that iCloud already has counts as held. A record
        /// that failed for another reason stays out, so the engine sends it again. A save that is not atomic gives the
        /// error of a zone that is gone for each record and not for the request, so that error is read here too.
        static func acknowledged(_ results: [CKRecord.ID: Result<CKRecord, any Error>]) throws -> Set<UUID> {
            let codes = results.values.compactMap(\.failureCode)
            if let failure = uploadFailure(codes: codes) { throw failure }
            if codes.contains(where: { $0 == .zoneNotFound || $0 == .userDeletedZone }) {
                throw NativeSyncError.cloudCopyRemoved
            }
            var acknowledged: Set<UUID> = []
            for (id, outcome) in results {
                let exists = (try? outcome.get()) != nil || outcome.failureCode == .serverRecordChanged
                if exists, let operation = UUID(uuidString: id.recordName) { acknowledged.insert(operation) }
            }
            return acknowledged
        }

        /// The state that the engine shows for an upload request that failed as a whole.
        static func uploadError(_ error: any Error) -> NativeSyncError {
            if let error = error as? NativeSyncError { return error }
            if isAbsent(error) { return .cloudCopyRemoved }
            if (error as? CKError)?.code == .quotaExceeded { return .storageFull }
            return .transport
        }

        /// The result of the save of a new key record. A record that another device made first means that sync is
        /// already on. No result for the record means that the save is not confirmed.
        static func keyCreation(_ result: Result<CKRecord, any Error>?) throws {
            guard let result else { throw NativeSyncError.transport }
            guard case .failure(let error) = result else { return }
            if (error as? CKError)?.code == .serverRecordChanged { throw NativeSyncError.alreadyEnabled }
            throw NativeSyncError.transport
        }

        /// Runs a fetch from the token, and once more from the beginning when iCloud says that the token expired. The
        /// merge skips the commands that this device already has. A token that expires again is a transport failure,
        /// so the engine never gets an error that it does not know.
        static func restarting<Token, Value>(
            after token: Token?, _ work: (Token?) async throws -> Value
        ) async throws -> Value {
            do {
                return try await work(token)
            } catch let error as CKError where error.code == .changeTokenExpired {
                do {
                    return try await work(nil)
                } catch let error as CKError where error.code == .changeTokenExpired {
                    throw NativeSyncError.transport
                }
            }
        }

        /// Reads the pages of a zone until no more come. The token of the result moves only when every record of every
        /// page arrived: a record that failed stops the fetch, because a skipped record never comes again.
        static func collect<Token>(
            after token: Token?,
            page: (Token?) async throws -> ZonePage<Token>,
            envelope: (CKRecord, UUID) async throws -> NativeSyncEnvelope
        ) async throws -> (envelopes: [NativeSyncEnvelope], token: Token?) {
            var envelopes: [NativeSyncEnvelope] = []
            var current = token
            do {
                while true {
                    let changes = try await page(current)
                    for (id, outcome) in changes.records {
                        guard let object = UUID(uuidString: id.recordName) else { continue }
                        // The failure of one record says nothing about the zone, so it is a transport failure.
                        guard let record = try? outcome.get() else { throw NativeSyncError.transport }
                        guard record.recordType == envelopeType else { continue }
                        envelopes.append(try await envelope(record, object))
                    }
                    current = changes.token
                    guard changes.moreComing else { break }
                }
            } catch let error as CKError where error.code == .changeTokenExpired {
                throw error
            } catch  where isAbsent(error) {
                throw NativeSyncError.cloudCopyRemoved
            } catch { throw NativeSyncError.transport }
            return (envelopes, current)
        }

        /// The account names of a record. iCloud names the current user with a placeholder; the engine compares real
        /// account names, so the placeholder becomes the name of this account.
        static func accounts(creator: String?, writer: String?, own: String?) -> (creator: String?, writer: String?) {
            let names = [creator, writer].map { $0 == CKCurrentUserDefaultName ? own : $0 }
            return (names[0], names[1])
        }

        /// A record with missing or oversized fields becomes an empty envelope, so the engine counts it as
        /// unreadable instead of skipping it without a trace.
        static func envelope(
            _ record: CKRecord, object: UUID, spaceID: SpaceID, creator: String?, writer: String?
        ) -> NativeSyncEnvelope {
            let format = record["format"] as? String ?? ""
            let epoch = record["epoch"] as? Int ?? 0
            let header = NativeSyncHeader(spaceID: spaceID, objectID: object, epoch: epoch, format: format)
            guard let sealed = record["sealed"] as? Data,
                let envelope = try? NativeSyncEnvelope(header: header, sealed: sealed, creator: creator, writer: writer)
            else { return .unreadable(header: header) }
            return envelope
        }
    }

    extension Result where Failure == any Error {
        var failureCode: CKError.Code? {
            if case .failure(let error) = self { return (error as? CKError)?.code }
            return nil
        }
    }

    /// The decisions of the sharing authority, apart from the requests.
    extension CloudKitSharingAuthority {
        /// The role and state of a person on the list of a share. A removed person and the owner are not on the list.
        static func listed(
            role: CKShare.ParticipantRole, status: CKShare.ParticipantAcceptanceStatus,
            permission: CKShare.ParticipantPermission
        ) -> (role: NativeSpaceRole, accepted: Bool)? {
            guard role != .owner, status != .removed, let held = self.role(permission) else { return nil }
            return (held, status == .accepted)
        }

        /// The role that an invitation gives. An invitation that gives no access, or that names the owner, reads as
        /// revoked.
        static func invited(
            role: CKShare.ParticipantRole, status: CKShare.ParticipantAcceptanceStatus,
            permission: CKShare.ParticipantPermission
        ) throws -> (role: NativeSpaceRole, accepted: Bool) {
            guard let held = self.role(permission), role != .owner else { throw NativeSharingError.revoked }
            return (held, status == .accepted)
        }

        /// The role that this account holds on a shared book now. A person who did not accept holds none.
        static func held(
            status: CKShare.ParticipantAcceptanceStatus, permission: CKShare.ParticipantPermission
        ) -> NativeSpaceRole? {
            status == .accepted ? role(permission) : nil
        }

        /// The result of the save of the directory record. No result for the record means that the save is not
        /// confirmed. A record that changed on the server since it was read is a conflict that the caller resolves.
        static func directorySave(_ result: Result<CKRecord, any Error>?) throws {
            guard let result else { throw NativeSharingError.transport }
            do {
                _ = try result.get()
            } catch let error as CKError where error.code == .serverRecordChanged {
                throw NativeSharingError.directoryChanged
            }
        }

        static func permission(_ role: NativeSpaceRole) -> CKShare.ParticipantPermission {
            role == .viewer ? .readOnly : .readWrite
        }

        static func role(_ permission: CKShare.ParticipantPermission) -> NativeSpaceRole? {
            switch permission {
            case .readOnly: .viewer
            case .readWrite: .editor
            default: nil
            }
        }
    }
#endif
