import Foundation
import Testing
import VeyrandiCore

@Suite("Transfer records")
struct TransferRecordsTests {
    @Test("A manifest includes attachments exactly when it lists the attachments family")
    func attachmentsFlag() throws {
        let space = SpaceID()
        for family in RecordFamily.allCases {
            let manifest = try CoverageManifest(spaces: [space], families: [family])
            #expect(manifest.includesAttachments == (family == .attachments), "\(family)")
        }
        let both = try CoverageManifest(spaces: [space], families: [.ledger, .attachments])
        #expect(both.includesAttachments)
    }

    @Test("Drafts are a subset of source evidence, so the draft flag needs that family")
    func draftsFlag() throws {
        let space = SpaceID()
        let manifest = try CoverageManifest(
            spaces: [space], families: [.sourceEvidence, .ledger], includesDrafts: true)
        #expect(manifest.includesDrafts)
        #expect(try !CoverageManifest(spaces: [space], families: [.sourceEvidence]).includesDrafts)
        #expect(throws: DomainValidationError.self) {
            try CoverageManifest(spaces: [space], families: [.ledger, .attachments], includesDrafts: true)
        }
    }
}

extension TransferRecordsTests {
    private func job(purpose: ExportPurpose, families: Set<RecordFamily>) throws -> ExportJob {
        let space = SpaceID()
        return try ExportJob(
            metadata: RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 0)),
            manifest: CoverageManifest(spaces: [space], families: families),
            definition: ExportDefinition(
                requestID: UUID(), purpose: purpose, destination: .localFile, formatID: "synthetic-format"))
    }

    @Test("A full backup covers every record family and other purposes may cover fewer")
    func fullBackupCoverage() throws {
        #expect(throws: DomainValidationError.self) { try job(purpose: .fullBackup, families: [.ledger]) }
        let everything = Set(RecordFamily.allCases)
        #expect(throws: DomainValidationError.self) {
            try job(purpose: .fullBackup, families: everything.subtracting([.audit]))
        }
        _ = try job(purpose: .fullBackup, families: everything)
        _ = try job(purpose: .report, families: [.ledger])
        _ = try job(purpose: .selectedRecords, families: [.ledger])
    }

    @Test("A new job is preparing and advances only along the transfer table")
    func exportStates() throws {
        let created = try job(purpose: .report, families: [.ledger])
        #expect(created.state == .preparing)
        let allowed: [TransferState: Set<TransferState>] = [
            .preparing: [.ready, .failed, .cancelled],
            .ready: [.delivering, .failed, .cancelled],
            .delivering: [.complete, .partial, .failed, .cancelled, .unknown],
            .partial: [.delivering],
            .unknown: [.complete, .partial, .failed, .cancelled],
            .complete: [],
            .failed: [],
            .cancelled: [],
        ]
        let all: [TransferState] = [
            .preparing, .ready, .delivering, .complete, .partial, .failed, .cancelled, .unknown,
        ]
        for (from, targets) in allowed {
            for target in all {
                #expect(from.canTransition(to: target) == targets.contains(target), "\(from) to \(target)")
            }
        }
        let ready = try created.advancing(to: .ready)
        #expect(ready.state == .ready)
        #expect(try ready.metadata.revision == created.metadata.revision.advanced())
        #expect(ready.id == created.id && ready.manifest == created.manifest)
        #expect(throws: DomainValidationError.invalidState("transfer transition")) {
            try created.advancing(to: .complete)
        }
    }
}

extension TransferRecordsTests {
    @Test("An archive descriptor reports the format of its payload")
    func archiveFormat() throws {
        let archive = try EncryptedArchiveDescriptor(
            manifest: CoverageManifest(spaces: [SpaceID()], families: [.ledger]),
            payload: .init(formatID: "synthetic-archive-v1", bytes: Data([1])),
            createdAt: Date(timeIntervalSince1970: 100))
        #expect(archive.formatID == "synthetic-archive-v1")
        #expect(archive.formatID == archive.payload.formatID)
    }
}

extension TransferRecordsTests {
    private func pointer(in space: SpaceID) -> EntityPointer {
        EntityPointer(ScopedReference<LedgerEvent>(spaceID: space, id: .init()))
    }

    @Test("A replace restore has one source space and a reviewed merge may have several")
    func replaceSourceSpaces() throws {
        let first = SpaceID()
        let second = SpaceID()
        let destination = SpaceID()
        let both = try RestoreSelection(
            sourceToDestination: [first: destination, second: destination],
            references: [pointer(in: first), pointer(in: second)])
        #expect(throws: DomainValidationError.invalidState("replace restore needs one source space")) {
            try RestoreReview(
                metadata: .init(spaceID: destination, createdAt: Date(timeIntervalSince1970: 0)), archive: .init(),
                mode: .replaceReviewedSpace,
                selection: both)
        }
        _ = try RestoreReview(
            metadata: .init(spaceID: destination, createdAt: Date(timeIntervalSince1970: 0)), archive: .init(),
            mode: .reviewedMerge, selection: both)
        let single = try RestoreSelection(
            sourceToDestination: [first: destination], references: [pointer(in: first)])
        _ = try RestoreReview(
            metadata: .init(spaceID: destination, createdAt: Date(timeIntervalSince1970: 0)), archive: .init(),
            mode: .replaceReviewedSpace,
            selection: single)
    }

    @Test("A restore selection needs at least one record")
    func emptyRestoreSelection() throws {
        let source = SpaceID()
        #expect(throws: DomainValidationError.invalidValue("empty restore selection")) {
            try RestoreSelection(sourceToDestination: [source: SpaceID()], references: [])
        }
    }

    @Test("A new-space restore cannot target a space that the archive covers")
    func newSpaceDestinationInArchive() throws {
        let first = SpaceID()
        let second = SpaceID()
        let archive = try EncryptedArchiveDescriptor(
            manifest: CoverageManifest(spaces: [first, second], families: [.ledger]),
            payload: .init(formatID: "synthetic-archive-v1", bytes: Data([1])),
            createdAt: Date(timeIntervalSince1970: 100))
        let selection = try RestoreSelection(
            sourceToDestination: [first: second], references: [pointer(in: first)])
        let review = try RestoreReview(
            metadata: .init(spaceID: second, createdAt: Date(timeIntervalSince1970: 0)), archive: archive.id,
            mode: .newSpace, selection: selection)
        #expect(throws: DomainValidationError.invalidState("new-space restore targets archive space")) {
            try review.validate(archive: archive)
        }
        let merge = try RestoreReview(
            metadata: .init(spaceID: second, createdAt: Date(timeIntervalSince1970: 0)), archive: archive.id,
            mode: .reviewedMerge, selection: selection)
        try merge.validate(archive: archive)
        let freshDestination = SpaceID()
        let fresh = try RestoreSelection(
            sourceToDestination: [first: freshDestination], references: [pointer(in: first)])
        try RestoreReview(
            metadata: .init(spaceID: freshDestination, createdAt: Date(timeIntervalSince1970: 0)), archive: archive.id,
            mode: .newSpace, selection: fresh
        ).validate(archive: archive)
    }
}
