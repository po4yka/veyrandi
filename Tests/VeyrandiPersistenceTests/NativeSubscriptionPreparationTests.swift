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
    @Test("A confirmed subscription link survives its ledger archive and can be removed")
    func chargeLinkRoundTrip() throws {
        let fixture = try NativeLedgerFixture()
        let helpers = NativeSubscriptionOwnerTests()
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day, kind: .expense)
        draft.source = fixture.sourceOpening.accountUnit
        let expense = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("20", currency: .eur)), read: fixture.read(book),
            deviceID: fixture.device, instant: fixture.instant)
        book = try book.applying(expense.command, at: fixture.instant).book

        let initial = try helpers.annual(fixture)
        let create = try helpers.ownerCommand(initial, original: nil, read: fixture.read(book), fixture: fixture)
        book = try book.applying(create, at: fixture.instant).book
        let plan = try #require(book.planning.subscriptions.first)
        let component = try #require(book.events.first?.components.first?.id)
        let new = try NativeSubscriptionStatus.changingChargeLink(
            component, linked: true, plan: plan, book: book, on: fixture.day, at: fixture.instant)
        let link = try helpers.ownerCommand(new, original: plan, read: fixture.read(book), fixture: fixture)
        book = try book.applying(link, at: fixture.instant).book
        let decoded = try LedgerArchive.decode(LedgerArchive.encode(book), spaceID: fixture.space)
        let accepted = try #require(decoded.planning.subscriptions.first)
        #expect(decoded == book)
        #expect(accepted.effectiveActualLinks(in: decoded).map(\.actual.id) == [component])
        #expect(
            try NativeSubscriptionStatus.paidThisYear(accepted, read: fixture.read(decoded), on: fixture.day)
                == Money("20", currency: .eur))

        let restored = try LedgerRestore.rebuild(decoded, destination: SpaceID()).book
        #expect(restored.planning.subscriptions.first?.effectiveActualLinks(in: restored).count == 1)

        let removed = try NativeSubscriptionStatus.changingChargeLink(
            component, linked: false, plan: accepted, book: decoded, on: fixture.day, at: fixture.instant)
        let unlink = try helpers.ownerCommand(
            removed, original: accepted, read: fixture.read(decoded), fixture: fixture)
        let unlinked = try decoded.applying(unlink, at: fixture.instant).book
        #expect(unlinked.planning.subscriptions.first?.actualLinks.isEmpty == true)
        #expect(unlinked.events == decoded.events)
    }

}
