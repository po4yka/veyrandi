import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeAutomationTests {
    private let fixture: NativeEntryFixture
    private let book: LedgerBook
    private let groceries: VeyrandiCore.Category
    private let salary: VeyrandiCore.Category

    init() throws {
        let fixture = try NativeEntryFixture()
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let groceries = try VeyrandiCore.Category(
            metadata: metadata, name: "Groceries", applicability: .expense,
            color: .housing)
        let salary = try VeyrandiCore.Category(
            metadata: metadata, name: "Salary", applicability: .income,
            color: .housing)
        var book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        book = try book.applying(
            fixture.command("catalog", [.category(groceries), .category(salary)]), at: fixture.instant
        ).book
        self.fixture = fixture
        self.book = book
        self.groceries = groceries
        self.salary = salary
    }

    private func request(
        kind: NativeEntryKind = .expense, amount: String = "12.50", currency: String = "EUR",
        spaceID: UUID? = nil, source: UUID? = nil, destination: UUID? = nil, category: UUID? = nil
    ) -> NativeAutomationEntryRequest {
        NativeAutomationEntryRequest(
            spaceID: spaceID ?? fixture.space.rawValue, kind: kind, amountText: amount, currency: currency,
            date: fixture.day, sourceUnitID: source ?? fixture.sourceUnit.id.rawValue,
            destinationUnitID: destination, categoryID: category, note: "Shortcut")
    }

    private func catalog(
        hidden: Bool = false, in value: LedgerBook? = nil
    ) -> NativeAutomationCatalog {
        NativeAutomationCatalog.make(
            book: value ?? book, spaceName: "Synthetic book", today: fixture.day, upcoming: [], amountsHidden: hidden,
        )
    }

    @Test func expenseBecomesAnUnsavedDraftThatTheNormalWriterAccepts() throws {
        let draft = try request(category: groceries.id.rawValue).draft(in: book, locale: Locale(identifier: "ru_RU"))
        #expect(draft.kind == .expense)
        #expect(draft.amountText == "12,50")
        #expect(draft.source?.id == fixture.sourceUnit.id)
        #expect(draft.category?.id == groceries.id)
        #expect(draft.prepared == nil)
        #expect(draft.ruleChoiceConfirmed == false)
        #expect(book.events.isEmpty)
    }

    @Test func transferKeepsBothExplicitAccounts() throws {
        let draft = try request(kind: .transfer, destination: fixture.destinationUnit.id.rawValue)
            .draft(in: book, locale: Locale(identifier: "en_US"))
        #expect(draft.kind == .transfer)
        #expect(draft.destination?.id == fixture.destinationUnit.id)
        #expect(draft.category == nil)
    }

    private static let invalid: [(amount: String, currency: String, failure: NativeAutomationEntryFailure)] = [
        ("0", "EUR", .invalidAmount),
        ("-1", "EUR", .invalidAmount),
        ("1.234", "EUR", .invalidAmount),
        ("not", "EUR", .invalidAmount),
        ("1", "XX", .unsupportedCurrency),
        ("1", "USD", .currencyMismatch),
    ]

    @Test(arguments: invalid) func invalidAmountOrCurrencyCreatesNoDraft(
        amount: String, currency: String, failure: NativeAutomationEntryFailure
    ) {
        #expect(throws: failure) {
            try request(amount: amount, currency: currency).draft(in: book, locale: .init(identifier: "en_US"))
        }
    }

    @Test func staleOrWrongReferencesFailWithoutNameSubstitution() {
        let locale = Locale(identifier: "en_US")
        #expect(throws: NativeAutomationEntryFailure.bookChanged) {
            try request(spaceID: UUID()).draft(in: book, locale: locale)
        }
        #expect(throws: NativeAutomationEntryFailure.missingAccount) {
            try request(source: UUID()).draft(in: book, locale: locale)
        }
        #expect(throws: NativeAutomationEntryFailure.missingAccount) {
            try request(kind: .transfer).draft(in: book, locale: locale)
        }
        #expect(throws: NativeAutomationEntryFailure.sameAccount) {
            try request(kind: .transfer, destination: fixture.sourceUnit.id.rawValue).draft(in: book, locale: locale)
        }
        #expect(throws: NativeAutomationEntryFailure.missingCategory) {
            try request(category: UUID()).draft(in: book, locale: locale)
        }
        #expect(throws: NativeAutomationEntryFailure.missingCategory) {
            try request(category: salary.id.rawValue).draft(in: book, locale: locale)
        }
    }

    @Test func catalogValidatesTheSameRulesBeforeTheAppOpens() throws {
        try request(category: groceries.id.rawValue).validate(in: catalog())
        #expect(throws: NativeAutomationEntryFailure.missingCategory) {
            try request(category: salary.id.rawValue).validate(in: catalog())
        }
    }

    private func booked(_ amounts: [String]) throws -> LedgerBook {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let events = try amounts.map { amount -> LedgerEvent in
            let component = try EventComponent(
                metadata: metadata, purpose: .expense, amount: Money(amount, currency: .eur))
            let reference = ScopedReference<EventComponent>(spaceID: fixture.space, id: component.id)
            let move = try AccountMovement(
                metadata: metadata, component: reference, unit: fixture.sourceUnit,
                amount: Money("-" + amount, currency: .eur))
            return try LedgerEvent(
                metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.instant),
                content: .init(components: [component], movements: [move]))
        }
        return try book.applying(fixture.command("records", events.map { .event($0) }), at: fixture.instant).book
    }

    @Test func recordsFindReturnsSignedOriginalCurrencyTotal() throws {
        let result = catalog(in: try booked(["10", "2.50"])).find(.init(kind: .record))
        #expect(result.items.count == 2)
        #expect(result.truncated == false)
        #expect(result.totals == [try Money("-12.50", currency: .eur)])
    }

    @Test func findIsBoundedAndReportsTruncation() throws {
        let result = catalog(in: try booked(["1", "2", "3"])).find(.init(kind: .record, limit: 2))
        #expect(result.items.count == 2)
        #expect(result.truncated)
        #expect(result.totals.isEmpty)
    }

    @Test func findFiltersByTextAndDate() throws {
        let value = catalog()
        #expect(value.find(.init(kind: .category, text: "groc")).items.map(\.name) == ["Groceries"])
        #expect(value.find(.init(kind: .account)).items.count == 2)
        let later = try FinancialDate(year: 2026, month: 10, day: 1)
        let records = catalog(in: try booked(["1"]))
        #expect(records.find(.init(kind: .record, from: later)).items.isEmpty)
        #expect(records.find(.init(kind: .record, through: later)).items.count == 1)
        let earlier = try FinancialDate(year: 2026, month: 1, day: 1)
        #expect(records.find(.init(kind: .record, from: later, through: earlier)).items.isEmpty)
    }

    @Test func hiddenCatalogWithholdsEveryAmountAndTotal() throws {
        let ledger = try booked(["10"])
        let visible = catalog(in: ledger)
        let value = catalog(hidden: true, in: ledger)
        #expect(value.spaceName != visible.spaceName)
        #expect(value.items.map(\.id) == visible.items.map(\.id))
        #expect(value.items.allSatisfy { $0.amount == nil && $0.name.hasPrefix("#") })
        #expect(value.find(.init(kind: .account, text: "Source")).items.isEmpty)
        #expect(value.find(.init(kind: .category, text: "Groceries")).items.isEmpty)
        let data = try NativeAutomationCatalog.encode(value)
        let stored = try #require(String(data: data, encoding: .utf8))
        for name in ["Synthetic book", "Groceries", "Shortcut", "Source"] {
            #expect(!stored.contains(name))
        }
        let result = value.find(.init(kind: .record))
        #expect(result.items.count == 1)
        #expect(result.items.allSatisfy { $0.amount == nil })
        #expect(result.totals.isEmpty)
        #expect(result.amountsHidden)
    }

    private func dueCatalog(_ amounts: [SystemSurfaceAmount?]) -> NativeAutomationCatalog {
        let upcoming = amounts.enumerated().map { index, amount in
            SystemSurfaceUpcoming.Item(
                id: "due-\(index)", date: fixture.day, title: "Due", amount: amount, kind: .recorded, eventID: nil,
                subscriptionID: nil, accountName: nil)
        }
        return .make(
            book: book, spaceName: "Synthetic book", today: fixture.day, upcoming: upcoming, amountsHidden: false)
    }

    @Test func dueTotalNeedsEveryAmountToBeExact() throws {
        let known = SystemSurfaceAmount(try Money("10", currency: Currency(code: "EUR")))
        let estimated = SystemSurfaceAmount(try Money("10", currency: Currency(code: "EUR")), isEstimated: true)
        #expect(dueCatalog([known, known]).find(.init(kind: .due)).totals.map(\.amount.decimalValue) == [20])
        #expect(dueCatalog([known, nil]).find(.init(kind: .due)).totals.isEmpty)
        #expect(dueCatalog([known, estimated]).find(.init(kind: .due)).totals.isEmpty)
    }

    @Test func aPastDayIsNoLongerDueInAnOlderCatalog() throws {
        let value = dueCatalog([nil])
        let later = try FinancialDate(year: fixture.day.year + 1, month: 1, day: 1)
        #expect(value.find(.init(kind: .due)).items.count == 1)
        #expect(value.find(.init(kind: .due), today: later).items.isEmpty)
    }

    @Test func catalogSurvivesItsFile() throws {
        let value = catalog(in: try booked(["10"]))
        let data = try NativeAutomationCatalog.encode(value)
        #expect(try NativeAutomationCatalog.decode(data) == value)
    }
}
