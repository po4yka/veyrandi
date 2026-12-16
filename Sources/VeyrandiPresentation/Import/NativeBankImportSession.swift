public import Foundation
public import Observation
public import VeyrandiApplication
public import VeyrandiCore

@MainActor @Observable
public final class NativeBankImportSession {
    public enum Step: Hashable { case file, map, review, done }

    public let ledger: NativeLedgerSession
    public private(set) var step = Step.file
    public private(set) var file: NativeImportFile?
    public private(set) var readFailure: NativeBankFileError?
    public private(set) var isReading = false
    public private(set) var preview: NativeImportPreview?
    public private(set) var isEvaluating = false
    public private(set) var submission: NativeCorrectionSubmission?
    public private(set) var imported: NativeImportPreview?
    public private(set) var prepareFailed = false
    public var balanceDate: FinancialDate?
    public private(set) var importedBalances: [NativeImportBalanceLine] = []
    public var undoSubmission: NativeCorrectionSubmission?
    public var undoPrepareFailed = false
    @ObservationIgnored package var importedCommand: LedgerCommand?
    @ObservationIgnored private var evaluation: Task<Void, Never>?
    @ObservationIgnored private var isCommitting = false
    @ObservationIgnored private var bytes: Data?
    public var settings = NativeImportSettings() { didSet { if settings != oldValue { evaluate() } } }

    private let files: any NativeSelectedFileReading

    public init(ledger: NativeLedgerSession, files: any NativeSelectedFileReading) {
        self.ledger = ledger
        self.files = files
    }

    public var canClose: Bool { !isReading && submission?.canClose != false && undoSubmission?.canClose != false }

    public var units: [(unit: AccountUnit, name: String)] {
        guard let book = ledger.book else { return [] }
        return book.units.compactMap { unit in
            guard unit.metadata.state.isActive,
                let account = book.accounts.first(where: { $0.id == unit.account.id && $0.metadata.state.isActive })
            else { return nil }
            return (unit, account.name)
        }
        .sorted { ($0.name, $0.unit.currency.code) < ($1.name, $1.unit.currency.code) }
    }

    public func open(_ url: URL) async {
        guard !isReading else { return }
        isReading = true
        defer { isReading = false }
        readFailure = nil
        do {
            let data = try await files.read(url, maximumBytes: NativeBankFileReader.maximumBytes)
            let opened = try await Self.read(data, name: url.lastPathComponent, encoding: nil)
            let target = await defaultTarget()
            bytes = data
            file = opened
            var suggested = NativeImportSettings.suggested(for: opened, target: target)
            suggested.currency = units.first?.unit.currency
            settings = suggested
            evaluate()
            await settle()
            step = .map
        } catch {
            readFailure = error as? NativeBankFileError ?? .unreadable
        }
    }

    public var needsAccount: Bool {
        settings.target == nil
            && preview?.rows.contains {
                if case .failed(let issues) = $0.state { issues.contains(.account) } else { false }
            } == true
    }

    private func defaultTarget() async -> EntityID<AccountUnit>? {
        if units.count == 1 { return units.first?.unit.id }
        do {
            guard let book = ledger.book,
                case .available(let unit) = try await ledger.entryDefaults().selection(in: book)
            else { return nil }
            return unit.id
        } catch {
            return nil
        }
    }

    public func selectEncoding(_ encoding: NativeTextEncoding) async {
        guard !isReading, submission == nil, let bytes, let current = file, encoding != current.table.encoding
        else { return }
        isReading = true
        defer { isReading = false }
        let opened: NativeImportFile
        do {
            opened = try await Self.read(bytes, name: current.name, encoding: encoding)
        } catch {
            return
        }
        file = opened
        var suggested = NativeImportSettings.suggested(for: opened, target: settings.target)
        suggested.currency = settings.currency
        settings = suggested
        evaluate()
    }

    public func selectSheet(_ index: Int) {
        guard let file else { return }
        var suggested = NativeImportSettings.suggested(for: file, sheet: index, target: settings.target)
        suggested.currency = settings.currency
        settings = suggested
    }

    public func evaluate() {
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
                guard let self, !Task.isCancelled else { return }
                preview = nil
                isEvaluating = false
            }
        }
    }

    public func settle() async {
        while isEvaluating, let evaluation { await evaluation.value }
    }

    public func commit() async {
        guard submission == nil, !isCommitting, let file else { return }
        isCommitting = true
        defer { isCommitting = false }
        prepareFailed = false
        await settle()
        guard let read = ledger.financialRead else { return }
        let instant = ledger.instant(nil)
        let settings = settings, shown = preview
        let current: NativeImportPreview
        do {
            current = try await Self.evaluated(file, settings: settings, book: read.ledger)
        } catch {
            prepareFailed = true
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

    public func retry() async {
        guard let submission else { return }
        if !submission.isRetained, await !submission.retryRetention() { return }
        await finish(submission)
    }

    @discardableResult
    public func reviewAgain() async -> Bool {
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

    public func showReview() { step = .review }

    public func backToMap() async { if await reviewAgain() { step = .map } }

    public var balanceLines: [NativeImportBalanceLine] {
        guard let preview, let book = ledger.book, let balanceDate else { return [] }
        return preview.balanceLines(book: book, asOf: balanceDate)
    }

    private func finish(_ model: NativeCorrectionSubmission) async {
        await model.submit(at: ledger.instant(nil))
        if model.saved {
            imported = preview
            step = .done
        }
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

extension NativeBankImportSession {
    package func repeats(_ row: String) -> Bool { settings.repeating.contains(row) }

    package func setRepeating(_ row: String, enabled: Bool) {
        if enabled { settings.repeating.insert(row) } else { settings.repeating.remove(row) }
    }

    public func includes(_ row: String) -> Bool { !settings.excluded.contains(row) }

    public func setIncluded(_ row: String, included: Bool) {
        if included { settings.excluded.remove(row) } else { settings.excluded.insert(row) }
    }

    package func keepDuplicate(_ row: String) { settings.keptDuplicates.insert(row) }

    package func accountEdit(for plan: NativeImportAccountPlan) -> NativeImportAccountEdit {
        settings.accountEdits[plan.key] ?? .init(name: plan.name, type: plan.type, choice: plan.choice)
    }

    package func editAccount(_ plan: NativeImportAccountPlan, change: (inout NativeImportAccountEdit) -> Void) {
        var edit = accountEdit(for: plan)
        change(&edit)
        settings.accountEdits[plan.key] = edit
    }

    package func accountUnit(for group: String) -> EntityID<AccountUnit>? { settings.ambiguousAccounts[group] }

    package func selectAccountUnit(_ unit: EntityID<AccountUnit>?, for group: String) {
        settings.ambiguousAccounts[group] = unit
    }

    public func column(for target: NativeImportTarget) -> String? { settings.columns[target] }

    public func selectColumn(_ header: String?, for target: NativeImportTarget) {
        var columns = settings.columns
        for (other, value) in columns where value == header && other != target { columns[other] = nil }
        columns[target] = header
        settings.columns = columns
    }
}
