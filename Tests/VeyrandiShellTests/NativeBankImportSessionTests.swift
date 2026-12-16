import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiPresentation

private actor SwitchableReviewStore: NativeLedgerCommandReviewStore {
    let base: NativeTestReviewStore
    private var fails = false
    init(base: NativeTestReviewStore) { self.base = base }
    func failRetention(_ value: Bool) { fails = value }
    func read(spaceID: SpaceID) async throws -> [NativeReviewedLedgerCommand] {
        try await base.read(spaceID: spaceID)
    }
    func lookup(operationID: UUID, spaceID: SpaceID) async throws -> NativeReviewedLedgerCommand? {
        try await base.lookup(operationID: operationID, spaceID: spaceID)
    }
    func retain(_ review: NativeReviewedLedgerCommand) async throws {
        if fails { throw DomainValidationError.invalidState("injected retention failure") }
        try await base.retain(review)
    }
    func acknowledge(_ review: NativeReviewedLedgerCommand, accepted: FinancialEngineRead) async throws {
        try await base.acknowledge(review, accepted: accepted)
    }
}

private let sampleStatement = "Date,Amount,Payee\n2026-10-01,-12.50,Bakery\n2026-10-02,300,Employer\n"

@MainActor
@Suite("Native bank import session")
struct NativeBankImportSessionTests {
    private struct Harness {
        let ledger: NativeLedgerSession
        let repository: EntryTestRepository
        let reviews: SwitchableReviewStore
        let units: [String: EntityID<AccountUnit>]
        let folder: URL

        func file(_ text: String = sampleStatement, named name: String = "Bank.csv") throws -> URL {
            let url = folder.appending(path: name)
            try Data(text.utf8).write(to: url)
            return url
        }

        func amounts(in name: String) async throws -> Set<Money> {
            let unit = try #require(units[name])
            let book = await repository.book
            return Set(book.events.flatMap(\.content.movements).filter { $0.accountUnit.id == unit }.map(\.amount))
        }
    }

