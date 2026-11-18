import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// A new amount of a settlement is a correction of that record, so its tags, its report exclusion and its own note
/// stay.
struct NativeDepositSettlementEditTests {
    @Test func editingASettlementKeepsItsTagsItsExclusionAndItsClearedNote() throws {
        let fixture = try NativeRecordFixture()
        let metadata = try fixture.metadata
        let component = try EventComponent(metadata: metadata, purpose: .depositExposure, amount: fixture.eur("200"))
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: fixture.space, id: component.id),
            unit: fixture.base.sourceUnit, amount: fixture.eur("-200"))
        let deposit = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.base.instant),
            content: .init(components: [component], movements: [movement], annotations: .init(note: "Flat")))
        var book = try fixture.book([deposit])
        var instant = fixture.later

        func apply(_ command: LedgerCommand) throws {
            instant = instant.addingTimeInterval(1)
            book = try book.applying(command, at: instant).book
        }
        func settlement() throws -> LedgerEvent { try #require(book.linkedRecords(of: deposit.id).first) }

        try apply(
            NativeDeposit.prepare(
                .returned, of: deposit, amount: fixture.eur("150"), on: fixture.day, book: book,
                stamp: (fixture.device, instant), operationID: UUID()))
        let tags = try NativeRecordEdit.prepare(
            .tags([fixture.reference(fixture.trips)]), records: [fixture.reference(try settlement())], book: book,
            deviceID: fixture.device, operationID: UUID(), at: instant)
        try apply(try #require(tags.command))
        var input = NativeRecordMetadataInput(
            original: try settlement(),
            component: .init(spaceID: fixture.space, id: try #require(try settlement().components.first).id))
        input.note = ""
        input.excludedFromReports = true
        try apply(NativeRecordMetadataPreparation.prepare(input, book: book, deviceID: fixture.device, at: instant))

        try apply(
            NativeDeposit.prepare(
                .returned, of: deposit, amount: fixture.eur("200"), on: fixture.day, book: book,
                stamp: (fixture.device, instant), operationID: UUID(), replacing: try settlement()))

        let edited = try settlement()
        #expect(edited.components.first?.amount == (try fixture.eur("200")))
        #expect(edited.eventTags == [fixture.reference(fixture.trips)])
        #expect(edited.content.annotations.excludedFromReports)
        #expect(edited.content.note == nil)
    }
}
