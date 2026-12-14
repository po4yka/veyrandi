import Foundation
import Testing
import VeyrandiCore

@Suite("Ledger lifecycle integrity")
struct LedgerLifecycleTests {
    @Test("Deleted refund allocations release coverage but keep scoped identity checks")
    func refundTrashCoverage() throws {
        let fixture = try LedgerFixture()
        let received = try Money("100", currency: .eur)
        let removed = try RecordMetadata.fixture(
            spaceID: fixture.metadata.spaceID, createdAt: fixture.metadata.createdAt,
            state: .trashed(removedAt: Date(timeIntervalSince1970: 100))
        )
        let active = try RefundLink(
            metadata: fixture.metadata,
            allocation: .init(refund: fixture.componentReference, amount: Money("100", currency: .eur)),
            received: received
        )
        let deleted = try RefundLink(
            metadata: removed,
            allocation: .init(refund: fixture.componentReference, amount: Money("60", currency: .eur)),
            received: received
        )
        try RefundLink.validateAllocations([active, deleted], refund: fixture.componentReference, received: received)
        let archived = try RefundLink(
            metadata: RecordMetadata(
                spaceID: fixture.metadata.spaceID, createdAt: Date(timeIntervalSince1970: 0), state: .archived),
            allocation: deleted.allocation, received: received
        )
        #expect(throws: DomainValidationError.outOfRange("refund allocations")) {
            try RefundLink.validateAllocations(
                [active, archived], refund: fixture.componentReference, received: received)
        }
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try RefundLink.validateAllocations(
                [deleted, deleted], refund: fixture.componentReference, received: received)
        }
        #expect(throws: DomainValidationError.scopeMismatch) {
            try RefundLink.validateAllocations(
                [deleted], refund: .init(spaceID: .init(), id: .init()), received: received)
        }
    }

    @Test("Archive visibility can differ while all children retain financial effects")
    func archiveVisibilityAllowed() throws {
        let fixture = try LedgerFixture()
        let component = try EventComponent(
            id: fixture.componentReference.id, metadata: fixture.metadata,
            purpose: .expense, amount: Money("10", currency: .eur)
        )
        let event = try LedgerEvent(
            metadata: RecordMetadata(
                spaceID: fixture.metadata.spaceID, createdAt: Date(timeIntervalSince1970: 0), state: .archived),
            dates: DateRoles(
                financialDate: FinancialDate(year: 2026, month: 10, day: 3),
                recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(components: [component], movements: [fixture.movement("-10")])
        )
        #expect(event.metadata.state == .archived)
        #expect(event.movements[0].metadata.state == .active)
    }

    @Test("An operation and its children cannot have partial financial deletion", arguments: [0, 1, 2, 3])
    func partialTrashRejected(_ deletedPart: Int) throws {
        let fixture = try LedgerFixture()
        let removed = try RecordMetadata.fixture(
            spaceID: fixture.metadata.spaceID, createdAt: fixture.metadata.createdAt,
            state: .trashed(removedAt: Date(timeIntervalSince1970: 100))
        )
        let component = try EventComponent(
            id: fixture.componentReference.id, metadata: deletedPart == 0 ? removed : fixture.metadata,
            purpose: .expense, amount: Money("10", currency: .eur)
        )
        let movement = try AccountMovement(
            metadata: deletedPart == 1 ? removed : fixture.metadata, component: fixture.componentReference,
            unit: fixture.unit, amount: Money("-10", currency: .eur)
        )
        let split = try ClassificationSplit(
            metadata: deletedPart == 2 ? removed : fixture.metadata, component: fixture.componentReference,
            amount: Money("10", currency: .eur)
        )
        #expect(throws: DomainValidationError.invalidState("partial financial deletion")) {
            try LedgerEvent(
                metadata: deletedPart == 3 ? removed : fixture.metadata,
                dates: DateRoles(
                    financialDate: FinancialDate(year: 2026, month: 10, day: 3),
                    recordedAt: Date(timeIntervalSince1970: 0)),
                content: .init(components: [component], movements: [movement], classifications: [split])
            )
        }
    }

    @Test("Trash removal time must be finite", arguments: [Double.infinity, -Double.infinity, Double.nan])
    func removalTimeFinite(_ instant: Double) throws {
        let fixture = try LedgerFixture()
        #expect(throws: DomainValidationError.invalidValue("trash removal time")) {
            try TrashGroup(
                metadata: fixture.metadata,
                members: [.event(.init(spaceID: fixture.metadata.spaceID, id: .init()))],
                removedAt: Date(timeIntervalSince1970: instant),
                removalCommand: .init(spaceID: fixture.metadata.spaceID, id: .init())
            )
        }
    }
}
