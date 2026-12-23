import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@Suite("Native bank file mapping and commit")
struct NativeImportEvaluationTests {
    static let text = """
        Date\tAmount\tCurrency\tAccount\tAccount type\tCategory\tPayee\tNote
        2026-10-01\t-12.50\tEUR\tSource\t\tFood:Cafe 🍕\t\tLunch
        2026-10-02\t-30\tGEL\tTravel card\tcard\tTravel > Taxi\tBolt\t
        2026-10-03\t1500\tEUR\tSource\t\tSalary\t\t
        2026-10-04\tabc\tEUR\tSource\t\t\t\t
        2026-10-05\t-5\tUSD\tSource\t\t\t\t
        2026-10-06\t-7\tGEL\tTravel card\t\tTravel > Taxi\t\t
        """

    struct Context {
        let fixture: NativeEntryFixture
        let book: LedgerBook
        let food: VeyrandiCore.Category
        let file: NativeImportFile
        let settings: NativeImportSettings
    }

    static func context() throws -> Context {
        let fixture = try NativeEntryFixture()
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let food = try VeyrandiCore.Category(metadata: metadata, name: "Food", color: .housing)
        let salary = try VeyrandiCore.Category(
            metadata: metadata, name: "Salary", applicability: .income,
            color: .housing)
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
            .applying(fixture.command("catalog", [.category(food), .category(salary)]), at: fixture.instant).book
        let file = try NativeImportFile.open(Data(text.utf8), fileName: "Bank-export.tsv")
        let settings = NativeImportSettings.suggested(for: file)
        return .init(fixture: fixture, book: book, food: food, file: file, settings: settings)
    }

    @Test("Header names, date format, and decimal comma are proposed from the table")
    func suggestion() throws {
        let file = try NativeImportFile.open(
            Data("Дата;Сумма;Валюта;Примечание\n01.10.2026;-1.234,56;EUR;x\n31.10.2026;12,5;EUR;y\n".utf8),
            fileName: "export.csv")
        let settings = NativeImportSettings.suggested(for: file)
        #expect(settings.columns == [.date: "Дата", .amount: "Сумма", .currency: "Валюта", .note: "Примечание"])
        #expect(settings.dateFormat == "dd.MM.yyyy")
        #expect(settings.decimalSeparator == ",")
    }

    @Test("The Russian header for a description maps to the note, as Description does")
    func descriptionHeader() throws {
        for (text, header) in [
            ("Дата;Описание;Сумма\n01.10.2026;Кафе;-5,50\n", "Описание"),
            ("Date;Description;Amount\n01.10.2026;Cafe;-5,50\n", "Description"),
        ] {
            let file = try NativeImportFile.open(Data(text.utf8), fileName: "export.csv")
            #expect(NativeImportSettings.suggested(for: file).columns[.note] == header)
        }
    }

