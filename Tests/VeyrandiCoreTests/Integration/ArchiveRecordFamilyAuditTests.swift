import Foundation
import Testing
import VeyrandiCore

@Suite struct ArchiveRecordFamilyAuditTests {
    @Test func currentPlanningAndLifeRecordsHaveTypedArchiveCoverage() throws {
        let source = SpaceID()
        let destination = SpaceID()
        let planning: [EntityPointer] = [
            EntityPointer(ScopedReference<CardReserveBinding>(spaceID: source, id: .init())),
            EntityPointer(ScopedReference<CardReserveLink>(spaceID: source, id: .init())),
            EntityPointer(ScopedReference<SubscriptionActualLink>(spaceID: source, id: .init())),
            EntityPointer(ScopedReference<ForecastAssumption>(spaceID: source, id: .init())),
            EntityPointer(ScopedReference<ComponentFulfilment>(spaceID: source, id: .init())),
            EntityPointer(ScopedReference<PlanDepositSettlement>(spaceID: source, id: .init())),
        ]
        let life = EntityPointer(ScopedReference<BillSettlement>(spaceID: source, id: .init()))
        for (reference, family) in planning.map({ ($0, RecordFamily.planning) }) + [(life, .life)] {
            let archive = try EncryptedArchiveDescriptor(
                manifest: .init(spaces: [source], families: [family]),
                payload: .init(formatID: "synthetic-encrypted", bytes: Data([1])), createdAt: Date())
            let review = try RestoreReview(
                metadata: .init(spaceID: destination, createdAt: Date(timeIntervalSince1970: 0)), archive: archive.id,
                mode: .newSpace,
                selection: .init(sourceToDestination: [source: destination], references: [reference]))
            #expect(throws: Never.self) { try review.validate(archive: archive) }
        }
    }

    @Test func currentRecordsCannotUseWrongFamilyCoverage() throws {
        let source = SpaceID()
        let destination = SpaceID()
        let reference = EntityPointer(ScopedReference<BillSettlement>(spaceID: source, id: .init()))
        let archive = try EncryptedArchiveDescriptor(
            manifest: .init(spaces: [source], families: [.planning]),
            payload: .init(formatID: "synthetic-encrypted", bytes: Data([1])), createdAt: Date())
        let review = try RestoreReview(
            metadata: .init(spaceID: destination, createdAt: Date(timeIntervalSince1970: 0)), archive: archive.id,
            mode: .newSpace,
            selection: .init(sourceToDestination: [source: destination], references: [reference]))
        #expect(throws: DomainValidationError.scopeMismatch) { try review.validate(archive: archive) }
    }
}
