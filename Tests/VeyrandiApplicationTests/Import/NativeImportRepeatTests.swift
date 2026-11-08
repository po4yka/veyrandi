import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// The Repeat column of a bank file: proposals in the review, plans in the import command, and Undo import.
@Suite("Native bank import repeating payments")
struct NativeImportRepeatTests {
    private struct Context {
        let fixture: NativeEntryFixture
        var book: LedgerBook
        let file: NativeImportFile
        var settings: NativeImportSettings

        var preview: NativeImportPreview { NativeImportEvaluation.evaluate(file, settings: settings, book: book) }
    }

    /// The fixture day, 24 Sep 2026, is the import day.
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

    @Test("A known repeat word of an expense becomes a proposal that is off by default")
    func proposals() throws {
        let preview = try context(rows).preview
        #expect(preview.repeats.map(\.row) == ["row 1", "row 3"])
        #expect(preview.repeats.map(\.cadence) == [.monthly, .monthly])
        #expect(preview.repeats.map(\.name) == ["Landlord", "Gym"])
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

    @Test("Each repeat word reads as its cadence", arguments: [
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
}
