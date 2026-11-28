import Foundation
import Observation
import VeyrandiApplication
import VeyrandiCore

@MainActor @Observable
final class NativeBankImportSession {
    enum Step: Hashable { case file, map, review, done }

    let ledger: NativeLedgerSession
    var step = Step.file
    private(set) var file: NativeImportFile?
    private(set) var readFailure: NativeBankFileError?
    private(set) var isReading = false
    private(set) var preview: NativeImportPreview?
    private(set) var isEvaluating = false
    private(set) var submission: NativeCorrectionSubmission?
    private(set) var imported: NativeImportPreview?
    private(set) var prepareFailed = false
    var balanceDate: FinancialDate?
    private(set) var importedBalances: [NativeImportBalanceLine] = []
    private(set) var undoSubmission: NativeCorrectionSubmission?
    private(set) var undoPrepareFailed = false
    @ObservationIgnored private var importedCommand: LedgerCommand?
    @ObservationIgnored private var evaluation: Task<Void, Never>?
    @ObservationIgnored private var isCommitting = false
    @ObservationIgnored private var bytes: Data?
    var settings = NativeImportSettings() { didSet { if settings != oldValue { evaluate() } } }

    init(ledger: NativeLedgerSession) { self.ledger = ledger }

    var canClose: Bool { !isReading && submission?.canClose != false && undoSubmission?.canClose != false }

    var units: [(unit: AccountUnit, name: String)] {
        guard let book = ledger.book else { return [] }
        return book.units.compactMap { unit in
            guard unit.metadata.state.isActive,
                let account = book.accounts.first(where: { $0.id == unit.account.id && $0.metadata.state.isActive })
            else { return nil }
            return (unit, account.name)
        }
        .sorted { ($0.name, $0.unit.currency.code) < ($1.name, $1.unit.currency.code) }
    }

    func open(_ url: URL) async {
        guard !isReading else { return }
        isReading = true
        defer { isReading = false }
        readFailure = nil
        do {
            let data = try await Self.load(url)
            let opened = try await Self.read(data, name: url.lastPathComponent, encoding: nil)
            bytes = data
            file = opened
            var suggested = NativeImportSettings.suggested(
                for: opened, target: units.count == 1 ? units.first?.unit.id : nil)
            suggested.currency = units.first?.unit.currency
            settings = suggested
            evaluate()
            await settle()
            step = .map
        } catch {
            readFailure = error as? NativeBankFileError ?? .unreadable
        }
    }

    func selectEncoding(_ encoding: NativeTextEncoding) async {
        guard !isReading, submission == nil, let bytes, let current = file, encoding != current.table.encoding
        else { return }
        isReading = true
        defer { isReading = false }
        let opened: NativeImportFile
        do { opened = try await Self.read(bytes, name: current.name, encoding: encoding) } catch {
            NativeFailureLog.record("Read bank import file with encoding", error)
            return
        }
        file = opened
        var suggested = NativeImportSettings.suggested(for: opened, target: settings.target)
        suggested.currency = settings.currency
        settings = suggested
        evaluate()
    }

    func selectSheet(_ index: Int) {
        guard let file else { return }
        var suggested = NativeImportSettings.suggested(for: file, sheet: index, target: settings.target)
        suggested.currency = settings.currency
        settings = suggested
    }

    func evaluate() {
        evaluation?.cancel()
        guard let file, let book = ledger.book else {
            evaluation = nil; preview = nil; isEvaluating = false
            return
        }
        isEvaluating = true
        let settings = settings
        evaluation = Task { [weak self] in
            do {
                let result = try await Self.evaluated(file, settings: settings, book: book)
                guard let self, !Task.isCancelled else { return }
                preview = result
                isEvaluating = false
            } catch {
                guard let self, !Task.isCancelled, !(error is CancellationError) else { return }
                NativeFailureLog.record("Evaluate bank import", error)
                preview = nil
                isEvaluating = false
            }
        }
    }

