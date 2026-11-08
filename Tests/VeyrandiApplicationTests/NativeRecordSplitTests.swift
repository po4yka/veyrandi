import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeRecordSplitTests {
    private func split(
        _ fixture: NativeRecordFixture, _ event: LedgerEvent, _ book: LedgerBook, _ first: String = "35",
        _ second: String = "25"
    ) throws -> LedgerCommand {
        try NativeRecordSplit.prepare(
            event,
            parts: [
                .init(amount: fixture.eur(first), category: fixture.reference(fixture.food)),
                .init(amount: fixture.eur(second), category: fixture.reference(fixture.home)),
            ], book: book, deviceID: fixture.device, operationID: UUID(), at: fixture.later)
    }

    @Test func splitClassifiesExactPartsAndKeepsMoneyAndFirstPartIdentity() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "60", category: fixture.food)
        let book = try fixture.book([event])
        let command = try split(fixture, event, book)
        let accepted = try book.applying(command, at: fixture.later)
        let after = try fixture.current(event, in: accepted.book)
        #expect(try fixture.balance(fixture.base.sourceUnit, in: accepted.book) == fixture.eur("440"))
        #expect(after.movements.map(\.id) == event.movements.map(\.id))
        #expect(after.movements.map(\.amount) == event.movements.map(\.amount))
        #expect(after.content.classifications.map(\.amount) == [try fixture.eur("35"), try fixture.eur("25")])
        #expect(after.content.classifications.first?.id == event.content.classifications.first?.id)
        #expect(after.content.classifications.map(\.category?.id) == [fixture.food.id, fixture.home.id])
        #expect(NativeRecordSplit.isSplit(after))
        #expect(try accepted.book.applying(command, at: fixture.later).replayed)
    }

    @Test func partNotesAreTrimmedAndStoredOnTheirPartsAndKeepTheRecordNote() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "60", category: fixture.food)
        let book = try fixture.book([event])
        let command = try NativeRecordSplit.prepare(
            event,
            parts: [
                .init(amount: fixture.eur("35"), category: fixture.reference(fixture.food), note: "  Groceries "),
                .init(amount: fixture.eur("25"), category: nil, note: " "),
            ], book: book, deviceID: fixture.device, operationID: UUID(), at: fixture.later)
        let accepted = try book.applying(command, at: fixture.later)
        let after = try fixture.current(event, in: accepted.book)
        #expect(after.content.classifications.map(\.note) == ["Groceries", nil])
        #expect(after.content.note == event.content.note)
    }

    @Test func remainderIsExactWhilePartsAreIncomplete() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "60")
        #expect(try NativeRecordSplit.remainder(of: event, amounts: [fixture.eur("35")]) == fixture.eur("25"))
        #expect(
            try NativeRecordSplit.remainder(of: event, amounts: [fixture.eur("35"), fixture.eur("25")])
                == fixture.eur("0"))
        #expect(
            try NativeRecordSplit.remainder(of: event, amounts: [fixture.eur("70")]) == fixture.eur("-10"))
    }

    @Test func partsThatDoNotTotalAndUnsupportedRecordsChangeNothing() throws {
        let fixture = try NativeRecordFixture()
        let expense = try fixture.event(.expense, "60")
        let income = try fixture.event(.income, "60")
        let refund = try fixture.event(.refund, "60")
        let transfer = try fixture.base.transfer()
        let book = try fixture.book([expense, income, refund, transfer])
        #expect(throws: DomainValidationError.invalidValue("split total")) {
            try split(fixture, expense, book, "35", "24")
        }
        #expect(throws: DomainValidationError.self) {
            try NativeRecordSplit.prepare(
                expense, parts: [.init(amount: fixture.eur("60"), category: nil)], book: book,
                deviceID: fixture.device, operationID: UUID(), at: fixture.later)
        }
        for unsupported in [income, refund, transfer] {
            #expect(!NativeRecordSplit.canSplit(unsupported))
            #expect(throws: DomainValidationError.invalidState("split source")) {
                try split(fixture, unsupported, book)
            }
        }
    }

    @Test func undoRestoresTheOriginalOnceAndDropsLinksOfRemovedParts() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "60", category: fixture.food)
        let book = try fixture.book([event])
        let splitBook = try book.applying(split(fixture, event, book), at: fixture.later).book
        var partLinked = try fixture.current(event, in: splitBook)
        let second = try #require(partLinked.content.classifications.last)
        let link = try TagLink(
            target: .split(.init(spaceID: fixture.space, id: second.id)), tag: fixture.reference(fixture.work))
        partLinked = try LedgerEvent(
            id: partLinked.id, metadata: partLinked.metadata, dates: partLinked.dates,
            content: .init(
                components: partLinked.components, movements: partLinked.movements,
                classifications: partLinked.content.classifications, tagLinks: [link]))
        let linked = try splitBook.applying(
            fixture.base.command(
                "link", [.event(partLinked)],
                identity: .init(
                    payloadDigest: "link",
                    expectedRevisions: [
                        .init(
                            target: .event(fixture.reference(event)),
                            revision: fixture.current(event, in: splitBook).metadata.revision)
                    ]), detailed: true),
            at: fixture.later
        ).book
        let current = try fixture.current(event, in: linked)
        let command = try NativeRecordSplit.undo(
            current, book: linked, deviceID: fixture.device, operationID: UUID(), at: fixture.later)
        let undone = try linked.applying(command, at: fixture.later)
        let after = try fixture.current(event, in: undone.book)
        #expect(after.content.classifications.map(\.id) == event.content.classifications.map(\.id))
        #expect(after.content.classifications.map(\.amount) == [try fixture.eur("60")])
        #expect(after.content.classifications.map(\.category) == [fixture.reference(fixture.food)])
        #expect(after.content.tagLinks.isEmpty)
        #expect(after.movements.map(\.id) == event.movements.map(\.id))
        #expect(after.movements.map(\.amount) == event.movements.map(\.amount))
        #expect(!NativeRecordSplit.isSplit(after))
        #expect(try undone.book.applying(command, at: fixture.later).replayed)
        // The stale record, which still shows the split, cannot write again.
        #expect(throws: DomainValidationError.self) {
            try NativeRecordSplit.undo(
                current, book: undone.book, deviceID: fixture.device, operationID: UUID(), at: fixture.later)
        }
    }

    @Test func undoOfAnUncategorizedRecordReturnsNoClassification() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "60")
        let book = try fixture.book([event])
        let splitBook = try book.applying(split(fixture, event, book), at: fixture.later).book
        let command = try NativeRecordSplit.undo(
            fixture.current(event, in: splitBook), book: splitBook, deviceID: fixture.device, operationID: UUID(),
            at: fixture.later)
        let after = try fixture.current(event, in: splitBook.applying(command, at: fixture.later).book)
        #expect(after.content.classifications.isEmpty)
    }

    @Test func aSplitRecordLeavesTheSimpleEditAndRepeatPaths() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "60")
        let book = try fixture.book([event])
        #expect(NativeRecordActions.canEdit(event))
        let splitBook = try book.applying(split(fixture, event, book), at: fixture.later).book
        #expect(!NativeRecordActions.canEdit(try fixture.current(event, in: splitBook)))
    }
}
