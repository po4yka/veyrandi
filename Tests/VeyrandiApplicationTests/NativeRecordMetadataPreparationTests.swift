import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeRecordMetadataPreparationTests {
    @Test func explicitPayeeAndContextRetainAllFinancialEffectsAndReplay() throws {
        let fixture = try NativeEntryFixture()
        let initial = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let book = try initial.applying(fixture.command("transfer", [.event(fixture.transfer())]), at: fixture.instant)
            .book
        let event = try #require(book.events.first)
        let component = try #require(event.components.first)
        var input = NativeRecordMetadataInput(
            original: event, component: .init(spaceID: fixture.space, id: component.id))
        input.payee = .new("Reviewed recipient", .recipient)
        input.note = "Reviewed context"
        input.excludedFromReports = true
        let instant = fixture.instant.addingTimeInterval(1)
        let command = try NativeRecordMetadataPreparation.prepare(
            input, book: book, deviceID: fixture.device, at: instant)
        let result = try book.applying(command, at: instant)
        let accepted = try #require(result.book.events.first)
        #expect(accepted.id == event.id)
        #expect(accepted.components.map(\.id) == event.components.map(\.id))
        #expect(accepted.components.map(\.amount) == event.components.map(\.amount))
        #expect(accepted.movements.map(\.id) == event.movements.map(\.id))
        #expect(accepted.movements.map(\.amount) == event.movements.map(\.amount))
        #expect(accepted.dates == event.dates)
        #expect(accepted.content.classifications == event.content.classifications)
        #expect(accepted.content.note == "Reviewed context")
        #expect(accepted.content.annotations.excludedFromReports)
        #expect(result.book.catalog.counterparties.count == 1)
        #expect(accepted.components.first?.counterparty?.id == input.counterpartyID)
        #expect(try result.book.applying(command, at: instant).replayed)
    }
}

extension NativeRecordMetadataPreparationTests {
    @Test func staleScopeMissingPayeeAndChangedReplayAreRejected() throws {
        let fixture = try NativeEntryFixture()
        let initial = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let book = try initial.applying(fixture.command("transfer", [.event(fixture.transfer())]), at: fixture.instant)
            .book
        let event = try #require(book.events.first)
        let part = try #require(event.components.first)
        var input = NativeRecordMetadataInput(original: event, component: .init(spaceID: fixture.space, id: part.id))
        let instant = fixture.instant.addingTimeInterval(1)
        input.payee = .existing(.init(spaceID: .init(), id: .init()))
        #expect(throws: DomainValidationError.scopeMismatch) {
            try NativeRecordMetadataPreparation.prepare(input, book: book, deviceID: fixture.device, at: instant)
        }
        input.payee = .existing(.init(spaceID: fixture.space, id: .init()))
        #expect(throws: DomainValidationError.missingReference("current payee")) {
            try NativeRecordMetadataPreparation.prepare(input, book: book, deviceID: fixture.device, at: instant)
        }
        input.payee = .new("   ", .merchant)
        #expect(throws: DomainValidationError.invalidValue("counterparty name")) {
            try NativeRecordMetadataPreparation.prepare(input, book: book, deviceID: fixture.device, at: instant)
        }
        input.payee = .new("Shop", .merchant)
        let command = try NativeRecordMetadataPreparation.prepare(
            input, book: book, deviceID: fixture.device, at: instant)
        let accepted = try book.applying(command, at: instant).book
        #expect(throws: DomainValidationError.conflict) {
            try NativeRecordMetadataPreparation.prepare(input, book: accepted, deviceID: fixture.device, at: instant)
        }
        input.note = "Changed payload"
        let changed = try NativeRecordMetadataPreparation.prepare(
            input, book: book, deviceID: fixture.device, at: instant)
        #expect(throws: DomainValidationError.conflict) { try accepted.applying(changed, at: instant) }
    }
}
