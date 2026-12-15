import Foundation
public import VeyrandiCore

public struct NativeImportEvaluation {
    let file: NativeImportFile
    let settings: NativeImportSettings
    let book: LedgerBook
    let sheet: NativeBankFileSheet
    let openAccounts: [String: [Account]]
    let accountTypes: [String: String]
    let dateFormatter: DateFormatter
    let events: [EntityID<LedgerEvent>: Bool]
    private let undoGroups: [Set<EntityID<LedgerEvent>>]
    var importedRows: Set<UUID>
    let matches: NativeRecordMatchIndex
    let counterparties: [String: Counterparty]

    public static func evaluate(
        _ file: NativeImportFile, settings: NativeImportSettings, book: LedgerBook
    ) -> NativeImportPreview {
        evaluate(file, settings: settings, book: book, check: {})
    }

    public static func evaluate(
        _ file: NativeImportFile, settings: NativeImportSettings, book: LedgerBook, check: () throws -> Void
    ) rethrows -> NativeImportPreview {
        let index = file.table.sheets.indices.contains(settings.sheet) ? settings.sheet : 0
        var evaluation = Self(file: file, settings: settings, book: book, sheet: file.table.sheets[index])
        return try evaluation.preview(check: check)
    }

    init(file: NativeImportFile, settings: NativeImportSettings, book: LedgerBook, sheet: NativeBankFileSheet) {
        self.file = file
        self.settings = settings
        self.book = book
        self.sheet = sheet
        openAccounts = Dictionary(grouping: book.accounts.filter(\.metadata.state.isActive)) {
            NativeImportValues.key($0.name)
        }
        var types: [String: String] = [:]
        for (account, type) in zip(
            Self.values(sheet, settings.columns[.account]), Self.values(sheet, settings.columns[.accountType]))
        where types[NativeImportValues.key(account)] == nil {
            types[NativeImportValues.key(account)] = type
        }
        accountTypes = types
        dateFormatter = NativeImportValues.formatter(settings.dateFormat)
        events = Dictionary(
            book.events.map { ($0.id, $0.metadata.state.hasFinancialEffect) }, uniquingKeysWith: { first, _ in first })
        let undoCommands = Set(
            book.journal.filter { $0.command.reason == NativeImportCommand.undoReason }
                .map { $0.result.id })
        let groups = book.trash.filter { undoCommands.contains($0.group.removalCommand.id) }
            .map { Set($0.priorEvents.map(\.id)) }
        undoGroups = groups
        let undone = groups.reduce(into: Set<EntityID<LedgerEvent>>()) { $0.formUnion($1) }
        importedRows = Set(book.events.filter { !undone.contains($0.id) }.compactMap(\.bankImportRow))
        matches = NativeRecordMatchIndex(book: book)
        var payees: [String: Counterparty] = [:]
        for payee in book.catalog.counterparties where payee.metadata.state.isActive {
            payees[NativeImportValues.key(payee.name)] = payee
        }
        counterparties = payees
    }

    static func values(_ sheet: NativeBankFileSheet, _ header: String?) -> [String] {
        guard let header, sheet.headers.contains(header) else {
            return Array(repeating: "", count: sheet.rows.count)
        }
        return sheet.column(header)
    }

    func cell(_ target: NativeImportTarget, _ row: Int) -> String {
        guard let header = settings.columns[target], let column = sheet.headers.firstIndex(of: header) else {
            return ""
        }
        return sheet.rows[row][column].trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func generation(of rows: [String]) -> Int {
        guard !file.isHistory else { return 0 }
        var generation = 0
        while true {
            let known = rows.compactMap { row -> EntityID<LedgerEvent>? in
                let id = NativeImportIdentity.event(
                    space: book.spaceID, file: file, row: row, generation: generation)
                return events[id] == nil ? nil : id
            }
            let removedTogether =
                !known.isEmpty && !known.contains { events[$0] == true }
                && undoGroups.contains { $0.isSuperset(of: known) }
            guard removedTogether else { return generation }
            generation += 1
        }
    }

    private func rank(_ draft: NativeImportRowDraft) -> Int {
        switch file.lines[draft.id]?.source.sourceKind {
        case .statement: 0
        case .receipt, .other, nil: 1
        case .message: 2
        }
    }

    mutating func preview(check: () throws -> Void) rethrows -> NativeImportPreview {
        var drafts: [NativeImportRowDraft] = []
        drafts.reserveCapacity(sheet.rows.count)
        for index in sheet.rows.indices {
            try check()
            drafts.append(draft(index))
        }
        let plans = accountPlans(drafts)
        let generation = generation(
            of: drafts.map { draft in
                guard file.table.transactionIDs[draft.id] != nil else { return draft.id }
                return NativeImportIdentity.rowKey(file, row: draft.id, account: account(draft, plans: plans).ref)
            })
        let catalog = NativeImportCatalogPlanner(book: book, settings: settings, sheet: sheet)
        var lines = file.isHistory ? NativeImportLineMatches(book: book) : nil
        var finished = [NativeImportRow?](repeating: nil, count: drafts.count)
        for index in drafts.indices.sorted(by: { (rank(drafts[$0]), $0) < (rank(drafts[$1]), $1) }) {
            try check()
            finished[index] = finish(
                drafts[index], plans: plans, catalog: catalog, generation: generation, lines: &lines)
        }
        var rows = finished.compactMap(\.self)
        if file.table.format == .qif {
            for group in sheet.splitGroups where !group.allSatisfy({ rows[$0].state == .ready }) {
                for index in group where rows[index].state == .ready {
                    rows[index].state = .failed([.splitIncomplete])
                }
            }
            pairTransfers(&rows, generation: generation)
        }
        let categories = catalog.plans(rows)
        var seen: Set<String> = []
        let ambiguous = drafts.compactMap { draft -> NativeImportAmbiguousAccount? in
            guard let key = draft.accountKey, let candidates = openAccounts[key], candidates.count > 1,
                seen.insert(key).inserted
            else { return nil }
            return .init(id: key, name: draft.accountName, candidates: Set(candidates.map(\.id)))
        }
        return NativeImportPreview(
            generation: generation, rows: rows, accounts: plans, ambiguousAccounts: ambiguous, categories: categories,
            newGroups: NativeImportCatalogPlanner.newGroups(categories), keptCategories: catalog.keptCategories(rows),
            repeats: repeatPlans(rows))
    }
}
