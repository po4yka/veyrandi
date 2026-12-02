import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeRecordEditTests {
    private func plan(
        _ fixture: NativeRecordFixture, _ change: NativeRecordEditChange, _ events: [LedgerEvent], _ book: LedgerBook
    ) throws -> NativeRecordEditPlan {
        try NativeRecordEdit.prepare(
            change, records: events.map(fixture.reference), book: book, deviceID: fixture.device, operationID: UUID(),
            at: fixture.later)
    }

    @Test func anArchivedTagCanStayOnItsRecordOnly() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "60")
        let other = try fixture.event(.expense, "10")
        let book = try fixture.book([event, other])
        let first = try plan(fixture, .tags([fixture.reference(fixture.trips)]), [event], book)
        let tagged = try book.applying(#require(first.command), at: fixture.later).book
        let metadata = fixture.trips.metadata
        let archived = try VeyrandiCore.Tag(
            id: fixture.trips.id,
            metadata: RecordMetadata(
                spaceID: metadata.spaceID, revision: metadata.revision, createdAt: metadata.createdAt,
                updatedAt: fixture.later.addingTimeInterval(1), state: .archived),
            name: fixture.trips.name)
        let current = try tagged.applying(
            fixture.base.command(
                "archive", [.tag(archived)],
                identity: CommandIdentity(
                    payloadDigest: "archive",
                    expectedRevisions: [
                        .init(target: .tag(fixture.reference(fixture.trips)), revision: metadata.revision)
                    ])),
            at: fixture.later.addingTimeInterval(1)
        ).book
        let kept = [fixture.reference(fixture.trips), fixture.reference(fixture.work)]
        let saved = try NativeRecordEdit.prepare(
            .tags(Set(kept)), records: [fixture.reference(event)], book: current, deviceID: fixture.device,
            operationID: UUID(), at: fixture.later.addingTimeInterval(2))
        #expect(saved.command != nil)
        #expect(throws: DomainValidationError.missingReference("current tag")) {
            try plan(fixture, .tags([fixture.reference(fixture.trips)]), [other], current)
        }
    }

    @Test func aCategoryChangeOfAnImportedRecordRemovesOnlyTheInferredCategory() throws {
        let fixture = try NativeRecordFixture()
        let entered = try fixture.event(.expense, "60", category: fixture.food)
        let origin = try LedgerEventOrigin(
            agent: "Laptop agent",
            imported: LedgerEventImport(
                id: UUID(), sourceKind: .statement, sourceLabel: "Card 2024", quote: nil,
                inferred: [.category, .counterparty]))
        let imported = try LedgerEvent(
            id: entered.id, metadata: entered.metadata, dates: entered.dates, content: entered.content, origin: origin)
        let book = try fixture.book([imported])
        let changed = try plan(fixture, .category(fixture.reference(fixture.home)), [imported], book)
        let after = try fixture.current(imported, in: book.applying(#require(changed.command), at: fixture.later).book)
        #expect(after.content.classifications.first?.category?.id == fixture.home.id)
        #expect(after.origin?.agent == "Laptop agent")
        #expect(after.origin?.imported?.id == origin.imported?.id)
        #expect(after.origin?.imported?.inferred == [.counterparty])
    }

    @Test func categoryInPlaceKeepsIdentityMoneyAndReplays() throws {
        let fixture = try NativeRecordFixture()
        let categorized = try fixture.event(.expense, "60", category: fixture.food)
        let plain = try fixture.event(.expense, "10")
        let book = try fixture.book([categorized, plain])
        let replaced = try plan(fixture, .category(fixture.reference(fixture.home)), [categorized], book)
        let accepted = try book.applying(#require(replaced.command), at: fixture.later)
        let after = try fixture.current(categorized, in: accepted.book)
        #expect(after.content.classifications.first?.category?.id == fixture.home.id)
        #expect(after.content.classifications.first?.id == categorized.content.classifications.first?.id)
        #expect(after.movements.map(\.id) == categorized.movements.map(\.id))
        #expect(after.movements.map(\.amount) == categorized.movements.map(\.amount))
        #expect(try accepted.book.applying(#require(replaced.command), at: fixture.later).replayed)

        let added = try plan(fixture, .category(fixture.reference(fixture.food)), [plain], book)
        let withCategory = try fixture.current(
            plain, in: book.applying(#require(added.command), at: fixture.later).book)
        #expect(withCategory.content.classifications.map(\.amount) == [try fixture.eur("10")])

        let cleared = try plan(fixture, .category(nil), [categorized], book)
        let without = try fixture.current(
            categorized, in: book.applying(#require(cleared.command), at: fixture.later).book)
        #expect(without.content.classifications.isEmpty)
    }

    @Test func tagsInPlaceReplaceEventTagsOnly() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "60", category: fixture.food)
        let book = try fixture.book([event])
        let first = try plan(fixture, .tags([fixture.reference(fixture.trips)]), [event], book)
        let tagged = try book.applying(#require(first.command), at: fixture.later).book
        #expect(try fixture.current(event, in: tagged).eventTags == [fixture.reference(fixture.trips)])
        let second = try NativeRecordEdit.prepare(
            .tags([fixture.reference(fixture.work)]), records: [fixture.reference(event)], book: tagged,
            deviceID: fixture.device, operationID: UUID(), at: fixture.later.addingTimeInterval(1))
        let retagged = try tagged.applying(#require(second.command), at: fixture.later.addingTimeInterval(1)).book
        #expect(try fixture.current(event, in: retagged).eventTags == [fixture.reference(fixture.work)])
    }

    @Test func batchCategoryChangesEligibleRecordsInOneCommandAndNamesTheRest() throws {
        let fixture = try NativeRecordFixture()
        let change = try fixture.event(.expense, "60")
        let same = try fixture.event(.expense, "5", category: fixture.home)
        let income = try fixture.event(.income, "70", category: fixture.salary)
        let transfer = try fixture.base.transfer()
        let book = try fixture.book([change, same, income, transfer])
        let result = try plan(
            fixture, .category(fixture.reference(fixture.home)), [change, same, income, transfer], book)
        let command = try #require(result.command)
        #expect(result.changed.map(\.id) == [change.id])
        #expect(result.skipped[same.id] == .alreadySet)
        #expect(result.skipped[income.id] == .typeMismatch)
        #expect(result.skipped[transfer.id] == .transfer)
        #expect(command.operations.count == 1)
        #expect(command.identity.expectedRevisions.count == 1)
        #expect(try book.applying(command, at: fixture.later).replayed == false)
    }

    @Test func batchFailureChangesNothing() throws {
        let fixture = try NativeRecordFixture()
        let first = try fixture.event(.expense, "60")
        let second = try fixture.event(.expense, "10")
        let book = try fixture.book([first, second])
        let stale = try plan(fixture, .tags([fixture.reference(fixture.work)]), [first, second], book)
        let other = try plan(fixture, .category(fixture.reference(fixture.food)), [second], book)
        let moved = try book.applying(#require(other.command), at: fixture.later).book
        #expect(throws: (any Error).self) {
            try moved.applying(#require(stale.command), at: fixture.later)
        }
        #expect(try fixture.current(first, in: moved).eventTags.isEmpty)
    }

    @Test func batchTagsAddToExistingTags() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "60")
        let book = try fixture.book([event])
        let first = try plan(fixture, .addTags([fixture.reference(fixture.trips)]), [event], book)
        let tagged = try book.applying(#require(first.command), at: fixture.later).book
        let current = try fixture.current(event, in: tagged)
        let again = try plan(fixture, .addTags([fixture.reference(fixture.trips)]), [current], tagged)
        #expect(again.command == nil)
        #expect(again.skipped[event.id] == .alreadySet)
        let second = try NativeRecordEdit.prepare(
            .addTags([fixture.reference(fixture.work)]), records: [fixture.reference(event)], book: tagged,
            deviceID: fixture.device, operationID: UUID(), at: fixture.later.addingTimeInterval(1))
        let both = try tagged.applying(#require(second.command), at: fixture.later.addingTimeInterval(1)).book
        #expect(try fixture.current(event, in: both).eventTags.count == 2)
    }

    @Test func batchAccountMovesMoneyBetweenSameCurrencyUnitsOnly() throws {
        let fixture = try NativeRecordFixture()
        let expense = try fixture.event(.expense, "60")
        let income = try fixture.event(.income, "70")
        let transfer = try fixture.base.transfer()
        let book = try fixture.book([expense, income, transfer])
        let destination = ScopedReference<AccountUnit>(spaceID: fixture.space, id: fixture.base.destinationUnit.id)
        let result = try plan(fixture, .account(destination), [expense, income, transfer], book)
        #expect(result.skipped[transfer.id] == .transfer)
        let after = try book.applying(#require(result.command), at: fixture.later).book
        #expect(try fixture.balance(fixture.base.sourceUnit, in: after) == fixture.eur("398"))
        #expect(try fixture.balance(fixture.base.destinationUnit, in: after) == fixture.eur("210"))
        #expect(
            try fixture.current(expense, in: after).movements.first?.id == expense.movements.first?.id)
    }

    @Test func foreignAndTrashedRecordsAreRefused() throws {
        let fixture = try NativeRecordFixture()
        let event = try fixture.event(.expense, "60")
        let book = try fixture.book([event])
        #expect(throws: DomainValidationError.scopeMismatch) {
            try NativeRecordEdit.prepare(
                .category(nil), records: [.init(spaceID: .init(), id: event.id)], book: book,
                deviceID: fixture.device, operationID: UUID(), at: fixture.later)
        }
        let removal = try NativeRecordActions.trash(
            [fixture.reference(event)], book: book, deviceID: fixture.device, operationID: UUID(), at: fixture.later)
        let removed = try book.applying(removal, at: fixture.later).book
        #expect(throws: DomainValidationError.conflict) {
            try NativeRecordEdit.prepare(
                .category(nil), records: [fixture.reference(event)], book: removed,
                deviceID: fixture.device, operationID: UUID(), at: fixture.later)
        }
    }
}
