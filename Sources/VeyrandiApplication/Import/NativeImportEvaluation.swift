import Foundation
public import VeyrandiCore

/// Evaluates a mapped file against the current book. It is pure: it creates no account, category, or record.
public struct NativeImportEvaluation {
    let file: NativeImportFile
    let settings: NativeImportSettings
    let book: LedgerBook
    let sheet: NativeBankFileSheet
    let openAccounts: [String: Account]
    let accountTypes: [String: String]
    let dateFormatter: DateFormatter
    /// Lookups built once, so each row costs a constant number of reads of the book.
    let events: [EntityID<LedgerEvent>: Bool]
    let matches: NativeRecordMatchIndex
    let counterparties: [String: Counterparty]

    public static func evaluate(
        _ file: NativeImportFile, settings: NativeImportSettings, book: LedgerBook
    ) -> NativeImportPreview {
        let index = file.table.sheets.indices.contains(settings.sheet) ? settings.sheet : 0
        let evaluation = Self(file: file, settings: settings, book: book, sheet: file.table.sheets[index])
        return evaluation.preview()
    }

    init(file: NativeImportFile, settings: NativeImportSettings, book: LedgerBook, sheet: NativeBankFileSheet) {
        self.file = file
        self.settings = settings
        self.book = book
        self.sheet = sheet
        var open: [String: Account] = [:]
        for account in book.accounts where account.metadata.state.isActive {
            open[NativeImportValues.key(account.name)] = account
        }
        openAccounts = open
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

    /// The import of this file that the rows belong to. When every record of an import left the book, as Undo
    /// import does, the rows start a new generation with new identities. A record that the person moved to Trash
    /// alone keeps its generation, so another import of the file does not bring it back.
    private func generation(of rows: [String]) -> Int {
        var generation = 0
        while true {
            let known = rows.compactMap { row in
                events[
                    NativeImportIdentity.event(
                        space: book.spaceID, digest: file.digest, row: row, generation: generation)]
            }
            if known.isEmpty || known.contains(true) { return generation }
            generation += 1
        }
    }

    func preview() -> NativeImportPreview {
        let drafts = sheet.rows.indices.map(draft)
        let generation = generation(of: drafts.map(\.id))
        let plans = accountPlans(drafts)
        let catalog = NativeImportCatalogPlanner(book: book, settings: settings, sheet: sheet)
        var rows: [NativeImportRow] = []
        for draft in drafts {
            rows.append(finish(draft, plans: plans, catalog: catalog, generation: generation))
        }
        let categories = catalog.plans(rows)
        return NativeImportPreview(
            generation: generation, rows: rows, accounts: plans, categories: categories,
            newGroups: NativeImportCatalogPlanner.newGroups(categories), keptCategories: catalog.keptCategories(rows),
            repeats: repeatPlans(rows))
    }
}
