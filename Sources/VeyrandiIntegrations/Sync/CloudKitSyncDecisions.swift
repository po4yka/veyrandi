#if canImport(CloudKit)
    import CloudKit
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    extension CloudKitSyncTransport {
        struct ZonePage<Token> {
            var records: [CKRecord.ID: Result<CKRecord, any Error>]
            var token: Token?
            var moreComing: Bool
            var deleted: [CKRecord.ID] = []
        }

        static func acknowledged(_ results: [CKRecord.ID: Result<CKRecord, any Error>]) throws -> NativeSyncUpload {
            let codes = results.values.compactMap(\.failureCode)
            if let failure = uploadFailure(codes: codes) { throw failure }
            if codes.contains(where: { $0 == .zoneNotFound || $0 == .userDeletedZone }) {
                throw NativeSyncError.cloudCopyRemoved
            }
            var written: Set<UUID> = []
            var changed: Set<UUID> = []
            for (id, outcome) in results {
                guard let operation = UUID(uuidString: id.recordName) else { continue }
                switch outcome {
                case .success: written.insert(operation)
                case .failure where outcome.failureCode == .serverRecordChanged: changed.insert(operation)
                case .failure(let error): throw uploadError(error)
                }
            }
            return .init(written: written, changed: changed)
        }

        static func uploadError(_ error: any Error) -> NativeSyncError {
            if let error = error as? NativeSyncError { return error }
            if isAbsent(error) { return .cloudCopyRemoved }
            if (error as? CKError)?.code == .quotaExceeded { return .storageFull }
            return .transport
        }

        @discardableResult
        static func keySave(_ result: Result<CKRecord, any Error>?) throws -> CKRecord {
            guard let result else { throw NativeSyncError.transport }
            switch result {
            case .success(let record): return record
            case .failure(let error):
                if (error as? CKError)?.code == .serverRecordChanged { throw NativeSyncError.keyRecordChanged }
                throw NativeSyncError.transport
            }
        }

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

        static func collect<Token>(
            after token: Token?,
            page: (Token?) async throws -> ZonePage<Token>,
            envelope: (CKRecord, UUID) async throws -> NativeSyncEnvelope
        ) async throws -> (envelopes: [NativeSyncEnvelope], deleted: Set<UUID>, token: Token?) {
            var envelopes: [NativeSyncEnvelope] = []
            var deleted: Set<UUID> = []
            var current = token
            do {
                while true {
                    let changes = try await page(current)
                    for (id, outcome) in changes.records {
                        guard let object = UUID(uuidString: id.recordName) else { continue }
                        let record = try outcome.get()
                        guard record.recordType == envelopeType else { continue }
                        deleted.remove(object)
                        envelopes.append(try await envelope(record, object))
                    }
                    for id in changes.deleted {
                        guard let object = UUID(uuidString: id.recordName) else { continue }
                        deleted.insert(object)
                        envelopes.removeAll { $0.header.objectID == object }
                    }
                    current = changes.token
                    guard changes.moreComing else { break }
                }
            } catch let error as CKError where error.code == .changeTokenExpired {
                throw error
            } catch  where isAbsent(error) {
                throw NativeSyncError.cloudCopyRemoved
            } catch { throw NativeSyncError.transport }
            return (envelopes, deleted, current)
        }

        static func accounts(creator: String?, writer: String?, own: String?) -> (creator: String?, writer: String?) {
            let names = [creator, writer].map { $0 == CKCurrentUserDefaultName ? own : $0 }
            return (names[0], names[1])
        }

        static func setCiphertext(_ data: Data, on record: CKRecord, staging: URL) throws {
            if data.count <= NativeSyncEnvelope.inlineLimit {
                record["sealed"] = data
                return
            }
            try FileManager.default.createDirectory(at: staging, withIntermediateDirectories: true)
            let url = staging.appending(path: UUID().uuidString)
            try data.write(to: url, options: .completeFileProtectionUntilFirstUserAuthentication)
            record["sealedAsset"] = CKAsset(fileURL: url)
        }

        static func envelope(
            _ record: CKRecord, object: UUID, spaceID: SpaceID, creator: String?, writer: String?
        ) throws -> NativeSyncEnvelope {
            let format = record["format"] as? String ?? ""
            let epoch = record["epoch"] as? Int ?? 0
            let header = NativeSyncHeader(spaceID: spaceID, objectID: object, epoch: epoch, format: format)
            let ciphertext: Data?
            if let asset = record["sealedAsset"] as? CKAsset {
                guard format == NativeSyncHeader.format, record["sealed"] == nil else {
                    return .unreadable(header: header)
                }
                guard let url = asset.fileURL else { throw NativeSyncError.transport }
                guard let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize,
                    size <= NativeSyncEnvelope.assetLimit
                else { return .unreadable(header: header) }
                ciphertext = try Data(contentsOf: url, options: .mappedIfSafe)
            } else if let data = record["sealed"] as? Data, data.count <= NativeSyncEnvelope.inlineLimit {
                ciphertext = data
            } else {
                ciphertext = nil
            }
            guard let sealed = ciphertext else { return .unreadable(header: header) }
            do {
                return try NativeSyncEnvelope(header: header, sealed: sealed, creator: creator, writer: writer)
            } catch {
                return .unreadable(header: header)
            }
        }
    }

    extension Result where Failure == any Error {
        var failureCode: CKError.Code? {
            if case .failure(let error) = self { return (error as? CKError)?.code }
            return nil
        }
    }

    extension CloudKitSharingAuthority {
        static func listed(
            role: CKShare.ParticipantRole, status: CKShare.ParticipantAcceptanceStatus,
            permission: CKShare.ParticipantPermission
        ) -> (role: NativeSpaceRole, accepted: Bool)? {
            guard status != .removed else { return nil }
            if role == .owner { return (.owner, status == .accepted) }
            guard let held = self.role(permission) else { return nil }
            return (held, status == .accepted)
        }

        static func invited(
            role: CKShare.ParticipantRole, status: CKShare.ParticipantAcceptanceStatus,
            permission: CKShare.ParticipantPermission
        ) throws -> (role: NativeSpaceRole, accepted: Bool) {
            guard let held = self.role(permission), role != .owner else { throw NativeSharingError.revoked }
            return (held, status == .accepted)
        }

        static func held(
            status: CKShare.ParticipantAcceptanceStatus, permission: CKShare.ParticipantPermission
        ) -> NativeSpaceRole? {
            status == .accepted ? role(permission) : nil
        }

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
