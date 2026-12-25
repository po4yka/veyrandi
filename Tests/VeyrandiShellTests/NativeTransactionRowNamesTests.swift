#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    @testable import VeyrandiUI

    @Suite("Names of a record row")
    struct NativeTransactionRowNamesTests {
        private let english = Localizer(locale: Locale(identifier: "en"))

        @Test("A row with a note as its title keeps the payee in its details")
        func payeeStaysInDetails() throws {
            let fixture = try TransactionQueryFixture()
            let book = try fixture.book()
            let names = NativeTransactionRowNames(
                event: fixture.expense, book: book, hidden: false, localizer: english)
            #expect(names.title == "Café lunch table 24")
            #expect(names.details.contains("Corner shop"))
        }

        @Test("A transfer names the account it leaves, then the account it enters")
        func transferOrder() throws {
            let space = SpaceID()
            let instant = Date(timeIntervalSince1970: 1_790_208_000)
            let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
            let savings = try Account(metadata: metadata, name: "Savings", type: .bank)
            let checking = try Account(metadata: metadata, name: "Checking", type: .bank)
            let into = try AccountUnit(
                metadata: metadata, account: .init(spaceID: space, id: savings.id), currency: .eur)
            let from = try AccountUnit(
                metadata: metadata, account: .init(spaceID: space, id: checking.id), currency: .eur)
            let money = try Money("40", currency: .eur)
            let component = try EventComponent(metadata: metadata, purpose: .transferPrincipal, amount: money)
            let reference = ScopedReference<EventComponent>(spaceID: space, id: component.id)
            let movements = try [
                AccountMovement(metadata: metadata, component: reference, unit: into, amount: money),
                AccountMovement(metadata: metadata, component: reference, unit: from, amount: money.negated()),
            ]
            let event = try LedgerEvent(
                metadata: metadata,
                dates: .init(financialDate: FinancialDate(year: 2026, month: 9, day: 24), recordedAt: instant),
                content: .init(components: [component], movements: movements))
            let book = try LedgerBook(
                spaceID: space, accounts: [savings, checking], units: [into, from], events: [event], catalog: .init())
            let names = NativeTransactionRowNames(event: event, book: book, hidden: false, localizer: english)
            #expect(names.account == "Checking → Savings")
            #expect(names.spokenAccount == "Checking, Transfer to Savings")
            let hidden = NativeTransactionRowNames(event: event, book: book, hidden: true, localizer: english)
            #expect(hidden.account == NativeNameMask.name("Checking → Savings", hidden: true))
            let arabic = Localizer(locale: AppLanguage.arabic.locale)
            let mirrored = NativeTransactionRowNames(event: event, book: book, hidden: false, localizer: arabic)
            #expect(mirrored.account == ["Checking", "Savings"].joinedByArrow(in: arabic.locale))
        }
    }
#endif
