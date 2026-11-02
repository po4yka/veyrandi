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
    let eventIDs: Set<EntityID<LedgerEvent>>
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
        eventIDs = Set(book.events.map(\.id))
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

    func preview() -> NativeImportPreview {
        let drafts = sheet.rows.indices.map(draft)
        let plans = accountPlans(drafts)
        let catalog = NativeImportCatalogPlanner(book: book, settings: settings, sheet: sheet)
        var rows: [NativeImportRow] = []
        for draft in drafts {
            rows.append(finish(draft, plans: plans, catalog: catalog))
        }
        let categories = catalog.plans(rows)
        return NativeImportPreview(
            rows: rows, accounts: plans, categories: categories,
            newGroups: NativeImportCatalogPlanner.newGroups(categories), keptCategories: catalog.keptCategories(rows))
    }
}
