import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeEntryAvailabilityTests {
    private let fixture: NativeEntryFixture
    private let book: LedgerBook
    private let locale = Locale(identifier: "en_US")

    init() throws {
        fixture = try NativeEntryFixture()
        book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
    }

    private func draft() -> NativeEntryDraft {
        var value = NativeEntryDraft(spaceID: fixture.space, date: fixture.day, kind: .expense)
        value.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        value.amountText = "12.34"
        return value
    }

    private func orphan() -> NativeEntryDraft {
        var value = draft()
        value.source = .init(spaceID: fixture.space, id: EntityID<AccountUnit>())
        return value
    }

    private func gelRate(_ value: String = "2.8") throws -> ExchangeRateBasis {
        try ExchangeRateBasis(
            pair: .init(source: .eur, destination: Currency(code: "GEL")), rate: ExactDecimal(value),
            provenance: .init(source: "ECB", date: fixture.day))
    }

    @Test func rulesResolveForAKnownAccountAndAreEmptyOtherwise() throws {
        let value = draft()
        let expected = try? NativeRuleSuggestion.resolve(value, in: book)
        #expect(NativeRuleSuggestion.resolveIfAvailable(value, in: book) == expected)
        let rules = (try? NativeRuleSuggestion.effectiveRules(value, in: book)) ?? []
        #expect(NativeRuleSuggestion.effectiveRulesIfAvailable(value, in: book) == rules)
        let applied = try? NativeRuleSuggestion.applying(to: value, in: book)
        #expect(NativeRuleSuggestion.applyingIfAvailable(to: value, in: book) == applied)
    }

    @Test func rulesFailForAnUnknownAccount() throws {
        let value = orphan()
        let resolved = try? NativeRuleSuggestion.resolve(value, in: book)
        let applied = try? NativeRuleSuggestion.applying(to: value, in: book)
        #expect(NativeRuleSuggestion.resolveIfAvailable(value, in: book) == resolved)
        #expect(NativeRuleSuggestion.applyingIfAvailable(to: value, in: book) == applied)
        #expect(NativeRuleSuggestion.effectiveRulesIfAvailable(value, in: book).isEmpty)
    }

    @Test func savedRatesAreFoundOnlyWhenTheyExist() throws {
        let stored = try gelRate()
        let gel = try Currency(code: "GEL")
        let pair = CurrencyPair(source: .eur, destination: gel)
        #expect(NativeEntryRate.savedRateIfAvailable(pair: pair, on: fixture.day, rates: [stored]) == stored)
        #expect(NativeEntryRate.savedRateIfAvailable(pair: pair, on: fixture.day, rates: []) == nil)
        let value = draft()
        #expect(
            NativeEntryRate.basisIfAvailable(
                for: value, source: .eur, destination: gel, rates: [stored], locale: locale) == stored)
        #expect(
            NativeEntryRate.basisIfAvailable(
                for: value, source: .eur, destination: gel, rates: [], locale: locale) == nil)
    }

    @Test func arithmeticEvaluatesOrReturnsNil() throws {
        #expect(
            NativeEntryArithmetic.evaluateIfAvailable("1+2", maximumFractionDigits: 2, localeIdentifier: "en_US")
                == (try ExactDecimal("3")))
        #expect(
            NativeEntryArithmetic.evaluateIfAvailable("1+", maximumFractionDigits: 2, localeIdentifier: "en_US")
                == nil)
    }

    @Test func templatesFollowTheDraftAmount() throws {
        let amount = try Money("20", currency: .eur)
        let seed = try #require(
            NativeTemplateSeed.templateIfAvailable(from: draft(), amount: amount, in: book, at: fixture.instant))
        #expect(seed.candidate.amount == amount)
        let missing = NativeTemplateSeed.templateIfAvailable(
            from: orphan(), amount: amount, in: book, at: fixture.instant)
        let thrown = try? NativeTemplateSeed.template(from: orphan(), amount: amount, in: book, at: fixture.instant)
        #expect(missing == thrown)
    }

    @Test func selectingACurrencyKeepsTheDraft() throws {
        let value = draft()
        let usd = try Currency(code: "USD")
        let changed = try #require(value.selectingCurrencyIfAvailable(usd, in: book))
        #expect(changed == (try value.selectingCurrency(usd, in: book)))
        let broken = orphan().selectingCurrencyIfAvailable(usd, in: book)
        #expect(broken == (try? orphan().selectingCurrency(usd, in: book)))
    }

    @Test func accountSetupBuildsACommandOrReturnsNil() throws {
        let day = fixture.day
        let setup = NativeAccountSetup()
        let terms = NativeAccountTerms(
            name: "Reserve", type: .bank, opening: try Money("1000", currency: .eur), date: day)
        let command = try #require(
            setup.commandIfAvailable(terms, spaceID: fixture.space, deviceID: fixture.device, instant: fixture.instant))
        #expect(!command.operations.isEmpty)
        let unnamed = NativeAccountTerms(
            name: "", type: .bank, opening: try Money("1000", currency: .eur), date: day)
        #expect(
            setup.commandIfAvailable(
                unnamed, spaceID: fixture.space, deviceID: fixture.device, instant: fixture.instant)
                == nil)
    }

    @Test func conversionRoundsToTheDestinationOrReturnsNil() throws {
        let rate = try gelRate()
        let converted = MoneyCalculations.convertedMoneyIfAvailable(try Money("10", currency: .eur), using: rate)
        #expect(converted == (try Money("28", currency: Currency(code: "GEL"))))
        let huge = try Money("99999999999999999999999999999999999999", currency: .eur)
        #expect(MoneyCalculations.convertedMoneyIfAvailable(huge, using: rate) == nil)
    }
}
