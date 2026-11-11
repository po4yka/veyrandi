import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeAccountCorrectionTests {
    @Test func correctedOpeningRetainsIdentitiesAndAffectsAcceptedBalanceOnce() throws {
        let fixture = try NativeEntryFixture()
        let original = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let action = NativeAccountCorrection()
        let terms = try NativeAccountTerms(
            name: "Corrected", type: .bank, opening: Money("450.25", currency: .eur), date: fixture.day)
        let command = try action.prepare(
            source: .init(account: fixture.source, opening: fixture.sourceOpening, read: read(original)),
            terms: terms, deviceID: fixture.device, at: fixture.instant)
        let accepted = try original.applying(command, at: fixture.instant).book
        #expect(accepted.accounts.first { $0.id == fixture.source.id }?.name == "Corrected")
        #expect(accepted.units == original.units)
        #expect(accepted.openings.first { $0.id == fixture.sourceOpening.id }?.amount == terms.opening)
        let balance = try accepted.balance(
            for: .init(spaceID: fixture.space, id: fixture.sourceUnit.id), asOf: fixture.day)
        #expect(balance.basis == .anchored(terms.opening))
        let replay = try accepted.applying(command, at: fixture.instant.addingTimeInterval(1)).book
        #expect(replay == accepted)
    }

    @Test func useForPlanFundingFollowsTheSettingAndNeverFundsCredit() throws {
        let fixture = try NativeEntryFixture()
        let original = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        #expect(fixture.source.inclusion.liquidFunding)
        let source = try NativeAccountCorrectionSource(
            account: fixture.source, opening: fixture.sourceOpening, read: read(original))
        let off = NativeAccountTerms(
            name: "Bank", type: fixture.source.type, opening: fixture.sourceOpening.amount, date: fixture.day,
            liquidFunding: false)
        let accepted = try original.applying(
            NativeAccountCorrection().prepare(
                source: source, terms: off, deviceID: fixture.device, at: fixture.instant),
            at: fixture.instant
        ).book
        let account = try #require(accepted.accounts.first { $0.id == fixture.source.id })
        #expect(account.inclusion.liquidFunding == false)
        let back = NativeAccountTerms(
            name: "Bank", type: account.type, opening: fixture.sourceOpening.amount, date: fixture.day,
            liquidFunding: true)
        let opening = try #require(accepted.openings.first { $0.id == fixture.sourceOpening.id })
        let restored = try accepted.applying(
            NativeAccountCorrection().prepare(
                source: .init(account: account, opening: opening, read: read(accepted)), terms: back,
                deviceID: fixture.device, at: fixture.instant.addingTimeInterval(1)),
            at: fixture.instant.addingTimeInterval(1)
        ).book
        #expect(restored.accounts.first { $0.id == fixture.source.id }?.inclusion.liquidFunding == true)
    }

    @Test func changedCurrencyIsRejected() throws {
        let fixture = try NativeEntryFixture()
        let original = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let action = NativeAccountCorrection()
        let wrongCurrency = try NativeAccountTerms(
            name: "Other", type: .bank, opening: Money("450", currency: .usd), date: fixture.day)
        #expect(throws: DomainValidationError.currencyMismatch) {
            try action.prepare(
                source: .init(account: fixture.source, opening: fixture.sourceOpening, read: read(original)),
                terms: wrongCurrency, deviceID: fixture.device, at: fixture.instant)
        }
    }

    @Test func staleSourceAndHistoricalTypeChangesAreRejected() throws {
        let fixture = try NativeEntryFixture()
        let original = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let action = NativeAccountCorrection()
        let source = try NativeAccountCorrectionSource(
            account: fixture.source, opening: fixture.sourceOpening, read: read(original))
        let terms = try NativeAccountTerms(
            name: "Corrected", type: .bank, opening: Money("450.25", currency: .eur), date: fixture.day)
        let accepted = try original.applying(
            action.prepare(source: source, terms: terms, deviceID: fixture.device, at: fixture.instant),
            at: fixture.instant
        ).book
        let stale = try NativeAccountCorrectionSource(
            account: fixture.source, opening: fixture.sourceOpening, read: read(accepted))
        #expect(throws: DomainValidationError.conflict) {
            try NativeAccountCorrection().prepare(
                source: stale, terms: terms, deviceID: fixture.device, at: fixture.instant)
        }
        let changedType = NativeAccountTerms(name: terms.name, type: .cash, opening: terms.opening, date: terms.date)
        #expect(throws: DomainValidationError.invalidState("historical account type")) {
            try action.prepare(source: source, terms: changedType, deviceID: fixture.device, at: fixture.instant)
        }
    }

    private func read(_ book: LedgerBook) throws -> FinancialEngineRead {
        let owner = try LocalIdentity(displayName: "Synthetic account owner")
        return try .init(
            ledger: book,
            basis: .init(
                spaceID: book.spaceID, principal: owner.id, storeID: UUID(),
                storeGeneration: book.generation, accessRevision: .init(spaceID: book.spaceID, generation: .initial)))
    }
}
