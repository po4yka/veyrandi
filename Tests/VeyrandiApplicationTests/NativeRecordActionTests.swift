import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeRecordActionTests {
    @Test func reviewedTransferTrashRemovesBothSidesAndFeeOnce() throws {
        let fixture = try NativeEntryFixture()
        let initial = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let book = try initial.applying(fixture.command("transfer", [.event(fixture.transfer())]), at: fixture.instant)
            .book
        let event = try #require(book.events.first)
        let command = try NativeRecordActions.trash(
            [.init(spaceID: fixture.space, id: event.id)], book: book,
            deviceID: fixture.device, operationID: UUID(), at: fixture.instant.addingTimeInterval(1))
        let removed = try book.applying(command, at: fixture.instant.addingTimeInterval(1))
        let source = try removed.book.balance(
            for: .init(spaceID: fixture.space, id: fixture.sourceUnit.id), asOf: fixture.day)
        let destination = try removed.book.balance(
            for: .init(spaceID: fixture.space, id: fixture.destinationUnit.id), asOf: fixture.day)
        #expect(source.basis == .anchored(try Money("500", currency: .eur)))
        #expect(destination.basis == .anchored(try Money("100", currency: .eur)))
        #expect(removed.book.trash.count == 1)
        #expect(try removed.book.applying(command, at: fixture.instant.addingTimeInterval(2)).replayed)
    }
}

extension NativeRecordActionTests {
    @Test func restoredTransferRestoresAllEffectsOnce() throws {
        let fixture = try NativeEntryFixture()
        let initial = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let book = try initial.applying(
            fixture.command("transfer", [.event(fixture.transfer())]), at: fixture.instant
        ).book
        let event = try #require(book.events.first)
        let removedAt = fixture.instant.addingTimeInterval(1)
        let removal = try NativeRecordActions.trash(
            [.init(spaceID: fixture.space, id: event.id)], book: book,
            deviceID: fixture.device, operationID: UUID(), at: removedAt)
        let removed = try book.applying(removal, at: removedAt).book
        let group = try #require(removed.trash.first).group
        let restoredAt = removedAt.addingTimeInterval(1)
        let command = try NativeRecordActions.restore(
            .init(spaceID: fixture.space, id: group.id), book: removed,
            deviceID: fixture.device, operationID: UUID(), at: restoredAt)
        let restored = try removed.applying(command, at: restoredAt)
        #expect(restored.book.trash.isEmpty)
        #expect(
            try restored.book.balance(
                for: .init(spaceID: fixture.space, id: fixture.sourceUnit.id), asOf: fixture.day
            ).basis == .anchored(try Money("398", currency: .eur)))
        #expect(
            try restored.book.balance(
                for: .init(spaceID: fixture.space, id: fixture.destinationUnit.id), asOf: fixture.day
            ).basis == .anchored(try Money("200", currency: .eur)))
        #expect(try restored.book.applying(command, at: restoredAt).replayed)
    }
}

extension NativeRecordActionTests {
    @Test func selectionRequiresCurrentScopeAndUniqueExistingRecords() throws {
        let fixture = try NativeEntryFixture()
        let initial = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let book = try initial.applying(
            fixture.command("transfer", [.event(fixture.transfer())]), at: fixture.instant
        ).book
        let event = try #require(book.events.first)
        let ref = ScopedReference<LedgerEvent>(spaceID: fixture.space, id: event.id)
        for selection in [
            [], [ref, ref], [.init(spaceID: .init(), id: event.id)],
            [.init(spaceID: fixture.space, id: .init())],
        ] {
            #expect(throws: DomainValidationError.self) {
                try NativeRecordActions.trash(
                    selection, book: book, deviceID: fixture.device,
                    operationID: UUID(), at: fixture.instant.addingTimeInterval(1))
            }
        }
        #expect(book.events == [event])
        #expect(book.trash.isEmpty)
    }

    @Test func staleReviewedRemovalCannotRemoveCorrectedRecord() throws {
        let fixture = try NativeEntryFixture()
        let initial = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let book = try initial.applying(
            fixture.command("transfer", [.event(fixture.transfer())]), at: fixture.instant
        ).book
        let event = try #require(book.events.first)
        let instant = fixture.instant.addingTimeInterval(1)
        let command = try NativeRecordActions.trash(
            [.init(spaceID: fixture.space, id: event.id)], book: book,
            deviceID: fixture.device, operationID: UUID(), at: instant)
        let draft = try NativeEntryDraft.editing(event, book: book)
        let correction = try NativeEntryPreparation.prepare(
            draft,
            amounts: .init(amount: Money("50", currency: .eur), fee: Money("2", currency: .eur)),
            read: fixture.read(book), deviceID: fixture.device, instant: instant)
        let changed = try book.applying(correction.command, at: instant).book
        #expect(throws: DomainValidationError.conflict) { try changed.applying(command, at: instant) }
        #expect(changed.trash.isEmpty)
    }
}
