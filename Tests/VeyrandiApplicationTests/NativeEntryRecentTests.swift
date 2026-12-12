import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeEntryRecentTests {
    @Test func repeatListsDistinctActualInputsWithoutWritingBeforeSave() throws {
        let fixture = try NativeEntryFixture()
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        for index in 0..<5 {
            var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
            draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
            let amount = index < 2 ? "12" : (index == 4 ? "3" : String(index))
            let prepared = try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: Money(amount, currency: .eur)),
                read: fixture.read(book), deviceID: fixture.device,
                instant: fixture.instant.addingTimeInterval(Double(index + 1)))
            book = try book.applying(prepared.command, at: fixture.instant.addingTimeInterval(Double(index + 1))).book
        }
        let before = book
        let recent = try NativeEntryRecentOperation.recent(in: book, asOf: fixture.day)
        #expect(recent.count == 3)
        #expect(recent.map { $0.amount.amount.canonicalString } == ["3", "2", "12"])
        #expect(book == before)
    }
}

extension NativeEntryRecentTests {
    @Test func repeatedFeeKeepsPartyCategoryAndNoteWithNewIdentities() throws {
        let fixture = try NativeEntryFixture()
        let base = try fixture.transfer()
        let principal = try #require(base.components.first { $0.purpose == .transferPrincipal })
        let oldFee = try #require(base.components.first { $0.purpose == .fee })
        let party = try Counterparty(metadata: base.metadata, name: "Bank", roles: [.merchant])
        let fee = try EventComponent(
            id: oldFee.id, metadata: oldFee.metadata, purpose: .fee, amount: oldFee.amount,
            counterparty: .init(spaceID: fixture.space, id: party.id))
        let category = try VeyrandiCore.Category(metadata: base.metadata, name: "Fees", color: .housing)
        let split = try ClassificationSplit(
            metadata: base.metadata, component: .init(spaceID: fixture.space, id: fee.id),
            amount: fee.amount, category: .init(spaceID: fixture.space, id: category.id))
        let original = try LedgerEvent(
            id: base.id, metadata: base.metadata, dates: base.dates,
            content: .init(
                components: [principal, fee], movements: base.movements, classifications: [split],
                annotations: .init(note: "Retained context", excludedFromReports: true)))
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.source, fixture.destination],
            units: [fixture.sourceUnit, fixture.destinationUnit],
            openings: [fixture.sourceOpening, fixture.destinationOpening],
            events: [original], catalog: .init(categories: [category], counterparties: [party]))
        let operation = try NativeEntryRecentOperation(event: original, book: book)
        let today = try FinancialDate(year: 2026, month: 9, day: 25)
        let draft = try NativeEntryDraft.repeating(operation, book: book, date: today, inputLocaleIdentifier: "en_US")
        #expect(draft.eventID != original.id)
        #expect(draft.original == nil)
        #expect(draft.repeatedEvent == original)
        #expect(draft.date == today)
        #expect(draft.prepared == nil)
        #expect(book.events.count == 1)
        let prepared = try NativeEntryPreparation.prepare(
            draft,
            amounts: .init(amount: operation.amount, fee: operation.fee), read: fixture.read(book),
            deviceID: fixture.device, instant: fixture.instant.addingTimeInterval(1))
        let accepted = try book.applying(prepared.command, at: fixture.instant.addingTimeInterval(1)).book
        let event = try #require(accepted.events.first { $0.id == draft.eventID })
        #expect(event.content.note == "Retained context")
        #expect(event.content.annotations.excludedFromReports)
        let repeatedFee = try #require(event.components.first { $0.purpose == .fee })
        #expect(repeatedFee.counterparty == fee.counterparty)
        #expect(event.content.classifications.first?.component.id == repeatedFee.id)
        #expect(event.content.classifications.first?.category == split.category)
        #expect(accepted.events.count == 2)
    }
}

