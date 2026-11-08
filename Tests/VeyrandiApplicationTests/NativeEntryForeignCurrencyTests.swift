import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// Exact values: a EUR 12.34 expense at 2.75 GEL per EUR moves GEL 33.94 (33.935 half-even).
struct NativeEntryForeignCurrencyTests {
    private struct Setup {
        let fixture: NativeEntryFixture
        let book: LedgerBook
        let gelUnit: AccountUnit
        let gel: Currency
        var gelReference: ScopedReference<AccountUnit> { .init(spaceID: fixture.space, id: gelUnit.id) }

        init() throws {
            fixture = try NativeEntryFixture()
            gel = try Currency(code: "GEL")
            let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
            let account = try Account(metadata: metadata, name: "Lari", type: .bank)
            gelUnit = try AccountUnit(
                metadata: metadata, account: .init(spaceID: fixture.space, id: account.id), currency: gel)
            let opening = try AccountOpening(
                metadata: metadata, unit: gelUnit, amount: Money("500", currency: gel), date: fixture.day)
            book = try LedgerBook(spaceID: fixture.space)
                .applying(fixture.setup(), at: fixture.instant).book
                .applying(
                    fixture.command("gel", [.account(account), .unit(gelUnit), .opening(opening)]), at: fixture.instant
                ).book
        }

        func draft(_ kind: NativeEntryKind = .expense) throws -> NativeEntryDraft {
            var value = NativeEntryDraft(spaceID: fixture.space, date: fixture.day, kind: kind)
            value.source = gelReference
            value = try value.selectingCurrency(.eur, in: book)
            value.amountText = "12.34"
            return value
        }

        func basis(_ rate: String = "2.75") throws -> ExchangeRateBasis {
            try .init(
                pair: .init(source: .eur, destination: gel), rate: ExactDecimal(rate),
                provenance: .init(source: "Manual entry", date: fixture.day, manualOverride: true))
        }

        func prepare(_ value: NativeEntryDraft, rate: ExchangeRateBasis?) throws -> NativeEntryPrepared {
            try NativeEntryPreparation.prepare(
                value, amounts: .init(amount: Money("12.34", currency: .eur), rate: rate),
                read: fixture.read(book), deviceID: fixture.device, instant: fixture.instant)
        }
    }