    private func harness(
        _ accounts: [(String, String)] = [("Everyday", "EUR")], load: Bool = true, defaultAccount: String? = nil
    ) async throws -> Harness {
        let space = SpaceID(), instant = Date(timeIntervalSince1970: 1_790_208_000)
        let day = try FinancialDate(year: 2026, month: 9, day: 24)
        var book = try LedgerBook(spaceID: space)
        var units: [String: EntityID<AccountUnit>] = [:]
        for (name, code) in accounts {
            let setup = NativeAccountSetup()
            let command = try setup.command(
                .init(name: name, type: .bank, opening: Money("100", currency: Currency(code: code)), date: day),
                spaceID: space, deviceID: UUID(), instant: instant)
            book = try book.applying(command, at: instant).book
            units[name] = setup.unitID
        }
        let repository = try EntryTestRepository(book)
        let base = NativeTestReviewStore()
        let reviews = SwitchableReviewStore(base: base)
        let ledger = NativeLedgerSession(
            repository: repository, draftStore: EntryTestDraftStore(),
            entryDefaultsStore: EntryTestDefaultsStore(
                try .init(
                    defaultUnits: defaultAccount.flatMap { units[$0] }.map { [.init(spaceID: space, id: $0)] } ?? [])),
            reviewStore: reviews, planningDraftStore: EntryReadonlyPlanningStore(),
            executor: NativeTestReviewedExecutor(repository: repository, reviews: base),
            spaceID: space, deviceID: UUID(), now: Date.init)
        if load { await ledger.load() }
        let folder = FileManager.default.temporaryDirectory.appending(path: "veyrandi-import-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return .init(ledger: ledger, repository: repository, reviews: reviews, units: units, folder: folder)
    }

    @Test func openedFileProposesTheOnlyAccountAndItsCurrency() async throws {
        let harness = try await harness()
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        let session = NativeBankImportSession(ledger: harness.ledger, files: NativeSelectedFiles())
        await session.open(try harness.file())
        #expect(session.step == .map)
        #expect(session.readFailure == nil)
        #expect(!session.isReading)
        #expect(session.file?.name == "Bank.csv")
        #expect(session.settings.columns == [.date: "Date", .amount: "Amount", .payee: "Payee"])
        #expect(session.settings.target == harness.units["Everyday"])
        #expect(session.settings.currency == .eur)
        #expect(session.preview?.readyRows.map(\.id) == ["row 1", "row 2"])
        session.setIncluded("row 1", included: false)
        #expect(!session.includes("row 1"))
        #expect(session.isEvaluating, "The rows are evaluated off the main actor")
        await session.settle()
        #expect(!session.isEvaluating)
        #expect(session.preview?.rows.map(\.state) == [.excluded, .ready])
        #expect(session.canClose)
    }

    @Test func movingAColumnReleasesTheOldTargetAndRestoresTheReviewedRows() async throws {
        let harness = try await harness()
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        let session = NativeBankImportSession(ledger: harness.ledger, files: NativeSelectedFiles())
        await session.open(try harness.file())
        session.selectColumn("Amount", for: .payee)
        #expect(session.column(for: .amount) == nil)
        #expect(session.column(for: .payee) == "Amount")
        session.selectColumn(nil, for: .payee)
        #expect(session.column(for: .payee) == nil)
        session.selectColumn("Amount", for: .amount)
        session.selectColumn("Payee", for: .payee)
        session.setIncluded("row 1", included: false)
        session.setIncluded("row 1", included: true)
        await session.settle()
        #expect(session.includes("row 1"))
        #expect(session.preview?.readyRows.map(\.id) == ["row 1", "row 2"])
    }

    @Test func severalAccountsAreSortedByNameAndLeaveTheTargetOpen() async throws {
        let harness = try await harness([("Travel", "GEL"), ("Everyday", "EUR")])
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        let session = NativeBankImportSession(ledger: harness.ledger, files: NativeSelectedFiles())
        #expect(session.units.map(\.name) == ["Everyday", "Travel"])
        #expect(session.units.map(\.unit.currency.code) == ["EUR", "GEL"])
        await session.open(try harness.file())
        #expect(session.settings.target == nil)
        #expect(session.settings.currency == .eur, "The first account in name order gives the currency")
        #expect(session.preview?.rows.map(\.state) == [.failed([.account]), .failed([.account])])
    }

    @Test(arguments: ["-12.00,EUR", "25.00,EUR", "2100.00,EUR"])
    func oneAccountChoiceMakesEachRowReady(last: String) async throws {
        let harness = try await harness([("Travel", "EUR"), ("Everyday", "EUR")])
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        let session = NativeBankImportSession(ledger: harness.ledger, files: NativeSelectedFiles())
        let rows = "2026-10-01,Coffee,-4.50,EUR\n2026-10-02,Lunch,-9.00,EUR\n2026-10-03,Other,"
        await session.open(try harness.file("Date,Description,Amount,Currency\n" + rows + last + "\n"))
        #expect(session.needsAccount)
        session.settings.target = harness.units["Everyday"]
        await session.settle()
        #expect(!session.needsAccount)
        #expect(session.preview?.readyRows.count == 3)
    }

    @Test func theDefaultAccountAnswersTheAccountQuestion() async throws {
        let harness = try await harness([("Travel", "EUR"), ("Everyday", "EUR")], defaultAccount: "Travel")
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        let session = NativeBankImportSession(ledger: harness.ledger, files: NativeSelectedFiles())
        await session.open(try harness.file())
        #expect(session.settings.target == harness.units["Travel"])
        #expect(!session.needsAccount)
    }

    @Test func unloadedLedgerOffersNoAccountsAndNoPreview() async throws {
        let harness = try await harness(load: false)
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        let session = NativeBankImportSession(ledger: harness.ledger, files: NativeSelectedFiles())
        #expect(session.units.isEmpty)
        await session.open(try harness.file())
        #expect(session.file != nil)
        #expect(session.preview == nil)
        #expect(session.settings.target == nil)
        await session.commit()
        #expect(session.submission == nil)
        #expect(await harness.repository.commands.isEmpty)
    }

    @Test func unreadableFilesKeepTheFileStepWithTheirReason() async throws {
        let harness = try await harness()
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        let session = NativeBankImportSession(ledger: harness.ledger, files: NativeSelectedFiles())
        await session.open(try harness.file("x", named: "notes.pdf"))
        #expect(session.readFailure == .unsupportedFormat)
        await session.open(harness.folder.appending(path: "missing.csv"))
        #expect(session.readFailure == .unreadable)
        let folder = harness.folder.appending(path: "Statements.csv")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        await session.open(folder)
        #expect(session.readFailure == .unreadable)
        let large = try harness.file("", named: "large.csv")
        let handle = try FileHandle(forWritingTo: large)
        try handle.truncate(atOffset: UInt64(NativeBankFileReader.maximumBytes + 1))
        try handle.close()
        await session.open(large)
        #expect(session.readFailure == .unreadable)
        #expect(session.step == .file)
        #expect(session.file == nil)
        #expect(session.preview == nil)
        await session.open(try harness.file())
        #expect(session.readFailure == nil, "A readable file clears the earlier reason")
        #expect(session.step == .map)
    }

    @Test func choosingASheetSuggestsTheMapAgainAndKeepsTheAccountChoices() async throws {
        let harness = try await harness()
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        let session = NativeBankImportSession(ledger: harness.ledger, files: NativeSelectedFiles())
        session.selectSheet(1)
        #expect(session.settings == NativeImportSettings(), "Without a file there is no sheet to choose")
        await session.open(try harness.file())
        let gel = try Currency(code: "GEL")
        session.settings.columns = [:]
        session.settings.excluded = ["row 2"]
        session.settings.currency = gel
        await session.settle()
        #expect(session.preview?.readyRows.isEmpty == true)
        session.selectSheet(3)
        await session.settle()
        #expect(session.settings.sheet == 0)
        #expect(session.settings.columns == [.date: "Date", .amount: "Amount", .payee: "Payee"])
        #expect(session.settings.excluded.isEmpty)
        #expect(session.settings.target == harness.units["Everyday"])
        #expect(session.settings.currency == gel)
        #expect(session.preview?.readyRows.count == 2)
    }

    @Test func aNewerMapChoiceReplacesTheEvaluationOfTheOlderOne() async throws {
        let harness = try await harness()
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        let rows = (1...4_000).map { "2026-10-01,-\($0),Shop \($0)" }.joined(separator: "\n")
        let session = NativeBankImportSession(ledger: harness.ledger, files: NativeSelectedFiles())
        await session.open(try harness.file("Date,Amount,Payee\n" + rows + "\n"))
        #expect(session.preview?.readyRows.count == 4_000)
        session.settings.excluded = ["row 1"]
        session.settings.excluded = ["row 1", "row 2"]
        session.settings.excluded = ["row 3"]
        await session.settle()
        let file = try #require(session.file), book = try #require(harness.ledger.book)
        #expect(session.preview == NativeImportEvaluation.evaluate(file, settings: session.settings, book: book))
        #expect(session.preview?.readyRows.count == 3_999)
    }

    @Test func commitWaitsForTheRowsOfTheLatestMapChoice() async throws {
        let harness = try await harness()
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        let session = NativeBankImportSession(ledger: harness.ledger, files: NativeSelectedFiles())
        await session.open(try harness.file())
        session.settings.excluded = ["row 2"]
        await session.commit()
        #expect(session.step == .done)
        #expect(session.imported?.readyRows.map(\.id) == ["row 1"])
        #expect(try await harness.amounts(in: "Everyday") == [try Money("-12.50", currency: .eur)])
    }

    @Test func anotherCharacterSetReadsTheSameBytesAgain() async throws {
        let harness = try await harness()
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        let url = harness.folder.appending(path: "Legacy.csv")
        let text = "Date,Amount,Payee\n2026-10-01,-12.50,Müller Café\n"
        try #require(text.data(using: .windowsCP1252)).write(to: url)
        let session = NativeBankImportSession(ledger: harness.ledger, files: NativeSelectedFiles())
        await session.open(url)
        #expect(session.file?.encodings.prefix(2) == [.windows1252, .windows1250])
        #expect(session.file?.encodings.contains(.windows1251) == true)
        #expect(session.settings.encoding == .windows1252)
        #expect(session.preview?.rows.first?.note == "Müller Café")
        await session.selectEncoding(.windows1251)
        await session.settle()
        #expect(session.settings.encoding == .windows1251)
        #expect(session.settings.target == harness.units["Everyday"])
        #expect(session.preview?.rows.first?.note == "Mьller Cafй")
        #expect(session.preview?.readyRows.map(\.id) == ["row 1"], "The row identity does not depend on the letters")
        await session.selectEncoding(.utf8)
        #expect(session.settings.encoding == .windows1251, "Bytes that are not UTF-8 keep the earlier choice")
    }

    @Test func commitWritesTheReviewedRowsOnce() async throws {
        let harness = try await harness()
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        let session = NativeBankImportSession(ledger: harness.ledger, files: NativeSelectedFiles())
        await session.commit()
        await session.retry()
        #expect(session.submission == nil, "Nothing commits before a file is open")
        await session.open(try harness.file())
        let reviewed = session.preview
        await session.commit()
        #expect(session.step == .done)
        #expect(session.imported == reviewed)
        #expect(session.submission?.saved == true)
        #expect(!session.prepareFailed)
        #expect(harness.ledger.lastChange == .importFile)
        let expected: Set<Money> = [try Money("-12.50", currency: .eur), try Money("300", currency: .eur)]
        #expect(try await harness.amounts(in: "Everyday") == expected)
        await session.commit()
        #expect(await harness.repository.commands.count == 1, "A second commit of the same session writes nothing")
    }

    @Test func undoMovesTheImportToTrashOnceAndCanBeRetried() async throws {
        let harness = try await harness()
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        let session = NativeBankImportSession(ledger: harness.ledger, files: NativeSelectedFiles())
        await session.undo()
        #expect(!session.undone, "Nothing to undo before an import")
        await session.open(try harness.file())
        await session.commit()
        #expect(session.step == .done)

        await harness.reviews.failRetention(true)
        await session.undo()
        #expect(!session.undone)
        #expect(session.undoSubmission?.failure != nil)
        let intact = await harness.repository.book.events.allSatisfy { $0.metadata.state.hasFinancialEffect }
        #expect(intact)

        await harness.reviews.failRetention(false)
        await session.retryUndo()
        #expect(session.undone)
        let removed = await harness.repository.book.events.allSatisfy { !$0.metadata.state.hasFinancialEffect }
        #expect(removed)
        #expect(await harness.repository.book.trash.count == 1)
        let commands = await harness.repository.commands.count
        await session.undo()
        #expect(await harness.repository.commands.count == commands, "A second undo writes nothing")
    }

    @Test func undoSavesAtOnceAndReportsAnImportThatIsAlreadyGone() async throws {
        let harness = try await harness()
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        let session = NativeBankImportSession(ledger: harness.ledger, files: NativeSelectedFiles())
        await session.open(try harness.file())
        await session.commit()
        await session.undo()
        #expect(session.undone)
        #expect(!session.undoPrepareFailed)
        session.undoSubmission = nil
        await session.undo()
        #expect(session.undoPrepareFailed)
        #expect(session.undoSubmission == nil)
    }

    @Test func theResultKeepsTheBalanceLinesOfTheReview() async throws {
        let harness = try await harness()
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        let session = NativeBankImportSession(ledger: harness.ledger, files: NativeSelectedFiles())
        session.balanceDate = try FinancialDate(year: 2026, month: 10, day: 31)
        await session.open(try harness.file())
        let line = try #require(session.balanceLines.first)
        #expect(line.before == (try Money("100", currency: .eur)))
        #expect(line.after == (try Money("387.50", currency: .eur)))
        await session.commit()
        #expect(session.importedBalances.map(\.after) == [line.after])
        #expect(session.importedBalances.map(\.before) == [line.before])
    }

    @Test func changedBookShowsTheNewRowsInsteadOfCommitting() async throws {
        let harness = try await harness()
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        let url = try harness.file()
        let first = NativeBankImportSession(ledger: harness.ledger, files: NativeSelectedFiles())
        let second = NativeBankImportSession(ledger: harness.ledger, files: NativeSelectedFiles())
        await first.open(url)
        await second.open(url)
        await second.commit()
        #expect(second.step == .done)
        await first.commit()
        #expect(first.prepareFailed)
        #expect(first.submission == nil)
        #expect(first.step == .map)
        #expect(first.preview?.duplicateCount == 2, "The review shows the rows as already imported")
        #expect(await harness.repository.commands.count == 1)
    }

    @Test func selectionWithoutReadyRowsFailsToPrepareUntilTheMapChanges() async throws {
        let harness = try await harness([("Travel", "GEL"), ("Everyday", "EUR")])
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        let session = NativeBankImportSession(ledger: harness.ledger, files: NativeSelectedFiles())
        await session.open(try harness.file())
        await session.commit()
        #expect(session.prepareFailed)
        #expect(session.submission == nil)
        #expect(await session.reviewAgain())
        #expect(!session.prepareFailed)
        session.settings.target = harness.units["Everyday"]
        await session.commit()
        #expect(session.step == .done)
        #expect(try await harness.amounts(in: "Everyday").count == 2)
        #expect(try await harness.amounts(in: "Travel").isEmpty)
    }

    @Test func failedRetentionWaitsForRetryAndThenCommits() async throws {
        let harness = try await harness()
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        let session = NativeBankImportSession(ledger: harness.ledger, files: NativeSelectedFiles())
        await session.open(try harness.file())
        await harness.reviews.failRetention(true)
        await session.commit()
        #expect(session.step == .map)
        #expect(session.submission?.isRetained == false)
        #expect(session.submission?.failure == .save)
        #expect(session.canClose)
        await session.retry()
        #expect(session.step == .map, "Retention still fails")
        await harness.reviews.failRetention(false)
        await session.retry()
        #expect(session.step == .done)
        #expect(try await harness.amounts(in: "Everyday").count == 2)
    }

    @Test func failedSaveKeepsTheReviewForRetryOrForAnotherMap() async throws {
        let harness = try await harness()
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        let session = NativeBankImportSession(ledger: harness.ledger, files: NativeSelectedFiles())
        await session.open(try harness.file())
        await harness.repository.rejectOriginalSave(true)
        await session.commit()
        #expect(session.step == .map)
        #expect(session.submission?.isRetained == true)
        #expect(session.submission?.failure == .save)
        #expect(await session.reviewAgain())
        #expect(session.submission == nil)
        #expect(harness.ledger.pendingReviews.isEmpty)
        session.settings.excluded = ["row 2"]
        await session.commit()
        #expect(session.submission?.isRetained == true)
        await harness.repository.rejectOriginalSave(false)
        await session.retry()
        #expect(session.step == .done)
        #expect(try await harness.amounts(in: "Everyday") == [try Money("-12.50", currency: .eur)])
    }

    @Test func unknownOutcomeBlocksClosingUntilTheSavedReviewIsFound() async throws {
        let harness = try await harness()
        defer { try? FileManager.default.removeItem(at: harness.folder) }
        let session = NativeBankImportSession(ledger: harness.ledger, files: NativeSelectedFiles())
        await session.open(try harness.file())
        let reviewed = session.preview
        await harness.repository.setFailures(acknowledgement: true, read: true)
        await session.commit()
        #expect(session.submission?.failure == .unknownOutcome)
        #expect(!session.canClose)
        #expect(session.step == .map)
        await harness.repository.setFailures(acknowledgement: false, read: false)
        #expect(await session.reviewAgain() == false, "A saved review cannot go back to the map")
        #expect(session.step == .done)
        #expect(session.imported == reviewed)
        #expect(session.canClose)
        #expect(try await harness.amounts(in: "Everyday").count == 2)
    }
}
