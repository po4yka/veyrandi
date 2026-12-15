import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeHistorySheet {
    static let columns: [NativeImportTarget: String] = [
        .date: "Date", .amount: "Amount", .currency: "Currency", .account: "Account",
        .transfer: "Transfer", .category: "Category", .payee: "Payee", .note: "Note",
    ]
    private static let headers = [
        "Date", "Amount", "Currency", "Account", "Transfer", "Category", "Payee", "Note",
    ]

    let header: NativeHistoryImport
    let book: LedgerBook

    func file(_ rows: [NativeHistoryRow]) throws -> NativeImportFile {
        var lines: [String: NativeImportSourceLine] = [:]
        for row in rows {
            guard let source = header.sources.first(where: { $0.label == row.source }),
                let kind = LedgerEventImport.SourceKind(rawValue: source.kind)
            else { throw DomainValidationError.invalidValue("history source") }
            let imported = try LedgerEventImport(
                id: header.id, sourceKind: kind, sourceLabel: row.source, quote: row.quote,
                inferred: Set(row.inferred.compactMap(LedgerEventImport.Field.init(rawValue:))))
            lines[row.key] = try NativeImportSourceLine(
                origin: LedgerEventOrigin(agent: header.agent, imported: imported), reference: row.reference,
                isRefund: row.kind == "refund")
        }
        let sheet = try NativeBankFileSheet(
            name: "History", headers: Self.headers, rows: rows.map(cells), rowIDs: rows.map(\.key))
        return NativeImportFile(
            name: "History", digest: header.id.uuidString, table: try .init(format: .delimited, sheets: [sheet]),
            lines: lines)
    }

    func settings(_ rows: [NativeHistoryRow], decision: NativeHistoryDecision?) -> NativeImportSettings {
        var settings = NativeImportSettings(columns: Self.columns)
        for plan in header.accounts {
            guard let type = AccountType(rawValue: plan.type) else { continue }
            settings.accountEdits[NativeImportValues.key(plan.name)] = .init(
                name: plan.name, type: type, choice: .create, currency: Currency(isoCode: plan.currency))
        }
        let excludedSources = decision?.excludedSources ?? []
        settings.excluded = Set(rows.filter { excludedSources.contains($0.source) }.map(\.key))
            .union(decision?.excludedRows ?? [])
        settings.keptDuplicates = Set(rows.filter(\.allowDuplicate).map(\.key)).union(decision?.includedRows ?? [])
        return settings
    }

    func accountName(_ value: String) -> String? {
        if let id = UUID(uuidString: value),
            let account = book.accounts.first(where: { $0.id.rawValue == id && $0.metadata.state.isActive })
        {
            return account.name
        }
        return header.accounts.first { $0.key == value }?.name
    }

    func categoryName(_ value: String) -> String? {
        if let id = UUID(uuidString: value),
            let category = book.catalog.categories.first(where: { $0.id.rawValue == id && $0.metadata.state.isActive })
        {
            return category.name
        }
        return header.categories.first { $0.key == value }?.name
    }

    private func cells(_ row: NativeHistoryRow) -> [String] {
        let sign = row.isIncoming ? "" : "-"
        return [
            row.date, sign + row.amount, row.currency, accountName(row.account) ?? "",
            row.toAccount.map { accountName($0) ?? $0 } ?? "", row.category.flatMap(categoryName) ?? "",
            row.payee ?? "", row.note ?? "",
        ]
    }
}

enum NativeHistoryMask {
    static func masked(_ text: String?) -> String? {
        text?.replacing(/[0-9](?:[ \-]?[0-9]){11,}/) { match in
            "****" + String(match.output.filter(\.isNumber).suffix(4))
        }
    }
}