    @Test("German bank columns are proposed from a Windows-1252 file")
    func germanHeaders() throws {
        let text = """
            Buchungstag;Zahlungsempfänger;Verwendungszweck;Betrag;Währung;Kategorie
            01.10.2026;Bäckerei;Brötchen;-1.234,56;EUR;Essen
            """
        let data = try #require(text.data(using: .windowsCP1252))
        let file = try NativeImportFile.open(data, fileName: "umsaetze.csv")
        let settings = NativeImportSettings.suggested(for: file)
        #expect(
            settings.columns == [
                .date: "Buchungstag", .payee: "Zahlungsempfänger", .note: "Verwendungszweck", .amount: "Betrag",
                .currency: "Währung", .category: "Kategorie",
            ])
        #expect(settings.dateFormat == "dd.MM.yyyy")
        #expect(settings.decimalSeparator == ",")
    }

    @Test("Rows map to existing and planned accounts, new groups, and new categories")
    func evaluation() throws {
        let context = try Self.context()
        let preview = NativeImportEvaluation.evaluate(context.file, settings: context.settings, book: context.book)
        #expect(preview.readyRows.map(\.id) == ["row 1", "row 2", "row 3", "row 6"])
        #expect(preview.rows[3].state == .failed([.amount]))
        #expect(preview.rows[4].state == .failed([.currency]))
        let gel = try Currency(code: "GEL")
        #expect(
            preview.readyRows.map(\.amount) == [
                try Money("12.50", currency: .eur), try Money("30", currency: gel), try Money("1500", currency: .eur),
                try Money("7", currency: gel),
            ])
        #expect(preview.readyRows.map(\.isIncome) == [false, false, true, false])
        let plan = try #require(preview.createdAccounts.first)
        #expect(preview.createdAccounts.count == 1)
        #expect(plan.name == "Travel card")
        #expect(plan.type == .credit)
        #expect(plan.currency == gel)
        #expect(plan.openingDate == (try FinancialDate(year: 2026, month: 10, day: 1)))
        #expect(plan.rowCount == 2)
        #expect(preview.createdGroups == ["Travel"])
        #expect(preview.createdCategories.map(\.name) == ["Cafe", "Taxi"])
        #expect(preview.createdCategories[0].existingGroup?.id == context.food.id)
        #expect(preview.rows[0].note == "Lunch")
        #expect(preview.rows[1].note == "Bolt")
        #expect(preview.canCommit)
    }

    @Test("A name shared by two open accounts needs an explicit mapping")
    func ambiguousAccountMapping() throws {
        let fixture = try NativeEntryFixture()
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let other = try Account(metadata: metadata, name: fixture.source.name, type: .bank)
        let unit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: fixture.space, id: other.id), currency: .eur)
        let opening = try AccountOpening(
            metadata: metadata, unit: unit, amount: Money("200", currency: .eur), date: fixture.day)
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
            .applying(
                fixture.command("another account", [.account(other), .unit(unit), .opening(opening)]),
                at: fixture.instant
            ).book
        let file = try NativeImportFile.open(
            Data("Date,Amount,Account,Currency\n2026-09-24,-12.50,Source,EUR\n".utf8), fileName: "bank.csv")
        var settings = NativeImportSettings.suggested(for: file, target: fixture.sourceUnit.id)
        let unresolved = NativeImportEvaluation.evaluate(file, settings: settings, book: book)
        #expect(unresolved.rows.map(\.state) == [.failed([.account])])
        #expect(!unresolved.canCommit)

        let group = try #require(unresolved.ambiguousAccounts.first)
        #expect(group.candidates == [other.id, fixture.source.id])
        settings.ambiguousAccounts[group.id] = fixture.sourceUnit.id
        let preview = NativeImportEvaluation.evaluate(file, settings: settings, book: book)
        let command = try NativeImportCommand.prepare(
            preview, file: file, read: fixture.read(book), deviceID: fixture.device, instant: fixture.instant)
        let result = try book.applying(command, at: fixture.instant).book
        #expect(
            try result.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("487.50", currency: .eur)))
        #expect(
            try result.balance(for: opening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("200", currency: .eur)))
    }

    @Test("The commit writes accounts, groups, categories, and records once; a second import finds duplicates")
    func commit() throws {
        let context = try Self.context()
        let fixture = context.fixture
        let preview = NativeImportEvaluation.evaluate(context.file, settings: context.settings, book: context.book)
        let command = try NativeImportCommand.prepare(
            preview, file: context.file, read: fixture.read(context.book), deviceID: fixture.device,
            instant: fixture.instant)
        let book = try context.book.applying(command, at: fixture.instant).book
        #expect(book.accounts.map(\.name).sorted() == ["Destination", "Source", "Travel card"])
        let travel = try #require(book.accounts.first { $0.name == "Travel card" })
        #expect(travel.type == .credit)
        let unit = try #require(book.units.first { $0.account.id == travel.id })
        #expect(unit.currency.code == "GEL")
        #expect(book.openings.first { $0.accountUnit.id == unit.id }?.amount.isZero == true)
        let categories = Dictionary(uniqueKeysWithValues: book.catalog.categories.map { ($0.name, $0) })
        #expect(categories["Cafe"]?.parent?.id == context.food.id)
        #expect(categories["Taxi"]?.parent?.id == categories["Travel"]?.id)
        #expect(categories["Travel"]?.parent == nil)
        #expect(book.events.count == 4)
        let travelMovements = book.events.flatMap(\.content.movements).filter { $0.accountUnit.id == unit.id }
        #expect(
            Set(travelMovements.map(\.amount)) == [
                try Money("-30", currency: unit.currency), try Money("-7", currency: unit.currency),
            ])

        let again = NativeImportEvaluation.evaluate(context.file, settings: context.settings, book: book)
        #expect(again.duplicateCount == 4)
        #expect(again.createdAccounts.isEmpty)
        #expect(!again.canCommit)
    }

    @Test("Skip leaves the rows of a planned account out and creates no account")
    func skip() throws {
        let context = try Self.context()
        var settings = context.settings
        settings.accountEdits["travel card"] = .init(name: "Travel card", type: .credit, choice: .skip)
        let preview = NativeImportEvaluation.evaluate(context.file, settings: settings, book: context.book)
        #expect(preview.skippedCount == 2)
        #expect(preview.createdAccounts.isEmpty)
        #expect(preview.createdGroups.isEmpty)
        #expect(preview.createdCategories.map(\.name) == ["Cafe"])
    }

    @Test("A planned account name equal to an open account blocks the commit")
    func nameClash() throws {
        let context = try Self.context()
        var settings = context.settings
        settings.accountEdits["travel card"] = .init(name: "source", type: .credit, choice: .create)
        let preview = NativeImportEvaluation.evaluate(context.file, settings: settings, book: context.book)
        #expect(preview.createdAccounts.first?.nameIsValid == false)
        #expect(!preview.canCommit)
        #expect(throws: DomainValidationError.self) {
            try NativeImportCommand.prepare(
                preview, file: context.file, read: context.fixture.read(context.book),
                deviceID: context.fixture.device, instant: context.fixture.instant)
        }
    }

    @Test("Rows without an Account value need a target account; excluded rows stay out")
    func target() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let file = try NativeImportFile.open(
            Data("Date,Amount\n2026-10-01,-3.00\n2026-10-02,4.005\n2026-10-03,-1\n".utf8), fileName: "a.csv")
        var settings = NativeImportSettings.suggested(for: file)
        #expect(
            NativeImportEvaluation.evaluate(file, settings: settings, book: book).rows[0].state == .failed([.account]))
        settings.target = fixture.sourceUnit.id
        settings.excluded = ["row 3"]
        let preview = NativeImportEvaluation.evaluate(file, settings: settings, book: book)
        #expect(preview.rows.map(\.state) == [.ready, .failed([.precision]), .excluded])
    }

    @Test("A group keeps the spelling of its ready row, and a category named like a new group is that group")
    func groupNames() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let text = """
            Date,Amount,Category
            2026-10-01,x,snacks:Groceries
            2026-10-02,-2,Food:Groceries
            2026-10-03,-3,food
            """
        let file = try NativeImportFile.open(Data(text.utf8), fileName: "g.csv")
        var settings = NativeImportSettings.suggested(for: file)
        settings.target = fixture.sourceUnit.id
        let preview = NativeImportEvaluation.evaluate(file, settings: settings, book: book)
        #expect(preview.createdGroups == ["Food"])
        #expect(preview.createdCategories.first { $0.name == "Groceries" }?.group == "Food")
        let command = try NativeImportCommand.prepare(
            preview, file: file, read: fixture.read(book), deviceID: fixture.device, instant: fixture.instant)
        let after = try book.applying(command, at: fixture.instant).book
        let categories = after.catalog.categories
        let food = try #require(categories.first { $0.name == "Food" })
        #expect(categories.filter { NativeImportValues.plain($0.name).lowercased() == "food" }.count == 1)
        #expect(categories.first { $0.name == "Groceries" }?.parent?.id == food.id)
        let splits = after.events.flatMap(\.content.classifications).compactMap(\.category?.id)
        #expect(splits.filter { $0 == food.id }.count == 1)
    }
}
