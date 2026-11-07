import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeEntryPreparationTests {
    @Test func transferAndFeeAreSeparateAcceptedEffects() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day, kind: .transfer)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        draft.destination = .init(spaceID: fixture.space, id: fixture.destinationUnit.id)
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("100", currency: .eur), fee: Money("2", currency: .eur)),
            read: fixture.read(book), deviceID: fixture.device, instant: fixture.instant)
        let accepted = try book.applying(prepared.command, at: fixture.instant).book
        #expect(
            try accepted.balance(for: #require(draft.source), asOf: fixture.day).basis
                == .anchored(Money("398", currency: .eur)))
        #expect(
            try accepted.balance(for: #require(draft.destination), asOf: fixture.day).basis
                == .anchored(Money("200", currency: .eur)))
        let sourceRead = try fixture.read(book)
        #expect(prepared.basis == sourceRead.basis)
    }
}

extension NativeEntryPreparationTests {
    @Test(arguments: [NativeEntryKind.expense, .income])
    func expenseAndIncomeHaveOriginalDirection(kind: NativeEntryKind) throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day, kind: kind)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let command = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("12.50", currency: .eur)), read: fixture.read(book),
            deviceID: fixture.device, instant: fixture.instant
        ).command
        let accepted = try book.applying(command, at: fixture.instant).book
        let source = try #require(draft.source)
        let expected = kind == .expense ? "487.50" : "512.50"
        #expect(
            try accepted.balance(for: source, asOf: fixture.day).basis == .anchored(Money(expected, currency: .eur)))
        let repeated = try accepted.applying(command, at: fixture.instant)
        #expect(repeated.replayed)
    }

    @Test func editReplacesEffectAndRetainsOriginalReceiptBasis() throws {
        let fixture = try NativeEntryFixture()
        let start = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let transfer = try fixture.command("first", [.event(fixture.transfer())])
        let book = try start.applying(transfer, at: fixture.instant).book
        let original = try #require(book.events.first)
        var draft = try NativeEntryDraft.editing(original, book: book)
        draft.note = "Corrected"; draft.date = try FinancialDate(year: 2026, month: 9, day: 25)
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("50", currency: .eur), fee: Money("2", currency: .eur)),
            read: fixture.read(book),
            deviceID: fixture.device, instant: fixture.instant.addingTimeInterval(1))
        let corrected = try book.applying(prepared.command, at: fixture.instant.addingTimeInterval(1)).book
        #expect(corrected.events.count == 1)
        #expect(corrected.events.first?.id == original.id)
        #expect(corrected.events.first?.content.note == "Corrected")
        #expect(
            try corrected.balance(for: #require(draft.source), asOf: draft.date).basis
                == .anchored(Money("448", currency: .eur)))
        #expect(throws: DomainValidationError.conflict) {
            try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: Money("40", currency: .eur)), read: fixture.read(corrected),
                deviceID: fixture.device, instant: fixture.instant.addingTimeInterval(2))
        }
    }

    @Test func accountMustBeActiveAndBelongToCurrentSpace() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        draft.source = .init(spaceID: SpaceID(), id: fixture.sourceUnit.id)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: Money("1", currency: .eur)), read: fixture.read(book),
                deviceID: fixture.device, instant: fixture.instant)
        }
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant, state: .archived)
        let archived = try Account(id: fixture.source.id, metadata: metadata, name: fixture.source.name, type: .bank)
        let read = try LedgerBook(
            spaceID: fixture.space, accounts: [archived, fixture.destination],
            units: book.units, openings: book.openings)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        #expect(throws: DomainValidationError.invalidState("inactive entry account")) {
            try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: Money("1", currency: .eur)), read: fixture.read(read),
                deviceID: fixture.device, instant: fixture.instant)
        }
    }

    @Test func crossCurrencyRetainsBothAmountsAndAcceptedDatedRate() throws {
        let fixture = try NativeEntryFixture()
        let target = try AccountUnit(
            metadata: fixture.destinationUnit.metadata, account: fixture.destinationUnit.account, currency: .usd)
        let opening = try AccountOpening(
            metadata: target.metadata, unit: target, amount: Money("100", currency: .usd), date: fixture.day)
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.source, fixture.destination],
            units: [fixture.sourceUnit, target],
            openings: [fixture.sourceOpening, opening])
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day, kind: .transfer)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        draft.destination = .init(spaceID: fixture.space, id: target.id)
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("2"),
            provenance: .init(source: "Manual", date: fixture.day, manualOverride: true))
        let prepared = try NativeEntryPreparation.prepare(
            draft,
            amounts: .init(
                amount: Money("100", currency: .eur),
                received: Money("200", currency: .usd), fee: Money("2", currency: .eur), rate: rate),
            read: fixture.read(book),
            deviceID: fixture.device, instant: fixture.instant)
        let accepted = try book.applying(prepared.command, at: fixture.instant).book
        #expect(accepted.events.first?.content.conversionRates == [rate])
        #expect(
            try accepted.balance(for: #require(draft.destination), asOf: fixture.day).basis
                == .anchored(Money("300", currency: .usd)))
        #expect(throws: (any Error).self) {
            try NativeEntryPreparation.prepare(
                draft,
                amounts: .init(
                    amount: Money("100", currency: .eur),
                    received: Money("201", currency: .usd), rate: rate), read: fixture.read(book),
                deviceID: fixture.device,
                instant: fixture.instant)
        }
    }
}

extension NativeEntryPreparationTests {
    @Test func categorizedTransferFeeRemainsOnFeeWhenEditingAmountAndDate() throws {
        let fixture = try NativeEntryFixture()
        let transfer = try fixture.transfer()
        let fee = try #require(transfer.components.first { $0.purpose == .fee })
        let category = try VeyrandiCore.Category(metadata: transfer.metadata, name: "Fees", color: .housing)
        let split = try ClassificationSplit(
            metadata: transfer.metadata,
            component: .init(spaceID: fixture.space, id: fee.id), amount: fee.amount,
            category: .init(spaceID: fixture.space, id: category.id))
        let bankDate = try FinancialDate(year: 2026, month: 9, day: 23)
        let original = try LedgerEvent(
            id: transfer.id, metadata: transfer.metadata,
            dates: .init(financialDate: fixture.day, bank: .init(booking: bankDate), recordedAt: fixture.instant),
            content: .init(components: transfer.components, movements: transfer.movements, classifications: [split]))
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.source, fixture.destination],
            units: [fixture.sourceUnit, fixture.destinationUnit],
            openings: [fixture.sourceOpening, fixture.destinationOpening],
            events: [original], catalog: .init(categories: [category]))
        var draft = try NativeEntryDraft.editing(original, book: book)
        draft.date = try FinancialDate(year: 2026, month: 9, day: 25)
        let prepared = try NativeEntryPreparation.prepare(
            draft,
            amounts: .init(amount: Money("50", currency: .eur), fee: Money("3", currency: .eur)),
            read: fixture.read(book),
            deviceID: fixture.device, instant: fixture.instant.addingTimeInterval(1))
        let accepted = try book.applying(prepared.command, at: fixture.instant.addingTimeInterval(1)).book
        let event = try #require(accepted.events.first)
        #expect(event.content.classifications.first?.component.id == fee.id)
        let expectedFee = try Money("3", currency: .eur)
        #expect(event.content.classifications.first?.amount == expectedFee)
        #expect(event.dates.bank.booking == bankDate)
        #expect(event.dates.recordedAt == original.dates.recordedAt)
    }
}
