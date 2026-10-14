import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeSubscriptionPreparationTests {
    @Test func reviewUsesOneCapturedBasisAndNeverCreatesCash() async throws {
        let fixture = try NativeLedgerFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let read = try fixture.read(book)
        let plan = try NativeSubscriptionOwnerTests().annual(fixture)
        let operation = UUID()
        let prepared = try NativeSubscriptionPreparation.prepare(
            .init(
                proposed: plan, original: nil, operationID: operation, cutoff: fixture.day, timeZoneIdentifier: "UTC"),
            read: read,
            deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.expectedBasis == read.basis)
        #expect(prepared.command.identity.operationID == operation)
        #expect(prepared.command.operations.count == 1)
        let accepted = try read.ledger.applying(prepared.command, at: fixture.instant)
        #expect(accepted.book.planning.subscriptions.first == prepared.plan)
        #expect(accepted.book.events == read.ledger.events)
        #expect(prepared.calculation.value?.actual.value == .zero)
        #expect(prepared.calculation.value?.normalizedMonthly.target?.value == ExactRational(try ExactDecimal("10")))
        let repeated = try NativeSubscriptionPreparation.prepare(
            .init(
                proposed: plan, original: nil, operationID: operation, cutoff: fixture.day, timeZoneIdentifier: "UTC"),
            read: read,
            deviceID: fixture.device, at: fixture.instant)
        #expect(repeated == prepared)
        let ownRead = try fixture.read(accepted.book)
        let advance = try NativeSubscriptionOwnerTests().ownerCommand(
            plan, original: plan, read: ownRead, fixture: fixture)
        let changed = try accepted.book.applying(advance, at: fixture.instant).book
        let current = try fixture.read(changed)
        #expect(throws: DomainValidationError.conflict) {
            try NativeSubscriptionPreparation.prepare(
                .init(
                    proposed: plan, original: plan,
                    operationID: UUID(), cutoff: fixture.day, timeZoneIdentifier: "UTC"),
                read: current,
                deviceID: fixture.device, at: fixture.instant)
        }
    }
}
