import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

/// A linked refund and a split survive the store format and a restore to a new space.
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
        // The undo after a relaunch still finds the classification from before the split.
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
        let refund = try #require(restored.events.first { $0.content.annotations.settles != nil })
        let restoredPurchase = try #require(restored.events.first { $0.content.classifications.count == 2 })
        #expect(restoredPurchase.content.classifications.map(\.note) == ["Groceries", nil])
        #expect(refund.content.annotations.settles?.spaceID == restored.spaceID)
        #expect(restored.events.contains { $0.id == refund.content.annotations.settles?.id })
    }
}
