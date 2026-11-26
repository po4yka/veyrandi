import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeRecordLinkArchiveTests {
    private func expense(_ fixture: NativeLedgerFixture, _ category: VeyrandiCore.Category) throws -> LedgerEvent {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let part = try EventComponent(metadata: metadata, purpose: .expense, amount: Money("60", currency: .eur))
        let reference = ScopedReference<EventComponent>(spaceID: fixture.space, id: part.id)
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.instant),
            content: .init(
                components: [part],
                movements: [
                    try AccountMovement(
                        metadata: metadata, component: reference, unit: fixture.sourceUnit,
                        amount: Money("-60", currency: .eur))
                ],
                classifications: [
                    try ClassificationSplit(
                        metadata: metadata, component: reference, amount: part.amount,
                        category: .init(spaceID: fixture.space, id: category.id))
                ]))
    }

    @Test func refundLinkAndUndoableSplitSurviveTheArchiveAndRestore() throws {
        let fixture = try NativeLedgerFixture()
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let food = try VeyrandiCore.Category(metadata: metadata, name: "Food", applicability: .expense, color: .housing)
        let event = try expense(fixture, food)
        var book = try LedgerBook(spaceID: fixture.space)
            .applying(fixture.setup(), at: fixture.instant).book
            .applying(fixture.command("catalog", [.category(food), .event(event)]), at: fixture.instant).book
        let instant = fixture.instant.addingTimeInterval(1)
        book = try book.applying(
            NativeRecordSplit.prepare(
                event,
                parts: [
                    .init(
                        amount: Money("35", currency: .eur), category: .init(spaceID: fixture.space, id: food.id),
                        note: "Groceries"),
                    .init(amount: Money("25", currency: .eur), category: nil),
                ], book: book, deviceID: fixture.device, operationID: UUID(), at: instant),
            at: instant
        ).book
        let current = try #require(book.events.first { $0.id == event.id })
        let refundAt = instant.addingTimeInterval(1)
        book = try book.applying(
            NativePurchaseRefund.prepare(
                of: current, amount: Money("10", currency: .eur), on: fixture.day, read: fixture.read(book),
                stamp: (fixture.device, refundAt)),
            at: refundAt
        ).book

        let decoded = try LedgerArchive.decode(LedgerArchive.encode(book), spaceID: fixture.space)
        #expect(decoded == book)
        #expect(decoded.linkedRecords(of: event.id).count == 1)
        let parts = try #require(decoded.events.first { $0.id == event.id }).content.classifications
        #expect(parts.map(\.note) == ["Groceries", nil])
        let undoAt = refundAt.addingTimeInterval(1)
        let undone = try decoded.applying(
            NativeRecordSplit.undo(
                current, book: decoded, deviceID: fixture.device, operationID: UUID(), at: undoAt),
            at: undoAt
        ).book
        let classified = try #require(undone.events.first { $0.id == event.id }).content.classifications
        #expect(classified.map(\.id) == event.content.classifications.map(\.id))
        #expect(classified.map(\.amount) == [try Money("60", currency: .eur)])

        let restored = try LedgerRestore.rebuild(book, destination: SpaceID()).book
        let restoredPurchase = try #require(restored.events.first { $0.components.contains { $0.purpose == .expense } })
        let refund = try #require(restored.linkedRecords(of: restoredPurchase.id).first)
        let purchaseComponent = try #require(restoredPurchase.components.first)
        let refundComponent = try #require(refund.components.first)
        let links = refund.content.annotations.refundLinks
        #expect(links.count == 1)
        let allocation = try #require(links.first)
        #expect(allocation.metadata.spaceID == restored.spaceID)
        #expect(allocation.refund == .init(spaceID: restored.spaceID, id: refundComponent.id))
        #expect(allocation.purchase == .init(spaceID: restored.spaceID, id: purchaseComponent.id))
        #expect(allocation.amount == (try Money("10", currency: .eur)))
        #expect(allocation.allocation.coverageBasis?.purchaseMoney == allocation.amount)
        let purchaseParts = restoredPurchase.content.classifications
        #expect(purchaseParts.map(\.note) == ["Groceries", nil])
        let refundParts = refund.content.classifications
        #expect(refundParts.map(\.category) == purchaseParts.map(\.category))
        #expect(refundParts.map(\.amount) == (try [Money("5.83", currency: .eur), Money("4.17", currency: .eur)]))
    }
}