    func settle() async {
        while isEvaluating, let evaluation { await evaluation.value }
    }

    func commit() async {
        guard submission == nil, !isCommitting, let file else { return }
        isCommitting = true
        defer { isCommitting = false }
        prepareFailed = false
        await settle()
        guard let read = ledger.financialRead else { return }
        let instant = Date()
        let settings = settings, shown = preview
        let current: NativeImportPreview
        do { current = try await Self.evaluated(file, settings: settings, book: read.ledger) } catch {
            if !(error is CancellationError) {
                NativeFailureLog.record("Evaluate bank import before commit", error)
                prepareFailed = true
            }
            return
        }
        guard settings == self.settings, shown == preview, submission == nil else { return }
        guard current == shown else {
            preview = current
            prepareFailed = true
            return
        }
        do {
            let command = try NativeImportCommand.prepare(
                current, file: file, read: read, deviceID: ledger.deviceID, instant: instant)
            let model = NativeCorrectionSubmission(ledger: ledger, origin: .importFile)
            importedBalances = balanceLines
            importedCommand = command
            submission = model
            guard await model.prepare(command, source: read, at: instant) else { return }
            await finish(model)
        } catch {
            prepareFailed = true
        }
    }

    func retry() async {
        guard let submission else { return }
        if !submission.isRetained, await !submission.retryRetention() { return }
        await finish(submission)
    }

    @discardableResult
    func reviewAgain() async -> Bool {
        if let submission {
            guard await submission.reviewAgain() else {
                if submission.saved { imported = preview; step = .done }
                return false
            }
        }
        submission = nil
        prepareFailed = false
        evaluate()
        return true
    }

    var balanceLines: [NativeImportBalanceLine] {
        guard let preview, let book = ledger.book, let balanceDate else { return [] }
        return preview.balanceLines(book: book, asOf: balanceDate)
    }

    var undone: Bool { undoSubmission?.saved == true }

    func undo() async {
        guard undoSubmission == nil, submission?.saved == true, let importedCommand,
            let read = ledger.financialRead
        else { return }
        undoPrepareFailed = false
        let instant = Date()
        do {
            let command = try NativeImportCommand.undo(
                importedCommand, book: read.ledger, deviceID: ledger.deviceID, operationID: UUID(), at: instant)
            let model = NativeCorrectionSubmission(ledger: ledger, origin: .importFile)
            undoSubmission = model
            guard await model.prepare(command, source: read, at: instant) else { return }
            await model.submit(at: Date())
            if model.saved { evaluate() }
        } catch {
            undoPrepareFailed = true
        }
    }

    func retryUndo() async {
        guard let undoSubmission else { return }
        if !undoSubmission.isRetained, await !undoSubmission.retryRetention() { return }
        await undoSubmission.submit(at: Date())
        if undoSubmission.saved { evaluate() }
    }

    private func finish(_ model: NativeCorrectionSubmission) async {
        await model.submit(at: Date())
        if model.saved {
            imported = preview
            step = .done
        }
    }
}

extension NativeBankImportSession {
    @concurrent
    private static func load(_ url: URL) async throws -> Data {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        guard size <= NativeBankFileReader.maximumBytes else { throw NativeBankFileError.unreadable }
        let data = try Data(contentsOf: url)
        try Task.checkCancellation()
        return data
    }

    @concurrent
    private static func read(
        _ data: Data, name: String, encoding: NativeTextEncoding?
    ) async throws -> NativeImportFile {
        try NativeImportFile.open(data, fileName: name, encoding: encoding)
    }

    @concurrent
    private static func evaluated(
        _ file: NativeImportFile, settings: NativeImportSettings, book: LedgerBook
    ) async throws -> NativeImportPreview {
        try NativeImportEvaluation.evaluate(file, settings: settings, book: book) { try Task.checkCancellation() }
    }
}
