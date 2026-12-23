import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@Suite("Native bank import repeating payments")
struct NativeImportRepeatTests {
    private struct Context {
        let fixture: NativeEntryFixture
        var book: LedgerBook
        let file: NativeImportFile
        var settings: NativeImportSettings

        var preview: NativeImportPreview { NativeImportEvaluation.evaluate(file, settings: settings, book: book) }

        mutating func commit() throws -> LedgerCommand {
            let command = try NativeImportCommand.prepare(
                preview, file: file, read: fixture.read(book), deviceID: fixture.device, instant: fixture.instant,
                timeZone: .gmt)
            book = try book.applying(command, at: fixture.instant).book
            return command
        }

        mutating func undo(_ command: LedgerCommand) throws {
            let instant = fixture.instant.addingTimeInterval(60)
            let undo = try NativeImportCommand.undo(
                command, book: book, deviceID: fixture.device, operationID: UUID(), at: instant)
            book = try book.applying(undo, at: instant).book
        }

        func plan(_ name: String) throws -> RepeatingPaymentPlan {
            try #require(book.planning.repeatingPayments.first { $0.rule.name == name })
        }
    }

    private func context(_ body: String) throws -> Context {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let file = try NativeImportFile.open(Data(body.utf8), fileName: "Bank.csv")
        var settings = NativeImportSettings.suggested(for: file)
        settings.target = fixture.sourceUnit.id
        return .init(fixture: fixture, book: book, file: file, settings: settings)
    }

    private let rows = """
        Date,Amount,Payee,Repeat
        2026-09-01,-800,Landlord,monthly
        2026-09-02,-5,Cafe,sometimes
        2026-09-03,-9,Gym,Ежемесячно
        2026-09-04,-3,Kiosk,
        2026-09-05,1200,Employer,monthly

        """

    @Test("A Repeat column is found by its header and is not an import field")
    func repeatColumn() throws {
        let context = try context(rows)
        #expect(context.settings.columns[.repeat] == "Repeat")
        #expect(NativeImportTarget.repeat.field == nil)
    }

    @Test("A known repeat word of an expense or an income becomes a proposal that is off by default")
    func proposals() throws {
        let preview = try context(rows).preview
        #expect(preview.repeats.map(\.row) == ["row 1", "row 3", "row 5"])
        #expect(preview.repeats.map(\.cadence) == [.monthly, .monthly, .monthly])
        #expect(preview.repeats.map(\.name) == ["Landlord", "Gym", "Employer"])
        #expect(preview.repeats.allSatisfy { !$0.isOn })
        #expect(preview.createdRepeats.isEmpty)
    }

    @Test("An unknown repeat word marks the row, which still imports as a record")
    func unknownWord() throws {
        let preview = try context(rows).preview
        let flagged = preview.rows.filter(\.repeatNotRecognized).map(\.id)
        #expect(flagged == ["row 2"])
        #expect(preview.readyRows.count == 5)
    }

    @Test(
        "Each repeat word reads as its cadence",
        arguments: [
            ("daily", NativeImportRepeat.daily), ("Every day", .daily), ("weekly", .weekly), ("еженедельно", .weekly),
            ("monthly", .monthly), ("каждый месяц", .monthly), ("quarterly", .quarterly), ("ежеквартально", .quarterly),
            ("yearly", .yearly), ("annual", .yearly), ("Annually", .yearly), ("ежегодно", .yearly),
        ])
    func words(_ word: String, _ cadence: NativeImportRepeat) {
        #expect(NativeImportRepeat(word: word) == cadence)
    }

    @Test("A ticked proposal of a ready row is created; an excluded row drops it")
    func ticked() throws {
        var context = try context(rows)
        context.settings.repeating = ["row 1", "row 3"]
        #expect(context.preview.createdRepeats.map(\.row) == ["row 1", "row 3"])
        context.settings.excluded = ["row 3"]
        #expect(context.preview.createdRepeats.map(\.row) == ["row 1"])
    }