extension NativeEntryRecentTests {
    @Test(arguments: [false, true]) func complexAcceptedTransfersRequireDetailedReview(multipleSplits: Bool) throws {
        let fixture = try NativeEntryFixture()
        let base = try fixture.transfer()
        let oldFee = try #require(base.components.first { $0.purpose == .fee })
        let category = try VeyrandiCore.Category(metadata: base.metadata, name: "Fees", color: .housing)
        let extraFee = try EventComponent(
            metadata: base.metadata, purpose: .fee, amount: Money("1", currency: .eur))
        let extraMovement = try AccountMovement(
            metadata: base.metadata, component: .init(spaceID: fixture.space, id: extraFee.id),
            unit: fixture.sourceUnit, amount: Money("-1", currency: .eur))
        let splits = try (0..<2).map { _ in
            try ClassificationSplit(
                metadata: base.metadata, component: .init(spaceID: fixture.space, id: oldFee.id),
                amount: Money("1", currency: .eur), category: .init(spaceID: fixture.space, id: category.id))
        }
        let event = try LedgerEvent(
            metadata: base.metadata, dates: base.dates,
            content: .init(
                components: base.components + (multipleSplits ? [] : [extraFee]),
                movements: base.movements + (multipleSplits ? [] : [extraMovement]),
                classifications: multipleSplits ? splits : []))
        let initial = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let accepted = try initial.applying(
            fixture.command("complex transfer", [.category(category), .event(event)]), at: fixture.instant
        ).book
        #expect(accepted.events.contains(event))
        #expect(try NativeEntryRecentOperation.recent(in: accepted, asOf: fixture.day).isEmpty)
        #expect(throws: DomainValidationError.invalidState("entry requires detailed review")) {
            try NativeEntryDraft.editing(event, book: accepted)
        }
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day, kind: .transfer)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        draft.destination = .init(spaceID: fixture.space, id: fixture.destinationUnit.id)
        draft.repeatedEvent = event
        #expect(throws: DomainValidationError.invalidState("entry requires detailed review")) {
            try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: Money("100", currency: .eur), fee: oldFee.amount),
                read: fixture.read(accepted), deviceID: fixture.device, instant: fixture.instant)
        }
        #expect(accepted.events.count == 1)
    }
}

extension NativeEntryRecentTests {
    @Test(arguments: [NativeEntryKind.income, .expense])
    func replacementCategoryFollowsTheNewKindOfARepeat(kind: NativeEntryKind) throws {
        let fixture = try NativeRecordFixture()
        let source = try fixture.event(
            kind == .income ? .expense : .income, "18.25",
            category: kind == .income ? fixture.food : fixture.salary)
        let sourceSplit = try #require(source.content.classifications.first)
        let tag = fixture.reference(fixture.work)
        let original = try LedgerEvent(
            id: source.id, metadata: source.metadata, dates: source.dates,
            content: .init(
                components: source.components, movements: source.movements,
                classifications: [sourceSplit], tagLinks: [.init(target: .component(sourceSplit.component), tag: tag)]))
        let book = try fixture.book([original])
        let recent = try NativeEntryRecentOperation(event: original, book: book)
        var draft = try NativeEntryDraft.repeating(
            recent, book: book, date: fixture.day, inputLocaleIdentifier: "en_US"
        ).selectingKind(kind, in: book)
        let read = try fixture.base.read(book)
        let amounts = NativeEntryAmounts(amount: recent.amount)
        #expect(throws: DomainValidationError.invalidState("unavailable entry category")) {
            try NativeEntryPreparation.prepare(
                draft, amounts: amounts, read: read, deviceID: fixture.device, instant: fixture.later)
        }
        let replacement = fixture.reference(kind == .income ? fixture.salary : fixture.food)
        draft.category = replacement
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: amounts, read: read, deviceID: fixture.device, instant: fixture.later)
        let saved = try book.applying(prepared.command, at: fixture.later).book
        let event = try #require(saved.events.first { $0.id == draft.eventID })
        let split = try #require(event.content.classifications.first)
        #expect(split.category == replacement)
        #expect(split.component.id == draft.componentID)
        #expect(event.components.first?.purpose == kind.purpose)
        #expect(split.amount == recent.amount)
        #expect(event.content.tagLinks.first?.target == .component(split.component))
        #expect(event.content.tagLinks.first?.tag == tag)
        #expect(saved.events.contains(original))
    }
}
