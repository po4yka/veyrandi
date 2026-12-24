import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@Suite("Recent operations: day order, archived accounts, tag placement, and book scope")
struct NativeEntryRecentBoundaryTests {
    @Test func laterDaysComeFirstWhateverTheRecordingOrder() throws {
        let fixture = try NativeEntryFixture()
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        for (index, (day, amount)) in [(25, "5"), (27, "7"), (26, "6")].enumerated() {
            var draft = NativeEntryDraft(
                spaceID: fixture.space, date: try FinancialDate(year: 2026, month: 9, day: day))
            draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
            let instant = fixture.instant.addingTimeInterval(Double(index + 1))
            let prepared = try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: Money(amount, currency: .eur)), read: fixture.read(book),
                deviceID: fixture.device, instant: instant)
            book = try book.applying(prepared.command, at: instant).book
        }
        let recent = try NativeEntryRecentOperation.recent(in: book, asOf: FinancialDate(year: 2026, month: 9, day: 30))
        #expect(recent.map { $0.amount.amount.canonicalString } == ["7", "6", "5"])
        let earlier = try NativeEntryRecentOperation.recent(
            in: book, asOf: FinancialDate(year: 2026, month: 9, day: 25))
        #expect(earlier.map { $0.amount.amount.canonicalString } == ["5"])
    }

    @Test func recordsOfAnArchivedAccountAreNotOfferedForRepeat() throws {
        let fixture = try NativeEntryFixture()
        let archived = try Account(
            id: fixture.destination.id,
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant, state: .archived),
            name: "Destination", type: .cash)
        let transfer = try fixture.transfer()
        let income = try simple(fixture, purpose: .income, unit: fixture.destinationUnit, amount: "30", second: 1)
        let expense = try simple(fixture, purpose: .expense, unit: fixture.sourceUnit, amount: "4", second: 2)
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.source, archived],
            units: [fixture.sourceUnit, fixture.destinationUnit],
            openings: [fixture.sourceOpening, fixture.destinationOpening], events: [transfer, income, expense])
        #expect(try NativeEntryRecentOperation.recent(in: book, asOf: fixture.day).map(\.event) == [expense])
        #expect(throws: DomainValidationError.invalidState("unavailable recent account")) {
            try NativeEntryRecentOperation(event: transfer, book: book)
        }
        #expect(throws: DomainValidationError.invalidState("unavailable recent account")) {
            try NativeEntryRecentOperation(event: income, book: book)
        }
    }

    @Test func recordsOfOtherKindsDoNotUseThePlacesOfTheSelectedKinds() throws {
        let fixture = try NativeEntryFixture()
        let income = try simple(fixture, purpose: .income, unit: fixture.sourceUnit, amount: "30", second: 1)
        let expenses = try (2...4).map {
            try simple(fixture, purpose: .expense, unit: fixture.sourceUnit, amount: "\($0)", second: Double($0))
        }
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.source, fixture.destination],
            units: [fixture.sourceUnit, fixture.destinationUnit],
            openings: [fixture.sourceOpening, fixture.destinationOpening], events: [income] + expenses)
        #expect(
            try NativeEntryRecentOperation.recent(in: book, asOf: fixture.day).map(\.event) == expenses.reversed())
        #expect(
            try NativeEntryRecentOperation.recent(in: book, asOf: fixture.day, kinds: [.income]).map(\.event)
                == [income])
    }

    @Test func aTagOnTheSplitAndATagOnTheAmountAreDifferentOperations() throws {
        let fixture = try NativeEntryFixture()
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let category = try VeyrandiCore.Category(metadata: metadata, name: "Groceries", color: .housing)
        let tag = try Tag(metadata: metadata, name: "Trip")
        func tagged(onSplit: Bool, second: Double) throws -> LedgerEvent {
            let base = try simple(fixture, purpose: .expense, unit: fixture.sourceUnit, amount: "9", second: second)
            let component = try #require(base.components.first)
            let split = try ClassificationSplit(
                metadata: metadata, component: .init(spaceID: fixture.space, id: component.id),
                amount: component.amount, category: .init(spaceID: fixture.space, id: category.id))
            let target: ClassificationTarget =
                onSplit
                ? .split(.init(spaceID: fixture.space, id: split.id))
                : .component(.init(spaceID: fixture.space, id: component.id))
            return try LedgerEvent(
                id: base.id, metadata: base.metadata, dates: base.dates,
                content: .init(
                    components: base.components, movements: base.movements, classifications: [split],
                    tagLinks: [.init(target: target, tag: .init(spaceID: fixture.space, id: tag.id))]))
        }
        let onAmount = try tagged(onSplit: false, second: 1)
        let onSplit = try tagged(onSplit: true, second: 2)
        let sameAsAmount = try tagged(onSplit: false, second: 3)
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.source, fixture.destination],
            units: [fixture.sourceUnit, fixture.destinationUnit],
            openings: [fixture.sourceOpening, fixture.destinationOpening], events: [onAmount, onSplit, sameAsAmount],
            catalog: .init(categories: [category], tags: [tag]))
        let recent = try NativeEntryRecentOperation.recent(in: book, asOf: fixture.day)
        #expect(recent.map(\.event.id) == [sameAsAmount.id, onSplit.id])
    }

    @Test func repeatingAnOperationFromAnotherBookIsAScopeMismatch() throws {
        let fixture = try NativeEntryFixture()
        let expense = try simple(fixture, purpose: .expense, unit: fixture.sourceUnit, amount: "4", second: 1)
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.source, fixture.destination],
            units: [fixture.sourceUnit, fixture.destinationUnit],
            openings: [fixture.sourceOpening, fixture.destinationOpening], events: [expense])
        let operation = try NativeEntryRecentOperation(event: expense, book: book)
        let without = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.source, fixture.destination],
            units: [fixture.sourceUnit, fixture.destinationUnit],
            openings: [fixture.sourceOpening, fixture.destinationOpening])
        #expect(throws: DomainValidationError.scopeMismatch) {
            try NativeEntryDraft.repeating(
                operation, book: without, date: fixture.day, inputLocaleIdentifier: "en_US")
        }
    }

    @Test func recordsOfOneDayAndOneInstantKeepAStableIdentityOrder() throws {
        let fixture = try NativeEntryFixture()
        let first = try #require(UUID(uuidString: "00000000-0000-0000-0000-000000000001"))
        let second = try #require(UUID(uuidString: "00000000-0000-0000-0000-000000000002"))
        let later = try simple(fixture, purpose: .expense, unit: fixture.sourceUnit, amount: "2", second: 1, id: second)
        let earlier = try simple(
            fixture, purpose: .expense, unit: fixture.sourceUnit, amount: "1", second: 1, id: first)
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.source, fixture.destination],
            units: [fixture.sourceUnit, fixture.destinationUnit],
            openings: [fixture.sourceOpening, fixture.destinationOpening], events: [later, earlier])
        let recent = try NativeEntryRecentOperation.recent(in: book, asOf: fixture.day)
        #expect(recent.map(\.event.id.rawValue) == [first, second])
    }

    private func simple(
        _ fixture: NativeEntryFixture, purpose: ComponentPurpose, unit: AccountUnit, amount: String, second: Double,
        id: UUID = UUID()
    ) throws -> LedgerEvent {
        let instant = fixture.instant.addingTimeInterval(second)
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: instant)
        let money = try Money(amount, currency: .eur)
        let component = try EventComponent(metadata: metadata, purpose: purpose, amount: money)
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: fixture.space, id: component.id), unit: unit,
            amount: purpose == .income ? money : money.negated())
        return try LedgerEvent(
            id: .init(id), metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: instant),
            content: .init(components: [component], movements: [movement]))
    }
}
