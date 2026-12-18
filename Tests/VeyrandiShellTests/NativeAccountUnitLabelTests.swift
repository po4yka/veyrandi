import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

struct NativeAccountUnitLabelTests {
    @Test("Hidden account names keep their words and show each digit as a dot in English and Russian")
    func acceptedAccounts() throws {
        let fixture = try AccountLabelFixture()
        #expect(fixture.book.units.count == 3)
        #expect(fixture.book.journal.count == 3)
        #expect(try label(fixture.first, fixture.book, hidden: true, language: "en_US") == "Salary EUR••• more · EUR")
        #expect(try label(fixture.second, fixture.book, hidden: true, language: "en_US") == "Salary EUR••• more · EUR")
        #expect(try label(fixture.first, fixture.book, hidden: true, language: "ru_RU") == "Salary EUR••• more · EUR")
        #expect(try label(fixture.second, fixture.book, hidden: true, language: "ru_RU") == "Salary EUR••• more · EUR")
        #expect(try label(fixture.first, fixture.book, hidden: false, language: "en_US") == "Salary EUR900 more · EUR")
        #expect(try label(fixture.second, fixture.book, hidden: false, language: "ru_RU") == "Salary EUR900 more · EUR")
        let eurChoices = fixture.book.units.filter { $0.currency == .eur }
        #expect(eurChoices.map(\.id) == [fixture.first.id, fixture.second.id])
        #expect(
            try label(.init(spaceID: fixture.book.spaceID, id: eurChoices[1].id), fixture.book, hidden: true)
                == "Salary EUR••• more · EUR")
        let fiveHundred = try Money("500", currency: .eur)
        let hundred = try Money("100", currency: .eur)
        #expect(try fixture.book.balance(for: fixture.first, asOf: fixture.day).basis == .anchored(fiveHundred))
        #expect(try fixture.book.balance(for: fixture.second, asOf: fixture.day).basis == .anchored(hundred))
        #expect(fixture.book.events.isEmpty)
    }

    @Test("The non-failing label matches the throwing label and gives nil for a foreign or missing unit")
    func labelIfInBook() throws {
        let fixture = try AccountLabelFixture()
        let english = Locale(identifier: "en_US")
        for reference in [fixture.first, fixture.second] {
            for hidden in [true, false] {
                #expect(
                    NativeAccountUnitLabel.textIfInBook(
                        for: reference, in: fixture.book, hidden: hidden, locale: english)
                        == (try label(reference, fixture.book, hidden: hidden)))
            }
        }
        let foreign = ScopedReference<AccountUnit>(spaceID: SpaceID(), id: fixture.first.id)
        #expect(
            NativeAccountUnitLabel.textIfInBook(for: foreign, in: fixture.book, hidden: true, locale: english) == nil)
        let missing = ScopedReference<AccountUnit>(spaceID: fixture.book.spaceID, id: .init())
        #expect(
            NativeAccountUnitLabel.textIfInBook(for: missing, in: fixture.book, hidden: false, locale: english) == nil)
    }

    @Test("Foreign, missing and duplicate accepted contexts cannot be resolved by matching a name or currency")
    func referenceGuards() throws {
        let fixture = try AccountLabelFixture()
        let foreign = ScopedReference<AccountUnit>(spaceID: SpaceID(), id: fixture.first.id)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try label(foreign, fixture.book, hidden: true)
        }
        #expect(throws: DomainValidationError.missingReference("display account unit")) {
            try label(.init(spaceID: fixture.book.spaceID, id: .init()), fixture.book, hidden: false)
        }
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try LedgerBook(
                spaceID: fixture.book.spaceID, accounts: fixture.book.accounts,
                units: fixture.book.units + [fixture.book.units[0]], openings: fixture.book.openings)
        }
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try LedgerBook(
                spaceID: fixture.book.spaceID, accounts: fixture.book.accounts + [fixture.book.accounts[0]],
                units: fixture.book.units, openings: fixture.book.openings)
        }
    }

    @Test("Retained archived units still own their original ordinal after accepted lifecycle commands")
    func retainedInactiveUnit() throws {
        let fixture = try AccountLabelFixture()
        let first = fixture.book.units[0]
        let account = try #require(fixture.book.accounts.first { $0.id == first.account.id })
        let metadata = try RecordMetadata(
            spaceID: fixture.book.spaceID, revision: .initial, createdAt: account.metadata.createdAt, state: .archived)
        let archivedAccount = try Account(
            id: account.id, metadata: metadata, name: account.name, type: account.type, inclusion: account.inclusion)
        let archivedUnit = try AccountUnit(
            id: first.id, metadata: metadata, account: first.account, currency: first.currency)
        let command = try LedgerCommand(
            identity: .init(
                payloadDigest: "explicit archived display context",
                expectedRevisions: [
                    .init(target: .account(first.account), revision: account.metadata.revision),
                    .init(
                        target: .unit(.init(spaceID: fixture.book.spaceID, id: first.id)),
                        revision: first.metadata.revision),
                ]),
            operations: [.account(archivedAccount), .unit(archivedUnit)], authorDeviceID: UUID())
        let accepted = try fixture.book.applying(command, at: account.metadata.createdAt).book
        #expect(!accepted.units[0].metadata.state.isActive)
        #expect(accepted.units.count == 3)
        #expect(try label(fixture.first, accepted, hidden: true) == "Salary EUR••• more · EUR")
        #expect(try label(fixture.second, accepted, hidden: true) == "Salary EUR••• more · EUR")
        #expect(accepted.events.isEmpty)
    }

    private func label(
        _ reference: ScopedReference<AccountUnit>, _ book: LedgerBook, hidden: Bool, language: String = "en_US"
    ) throws -> String {
        try NativeAccountUnitLabel.text(for: reference, in: book, hidden: hidden, locale: .init(identifier: language))
    }
}

private struct AccountLabelFixture {
    let book: LedgerBook
    let first: ScopedReference<AccountUnit>
    let second: ScopedReference<AccountUnit>
    let day: FinancialDate

    init() throws {
        day = try FinancialDate(year: 2026, month: 10, day: 15)
        let space = SpaceID()
        let instant = Date(timeIntervalSince1970: 0)
        let device = UUID()
        var accepted = try LedgerBook(spaceID: space)
        var references: [ScopedReference<AccountUnit>] = []
        for (code, amount, name) in [
            ("USD", "25", "Earlier retained unit"),
            ("EUR", "500", "Salary EUR900 more"),
            ("EUR", "100", "Salary EUR900 more"),
        ] {
            let setup = NativeAccountSetup()
            let command = try setup.command(
                .init(name: name, type: .cash, opening: Money(amount, currency: Currency(code: code)), date: day),
                spaceID: space, deviceID: device, instant: instant)
            accepted = try accepted.applying(command, at: instant).book
            references.append(.init(spaceID: space, id: setup.unitID))
        }
        book = accepted
        first = references[1]
        second = references[2]
    }
}
