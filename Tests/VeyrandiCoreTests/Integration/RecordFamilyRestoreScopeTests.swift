import Foundation
import Testing
import VeyrandiCore

@Suite("Record family restore scope")
struct RecordFamilyRestoreScopeTests {
    /// One restore check for a single record of `type` from an archive that lists `families`.
    struct Sample: CustomTestStringConvertible, Sendable {
        let family: RecordFamily
        let name: String
        let restore: @Sendable (Set<RecordFamily>) throws -> Void
        var testDescription: String { name }

        init<Entity: DomainEntity>(_ family: RecordFamily, _ type: Entity.Type) {
            self.family = family
            name = String(describing: type)
            restore = { families in try Self.review(of: type, families: families) }
        }

        private static func review<Entity: DomainEntity>(of type: Entity.Type, families: Set<RecordFamily>) throws {
            let source = SpaceID()
            let destination = SpaceID()
            let reference = EntityPointer(ScopedReference<Entity>(spaceID: source, id: .init()))
            let archive = try EncryptedArchiveDescriptor(
                manifest: CoverageManifest(spaces: [source], families: families),
                payload: .init(formatID: "synthetic-encrypted", bytes: Data([1])),
                createdAt: Date(timeIntervalSince1970: 0))
            let review = try RestoreReview(
                metadata: .init(spaceID: destination), archive: archive.id, mode: .newSpace,
                selection: .init(sourceToDestination: [source: destination], references: [reference]))
            try review.validate(archive: archive)
        }
    }

    static let samples: [Sample] = [
        Sample(.ledger, Account.self), Sample(.ledger, LedgerEvent.self),
        Sample(.planning, Budget.self), Sample(.planning, Subscription.self),
        Sample(.capital, Asset.self), Sample(.capital, Trade.self), Sample(.capital, DebtSettlement.self),
        Sample(.ledger, Place.self), Sample(.life, SplitBill.self),
        Sample(.access, SpaceMember.self), Sample(.access, SpaceInvitation.self),
        Sample(.settings, AppSettings.self), Sample(.settings, ReminderDefinition.self),
        Sample(.settings, ReviewCheckpoint.self),
        Sample(.analysis, CalculationSnapshot.self), Sample(.analysis, SavedFact.self),
        Sample(.attachments, VeyrandiCore.Attachment.self),
        Sample(.sourceEvidence, ImportBatch.self), Sample(.sourceEvidence, SourceEvidence.self),
        Sample(.audit, ExportJob.self), Sample(.audit, TrashGroup.self), Sample(.audit, RestoreReview.self),
    ]

    @Test("A record restores from an archive that lists its own family", arguments: samples)
    func restoresWithItsFamily(_ sample: Sample) throws {
        try sample.restore([sample.family])
    }

    @Test("A record does not restore from an archive that lists every other family", arguments: samples)
    func refusedWithoutItsFamily(_ sample: Sample) throws {
        let others = Set(RecordFamily.allCases).subtracting([sample.family])
        #expect(throws: DomainValidationError.scopeMismatch) { try sample.restore(others) }
    }
}
