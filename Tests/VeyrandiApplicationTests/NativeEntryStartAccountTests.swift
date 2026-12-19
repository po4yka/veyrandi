import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeEntryStartAccountTests {
    private let fixture: NativeEntryFixture

    init() throws {
        fixture = try NativeEntryFixture()
    }

    private func expense(from unit: AccountUnit, recordedAt instant: Date) throws -> LedgerEvent {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: instant)
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: Money("4", currency: .eur))
        let reference = ScopedReference<EventComponent>(spaceID: fixture.space, id: component.id)
        let move = try AccountMovement(
            metadata: metadata, component: reference, unit: unit, amount: Money("-4", currency: .eur))
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: instant),
            content: .init(components: [component], movements: [move]))
    }

    private func book(_ operations: [LedgerCommandOperation]) throws -> LedgerBook {
        try LedgerBook(spaceID: fixture.space).applying(fixture.command("setup", operations), at: fixture.instant).book
    }

    @Test func anEmptyBookHasNoAccountToChoose() throws {
        #expect(try NativeEntryStartAccount.unit(in: LedgerBook(spaceID: fixture.space)) == nil)
    }

    @Test func theOnlyAccountIsChosen() throws {
        let book = try book([.account(fixture.source), .unit(fixture.sourceUnit)])
        #expect(NativeEntryStartAccount.unit(in: book)?.id == fixture.sourceUnit.id)
    }

    @Test func theAccountOfTheLastRecordIsChosen() throws {
        let earlier = try expense(from: fixture.destinationUnit, recordedAt: fixture.instant)
        let later = try expense(from: fixture.sourceUnit, recordedAt: fixture.instant.addingTimeInterval(60))
        let book = try book(
            [
                .account(fixture.source), .account(fixture.destination), .unit(fixture.sourceUnit),
                .unit(fixture.destinationUnit), .event(later), .event(earlier),
            ])
        #expect(NativeEntryStartAccount.unit(in: book)?.id == fixture.sourceUnit.id)
    }

    @Test func severalAccountsWithNoRecordHaveNoChoice() throws {
        let book = try book(
            [
                .account(fixture.source), .account(fixture.destination), .unit(fixture.sourceUnit),
                .unit(fixture.destinationUnit),
            ])
        #expect(NativeEntryStartAccount.unit(in: book) == nil)
    }

    @Test func anArchivedAccountIsNotChosen() throws {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant, state: .archived)
        let archived = try Account(metadata: metadata, name: "Old", type: .cash)
        let archivedUnit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: fixture.space, id: archived.id), currency: .eur)
        let book = try book(
            [.account(fixture.source), .account(archived), .unit(fixture.sourceUnit), .unit(archivedUnit)])
        #expect(NativeEntryStartAccount.unit(in: book)?.id == fixture.sourceUnit.id)
    }
}