    private func event(_ prepared: NativeEntryPrepared) throws -> LedgerEvent {
        guard case .event(let event) = try #require(prepared.command.operations.first) else {
            throw DomainValidationError.invalidState("event")
        }
        return event
    }

    @Test func expenseKeepsOriginalAmountRateAndMovesTheExactAccountAmount() throws {
        let setup = try Setup()
        let rate = try setup.basis()
        let prepared = try setup.prepare(setup.draft(), rate: rate)
        let event = try event(prepared)
        #expect(event.components.first?.amount == (try Money("12.34", currency: .eur)))
        #expect(event.components.first?.purpose == .expense)
        #expect(event.movements.first?.amount == (try Money("-33.94", currency: setup.gel)))
        #expect(event.content.conversionRates == [rate])
        let accepted = try setup.book.applying(prepared.command, at: setup.fixture.instant).book
        let balance = try accepted.balance(for: setup.gelReference, asOf: setup.fixture.day)
        #expect(try balance.basis == .anchored(Money("466.06", currency: setup.gel)))
    }

    @Test func incomeMovesTheExactAccountAmountIn() throws {
        let setup = try Setup()
        let event = try event(setup.prepare(setup.draft(.income), rate: setup.basis()))
        #expect(event.components.first?.purpose == .income)
        #expect(event.movements.first?.amount == (try Money("33.94", currency: setup.gel)))
    }

    @Test func missingOrReversedRateIsRefusedAndAmountOutsideChosenCurrencyToo() throws {
        let setup = try Setup()
        #expect(throws: DomainValidationError.missingReference("accepted conversion basis")) {
            try setup.prepare(setup.draft(), rate: nil)
        }
        let reversed = try ExchangeRateBasis(
            pair: .init(source: setup.gel, destination: .eur), rate: ExactDecimal("0.36"),
            provenance: .init(source: "Manual entry", date: setup.fixture.day, manualOverride: true))
        #expect(throws: DomainValidationError.missingReference("accepted conversion basis")) {
            try setup.prepare(setup.draft(), rate: reversed)
        }
        var plain = NativeEntryDraft(spaceID: setup.fixture.space, date: setup.fixture.day)
        plain.source = setup.gelReference
        #expect(throws: DomainValidationError.currencyMismatch) { try setup.prepare(plain, rate: nil) }
    }

    @Test func transferStaysInTheAccountCurrency() throws {
        let setup = try Setup()
        var value = try setup.draft()
        value = try value.selectingKind(.transfer, in: setup.book)
        #expect(value.foreignCurrency == nil)
        #expect(value.amountCurrency == setup.gel)
        #expect(value.amountText.isEmpty && value.rateText.isEmpty)
    }

    @Test func choosingTheAccountCurrencyEndsConversionAndAccountChangeKeepsTheAmount() throws {
        let setup = try Setup()
        var value = try setup.draft()
        value.rateText = "2.75"
        let back = try value.selectingCurrency(setup.gel, in: setup.book)
        #expect(back.foreignCurrency == nil && back.rateText.isEmpty)
        #expect(back.amountCurrency == setup.gel)
        let moved = try value.selectingSource(
            .init(spaceID: setup.fixture.space, id: setup.fixture.sourceUnit.id), in: setup.book)
        #expect(moved.foreignCurrency == nil)
        #expect(moved.amountText == "12.34")
        #expect(moved.rateText.isEmpty)
    }

    @Test func editRepeatAndDuplicateKeepTheOriginalCurrencyAndRate() throws {
        let setup = try Setup()
        let prepared = try setup.prepare(setup.draft(), rate: setup.basis())
        let accepted = try setup.book.applying(prepared.command, at: setup.fixture.instant).book
        let saved = try #require(accepted.events.first { $0.id == (try? event(prepared).id) })
        #expect(saved.isEditableInEntryForm)
        let edit = try NativeEntryDraft.editing(saved, book: accepted)
        #expect(edit.foreignCurrency == .eur)
        #expect(edit.amountCurrency == .eur)
        #expect(edit.rateText == "2.75")
        let copy = try NativeEntryDraft.repeating(
            .init(event: saved, book: accepted), book: accepted, date: setup.fixture.day,
            inputLocaleIdentifier: "en_US")
        #expect(copy.foreignCurrency == .eur)
        #expect(copy.eventID != saved.id)
        #expect(copy.rateText == "2.75")
    }

    @Test func savedRateFillsAnEmptyRateAndATypedRateIsManual() throws {
        let setup = try Setup()
        let stored = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: setup.gel), rate: ExactDecimal("2.8"),
            provenance: .init(source: "ECB", date: setup.fixture.day))
        let locale = Locale(identifier: "en_US")
        var value = try setup.draft()
        #expect(throws: (any Error).self) {
            try NativeEntryRate.basis(for: value, source: .eur, destination: setup.gel, rates: [], locale: locale)
        }
        #expect(
            try NativeEntryRate.basis(for: value, source: .eur, destination: setup.gel, rates: [stored], locale: locale)
                == stored)
        value.rateText = "2.75"
        let typed = try NativeEntryRate.basis(
            for: value, source: .eur, destination: setup.gel, rates: [stored], locale: locale)
        #expect(typed.rate == (try ExactDecimal("2.75")))
        #expect(typed.provenance.manualOverride)
        #expect(typed.provenance.date == setup.fixture.day)
    }

    @Test func aRateFromTheOtherDirectionKeepsItsSourceAndTheExactAccountAmount() throws {
        let setup = try Setup()
        let stored = try ExchangeRateBasis(
            pair: .init(source: setup.gel, destination: .eur), rate: ExactDecimal("0.36"),
            provenance: .init(source: "ECB", date: setup.fixture.day))
        let value = try setup.draft()
        let basis = try NativeEntryRate.basis(
            for: value, source: .eur, destination: setup.gel, rates: [stored], locale: .init(identifier: "en_US"))
        #expect(basis.rate == (try ExactDecimal("2.777777777778")))
        #expect(basis.provenance.source == "ECB")
        #expect(!basis.provenance.manualOverride)
    }

    @Test func aRateDatedAfterTheRecordIsNotOffered() throws {
        let setup = try Setup()
        let later = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: setup.gel), rate: ExactDecimal("2.8"),
            provenance: .init(source: "ECB", date: FinancialDate(year: 2026, month: 9, day: 25)))
        #expect(throws: (any Error).self) {
            try NativeEntryRate.basis(
                for: setup.draft(), source: .eur, destination: setup.gel, rates: [later],
                locale: .init(identifier: "en_US"))
        }
    }

    /// 10,000,000 IDR at 17,000 IDR per USD is USD 588.24. A rate of 0.000059 would move USD 590.00.
    @Test func aSmallInverseRateMovesTheExactAmount() throws {
        let setup = try Setup()
        let idr = try Currency(code: "IDR")
        let stored = try ExchangeRateBasis(
            pair: .init(source: setup.gel, destination: idr), rate: ExactDecimal("17000"),
            provenance: .init(source: "ECB", date: setup.fixture.day))
        let basis = try #require(
            try NativeEntryRate.savedRate(
                pair: .init(source: idr, destination: setup.gel), on: setup.fixture.day, rates: [stored]))
        let moved = try MoneyCalculations.converted(Money("10000000", currency: idr), using: basis).money
        #expect(moved == (try Money("588.24", currency: setup.gel)))
    }

    @Test func aTypedRateWinsOverASavedRateWithAnUnusableInverse() throws {
        let setup = try Setup()
        let stored = try ExchangeRateBasis(
            pair: .init(source: setup.gel, destination: .eur), rate: ExactDecimal("9000000000000"),
            provenance: .init(source: "ECB", date: setup.fixture.day))
        var value = try setup.draft()
        value.rateText = "2.75"
        let locale = Locale(identifier: "en_US")
        let typed = try NativeEntryRate.basis(
            for: value, source: .eur, destination: setup.gel, rates: [stored], locale: locale)
        #expect(typed.rate == (try ExactDecimal("2.75")))
    }

    @Test func movingARecordBeforeItsRateDateMakesTheSameValueManual() throws {
        let setup = try Setup()
        let prepared = try setup.prepare(setup.draft(), rate: setup.basis())
        let accepted = try setup.book.applying(prepared.command, at: setup.fixture.instant).book
        let saved = try #require(accepted.events.first { $0.id == (try? event(prepared).id) })
        var edit = try NativeEntryDraft.editing(saved, book: accepted)
        edit.date = try FinancialDate(year: 2020, month: 1, day: 1)
        let basis = try NativeEntryRate.basis(
            for: edit, source: .eur, destination: setup.gel, rates: [], locale: .init(identifier: "en_US"))
        #expect(basis.provenance.date == edit.date)
        #expect(basis.provenance.manualOverride)
    }

    @Test func aForeignTemplateKeepsItsAmountOnTheDefaultAccount() throws {
        let setup = try Setup()
        let seed = try #require(
            try NativeTemplateSeed.template(
                from: setup.draft(), amount: Money("12.34", currency: .eur), in: setup.book,
                at: setup.fixture.instant))
        let named = try EntryTemplate(
            metadata: seed.metadata, name: "Coffee", currency: seed.currency, candidate: seed.candidate,
            details: seed.details)
        let book = try setup.book.applying(
            setup.fixture.command("template", [.template(named)]), at: setup.fixture.instant
        ).book
        var draft = try NativeTemplateUse.draft(
            named, in: book, date: setup.fixture.day, locale: .init(identifier: "en_US"))
        draft = try draft.selectingSource(setup.gelReference, in: book)
        #expect(draft.foreignCurrency == .eur)
        #expect(draft.amountText == "12.34")
    }

    @Test func aFeeIsNotReadInTheNewCurrency() throws {
        let setup = try Setup()
        var value = try setup.draft()
        value.feeText = "5"
        #expect(try value.selectingCurrency(.usd, in: setup.book).feeText.isEmpty)
        #expect(try value.selectingSource(setup.gelReference, in: setup.book).feeText.isEmpty)
    }

    /// The bank credits 33.00 GEL for a refund that the purchase rate values at 33.94 GEL.
    @Test func aRefundOfAForeignPurchaseMovesTheCreditedAmount() throws {
        let setup = try Setup()
        let prepared = try setup.prepare(setup.draft(), rate: setup.basis())
        let accepted = try setup.book.applying(prepared.command, at: setup.fixture.instant).book
        let expense = try #require(accepted.events.first { $0.id == (try? event(prepared).id) })
        let command = try NativePurchaseRefund.prepare(
            of: expense, amount: Money("12.34", currency: .eur), credited: Money("33", currency: setup.gel),
            on: setup.fixture.day,
            read: setup.fixture.read(accepted), stamp: (setup.fixture.device, setup.fixture.instant))
        guard case .event(let refund) = try #require(command.operations.first) else {
            throw DomainValidationError.invalidState("event")
        }
        #expect(refund.movements.first?.amount == (try Money("33", currency: setup.gel)))
        #expect(
            try NativePurchaseRefund.rateDifference(
                of: expense, amount: Money("12.34", currency: .eur), credited: Money("33", currency: setup.gel),
                in: accepted) == Money("-0.94", currency: setup.gel))
        _ = try accepted.applying(command, at: setup.fixture.instant)
    }
}
