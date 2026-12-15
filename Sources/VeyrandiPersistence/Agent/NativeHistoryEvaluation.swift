import Foundation
import VeyrandiApplication
import VeyrandiCore

struct NativeHistoryEvaluation {
    let book: LedgerBook
    let file: NativeImportFile?
    let preview: NativeImportPreview?
    let rows: [NativeHistoryRow]
    private let states: [String: NativeImportRow]

    init(header: NativeHistoryImport, rows: [NativeHistoryRow], decision: NativeHistoryDecision?, book: LedgerBook)
        throws(NativeAgentToolError)
    {
        self.book = book
        let rows = decision.map { decision in rows.map(decision.corrected) } ?? rows
        self.rows = rows
        guard !rows.isEmpty else {
            (file, preview, states) = (nil, nil, [:])
            return
        }
        let sheet = NativeHistorySheet(header: header, book: book)
        let file: NativeImportFile
        do {
            file = try sheet.file(rows)
        } catch {
            throw NativeAgentToolError(.unavailable, "The rows of the import could not be read.")
        }
        let preview = NativeImportEvaluation.evaluate(
            file, settings: sheet.settings(rows, decision: decision), book: book)
        self.file = file
        self.preview = preview
        states = Dictionary(preview.rows.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    var command: (preview: NativeImportPreview, file: NativeImportFile)? {
        guard let preview, let file, preview.canCommit else { return nil }
        return (preview, file)
    }

    func isStaged(_ row: NativeHistoryRow) -> Bool {
        switch states[row.key]?.state {
        case .ready?, .possibleDuplicate?: true
        default: false
        }
    }

    func isIncluded(_ row: NativeHistoryRow) -> Bool { states[row.key]?.state == .ready }

    func reviewState(_ row: NativeHistoryRow) -> NativeHistoryImportReview.RowState {
        switch states[row.key]?.state {
        case .ready?: .included
        case .excluded?: .excluded
        case .possibleDuplicate?: .possibleDuplicate
        default: .notAddable
        }
    }

    func match(_ row: NativeHistoryRow) -> String? {
        guard case .possibleDuplicate(let match)? = states[row.key]?.state else { return nil }
        let parts = match.name.split(separator: "\u{1F}", omittingEmptySubsequences: false)
        let name = parts.count == 2 ? String(parts[0]) : match.name
        return name.isEmpty ? nil : name
    }

    func json(_ row: NativeHistoryRow) -> NativeAgentJSON {
        var fields: [String: NativeAgentJSON] = ["source": .string(row.source), "reference": .string(row.reference)]
        guard let evaluated = states[row.key] else {
            return .object(fields.merging(Self.failure("reference", "The row could not be evaluated.")) { $1 })
        }
        switch evaluated.state {
        case .ready:
            fields["state"] = "staged"
            if row.allowDuplicate { fields["includedByAgent"] = true }
        case .possibleDuplicate(let match):
            fields["state"] = "possibleDuplicate"
            fields["match"] = Self.match(match)
        case .duplicate:
            let record = book.events.first { $0.bankImportRow == file?.lines[row.key]?.bankImportRow }
            let name = record.map { "the record \($0.id.rawValue.uuidString)" } ?? "a record"
            fields.merge(Self.failure("reference", "The book holds this source line as \(name).")) { $1 }
        case .failed(let issues):
            fields.merge(failure(issues, row: evaluated)) { $1 }
        case .excluded:
            fields["state"] = "excluded"
        case .skipped:
            fields.merge(Self.failure("account", "The account of the row is skipped.")) { $1 }
        }
        return .object(fields)
    }

    static func failure(_ field: String, _ reason: String) -> [String: NativeAgentJSON] {
        ["state": "notStaged", "field": .string(field), "reason": .string(reason)]
    }

    private static func match(_ match: NativeRecordMatch) -> NativeAgentJSON {
        let parts = match.name.split(separator: "\u{1F}", omittingEmptySubsequences: false).map(String.init)
        var fields: [String: NativeAgentJSON] = [
            "date": NativeAgentValue.date(match.date), "amount": NativeAgentValue.money(match.amount),
        ]
        if parts.count == 2 {
            fields["kind"] = "row"
            fields["source"] = .string(parts[0])
            fields["reference"] = .string(parts[1])
        } else {
            fields["kind"] = "record"
            fields["name"] = .string(match.name)
        }
        return .object(fields)
    }

    private func failure(_ issues: [NativeImportIssue], row: NativeImportRow) -> [String: NativeAgentJSON] {
        guard let issue = issues.first(where: { $0 == .opening }) ?? issues.first else {
            return Self.failure("reference", "The row is not valid.")
        }
        switch issue {
        case .opening: return Self.failure("date", opening(row))
        case .date: return Self.failure("date", "The date has the form YYYY-MM-DD.")
        case .splitTotal: return Self.failure("amount", "The split amounts must add up to the transaction total.")
        case .splitIncomplete: return Self.failure("amount", "Review all parts of this transaction before import.")
        case .amount, .precision:
            return Self.failure("amount", "The amount does not fit the currency of the account.")
        case .currency: return Self.failure("currency", "The account has no unit in this currency.")
        case .account: return Self.failure("account", "The account of the row is not clear.")
        case .category: return Self.failure("category", "The category does not permit this kind.")
        case .transfer: return Self.failure("toAccount", "The second account cannot take this transfer.")
        }
    }

    func conflictingOpening(_ row: NativeHistoryRow) -> FinancialDate? {
        guard let evaluated = states[row.key], case .failed(let issues) = evaluated.state, issues.contains(.opening)
        else { return nil }
        return conflictingOpening(evaluated)
    }

    private func opening(_ row: NativeImportRow) -> String {
        guard let date = conflictingOpening(row) else {
            return "The account has no opening. History is the period before the opening of its account."
        }
        return "The date is on or after the opening of the account on "
            + "\(NativePersonalAPIRecords.dateText(date)). Add current records with add_records."
    }

    private func conflictingOpening(_ row: NativeImportRow) -> FinancialDate? {
        let units: [AccountUnit] = [row.account, row.transferAccount].compactMap {
            if case .existing(let unit)? = $0 { unit } else { nil }
        }
        for unit in units {
            let opening = book.openings.first {
                $0.accountUnit.id == unit.id && $0.metadata.state.hasFinancialEffect
            }
            if let opening, let date = row.date, date >= opening.date { return opening.date }
        }
        return nil
    }
}

extension NativeImportRow {
    var transferAccount: NativeImportAccountRef? {
        if case .account(let ref)? = transfer { ref } else { nil }
    }
}