    @Test("Each ticked proposal is a repeating payment that starts after its row and on or after today")
    func createdPlans() throws {
        var context = try context(
            """
            Date,Amount,Payee,Repeat,Account,Currency
            2026-09-01,-800,Landlord,monthly,,
            2026-09-24,-9,Gym,weekly,,
            2026-09-10,-2,Bus,daily,,
            2026-08-31,-40,Water,quarterly,,
            2026-01-15,-120,Insurance,annual,,
            2026-09-24,-3,Coffee,daily,,
            2026-09-20,-15,Cloud,monthly,Travel card,EUR
            2026-09-21,-4,Paper,monthly,,

            """)
        context.settings.repeating = Set((1...7).map { "row \($0)" })
        let command = try context.commit()
        let starts: [(String, String, RecurrenceSchedule)] = [
            ("Landlord", "2026-10-01", .monthly(every: 1, day: 1)),
            ("Gym", "2026-10-01", .weekly(every: 1, weekdays: [4])),
            ("Bus", "2026-09-24", .daily(every: 1)),
            ("Water", "2026-11-30", .monthly(every: 3, day: 31)),
            ("Insurance", "2027-01-15", .yearly(every: 1, month: 1, day: 15)),
            ("Coffee", "2026-09-25", .daily(every: 1)),
            ("Cloud", "2026-10-20", .monthly(every: 1, day: 20)),
        ]
        for (name, start, schedule) in starts {
            let terms = try #require(try context.plan(name).currentTerms)
            let day = terms.recurrence.terms.effective.start
            #expect(String(format: "%04d-%02d-%02d", day.year, day.month, day.day) == start, "\(name)")
            #expect(terms.recurrence.terms.settings.schedule == schedule, "\(name)")
        }
        #expect(context.book.planning.repeatingPayments.count == 7)
        let landlord = try #require(try context.plan("Landlord").currentTerms)
        #expect(landlord.amount == (try Money("800", currency: .eur)))
        #expect(landlord.account.id == context.fixture.sourceUnit.id)
        let card = try #require(context.book.accounts.first { $0.name == "Travel card" })
        let cloud = try #require(try context.plan("Cloud").currentTerms)
        #expect(context.book.units.first { $0.id == cloud.account.id }?.account.id == card.id)
        let kinds = command.operations.map { operation -> String in
            if case .event = operation { "event" } else if case .repeatingPayment = operation { "plan" } else { "" }
        }
        #expect(kinds.filter { $0 == "event" }.count == 8)
        #expect(kinds.filter { $0 == "plan" }.count == 7)
        let rules = try NativeOccurrenceAgenda.rules(in: context.book, asOf: context.fixture.day)
        #expect(Set(rules.map(\.name)).count == 7)
    }

    @Test("A ticked income row becomes a repeating income with a positive amount")
    func createdIncome() throws {
        var context = try context(rows)
        context.settings.repeating = ["row 1", "row 5"]
        _ = try context.commit()
        #expect(try context.plan("Landlord").payment.direction == .payable)
        let salary = try context.plan("Employer")
        #expect(salary.payment.direction == .receivable)
        #expect(salary.currentTerms?.amount == (try Money("1200", currency: .eur)))
    }

    @Test("A commit without ticks creates no repeating payment")
    func noTicks() throws {
        var context = try context(rows)
        _ = try context.commit()
        #expect(context.book.planning.repeatingPayments.isEmpty)
    }

    @Test("Undo import removes the payments of the import; a payment with a record stays")
    func undo() throws {
        var context = try context(rows)
        context.settings.repeating = ["row 1", "row 3"]
        let command = try context.commit()
        let window = try FinancialDateRange(
            start: context.fixture.day, end: context.fixture.day.adding(days: 40))
        let rent = try #require(
            try NativeOccurrenceAgenda.occurrences(in: context.book, window: window, asOf: context.fixture.day)
                .first { $0.name == "Landlord" })
        let stamp = NativeOccurrenceStamp(
            operationID: UUID(), deviceID: context.fixture.device, instant: context.fixture.instant)
        let paid = try NativeOccurrenceCommands.record(
            rent, amount: rent.amount, on: context.fixture.day, read: context.fixture.read(context.book),
            stamp: stamp)
        context.book = try context.book.applying(paid.command, at: context.fixture.instant).book
        try context.undo(command)
        let rules = try NativeOccurrenceAgenda.rules(in: context.book, asOf: context.fixture.day)
        #expect(rules.map(\.name) == ["Landlord"])
        #expect(try context.plan("Gym").payment.metadata.state == .archived)
    }
}

@Test("Italian headers and repeat words are found")
func italianImportWords() throws {
    let text = "Data,Importo,Beneficiario,Frequenza\n2026-09-01,-800,Proprietario,Ogni mese\n"
    let file = try NativeImportFile.open(Data(text.utf8), fileName: "Banca.csv")
    let columns = NativeImportSettings.suggested(for: file).columns
    #expect(columns[.date] == "Data")
    #expect(columns[.amount] == "Importo")
    #expect(columns[.payee] == "Beneficiario")
    #expect(columns[.repeat] == "Frequenza")
}
