import Foundation
import VeyrandiCore

struct NativeHistoryFailure: Error, Hashable {
    let field: String
    let reason: String
}

struct NativeHistoryRowCheck {
    private static let kinds = ["expense", "income", "refund", "transfer"]
    private static let payeeBytes = 400
    private static let noteBytes = 2000

    let sheet: NativeHistorySheet
    let today: FinancialDate

    func row(_ input: NativeHistoryStageInput.Row, staged: Set<String>) throws(NativeHistoryFailure)
        -> NativeHistoryRow
    {
        let (source, reference) = try identity(input, staged: staged)
        let (date, kind) = try values(input)
        let (amount, currency) = try money(input)
        let account = try accounts(input, source: source, kind: kind)
        for key in [account, kind == "transfer" ? input.toAccount : nil] {
            guard let plan = sheet.header.accounts.first(where: { $0.key == key }) else { continue }
            guard currency == plan.currency else {
                throw .init(field: "currency", reason: "The planned account uses \(plan.currency).")
            }
            guard date < today else {
                throw .init(field: "date", reason: "A row of a planned account is before today.")
            }
        }
        try texts(input, kind: kind)
        return NativeHistoryRow(
            source: source, reference: reference, date: input.date ?? "", kind: kind, amount: amount,
            currency: currency, account: account, toAccount: kind == "transfer" ? input.toAccount : nil,
            category: kind == "transfer" ? nil : input.category, payee: NativeHistoryMask.masked(input.payee),
            note: NativeHistoryMask.masked(input.note), quote: NativeHistoryMask.masked(input.quote),
            inferred: (input.inferred ?? []).sorted(), allowDuplicate: input.allowDuplicate ?? false)
    }

    private func identity(_ input: NativeHistoryStageInput.Row, staged: Set<String>) throws(NativeHistoryFailure)
        -> (String, String)
    {
        guard
            let source = NativeHistoryDeclaration.label(
                input.source, LedgerEventImport.labelLimit, bytes: LedgerEventImport.labelBytes),
            sheet.header.sources.contains(where: { $0.label == source })
        else {
            throw .init(field: "source", reason: "The import declares no source with this label.")
        }
        guard let reference = NativeHistoryDeclaration.label(input.reference, 100, bytes: 400) else {
            throw .init(field: "reference", reason: "The reference holds 1 to 100 characters and at most 400 bytes.")
        }
        guard !staged.contains(NativeHistoryRow.key(source, reference)) else {
            throw .init(field: "reference", reason: "The import holds the row \(source) \(reference).")
        }
        return (source, reference)
    }

    private func values(_ input: NativeHistoryStageInput.Row) throws(NativeHistoryFailure) -> (FinancialDate, String) {
        guard let date = input.date.flatMap(NativeAgentValue.day) else {
            throw .init(field: "date", reason: "The date has the form YYYY-MM-DD.")
        }
        guard let kind = input.kind, Self.kinds.contains(kind) else {
            throw .init(field: "kind", reason: "The kind is expense, income, refund, or transfer.")
        }
        return (date, kind)
    }

    private func money(_ input: NativeHistoryStageInput.Row) throws(NativeHistoryFailure) -> (String, String) {
        guard let amount = input.amount, let value = ExactDecimal(exactly: amount), value.isPositive else {
            throw .init(field: "amount", reason: "The amount is a positive decimal string, such as 12.50.")
        }
        guard let currency = input.currency?.uppercased(), Currency(isoCode: currency) != nil else {
            throw .init(field: "currency", reason: "The currency is an ISO 4217 code.")
        }
        return (amount, currency)
    }

    private func accounts(_ input: NativeHistoryStageInput.Row, source: String, kind: String)
        throws(NativeHistoryFailure) -> String
    {
        guard let account = input.account,
            NativeHistoryDeclaration.known(account, book: sheet.book, header: sheet.header)
        else { throw .init(field: "account", reason: "The account is an account of the book or a planned account.") }
        let declared = sheet.header.sources.first { $0.label == source }?.account
        guard account == declared || (kind == "transfer" && input.toAccount == declared) else {
            throw .init(field: "account", reason: "The row is not of the account that its source declares.")
        }
        guard kind == "transfer" else { return account }
        guard let second = input.toAccount, !second.isEmpty, second != account else {
            throw .init(field: "toAccount", reason: "A transfer names its second account.")
        }
        guard second.utf8.count <= 240 else {
            throw .init(field: "toAccount", reason: "The second account holds at most 240 bytes.")
        }
        if UUID(uuidString: second) != nil, sheet.accountName(second) == nil {
            throw .init(field: "toAccount", reason: "The book holds no active account with this identifier.")
        }
        return account
    }

    private func texts(_ input: NativeHistoryStageInput.Row, kind: String) throws(NativeHistoryFailure) {
        if kind != "transfer", let category = input.category, sheet.categoryName(category) == nil {
            throw .init(field: "category", reason: "The book and the import plan hold no such category.")
        }
        if let quote = input.quote,
            quote.count > LedgerEventImport.quoteLimit || quote.utf8.count > LedgerEventImport.quoteBytes
        {
            throw .init(
                field: "quote",
                reason: "The quote holds at most \(LedgerEventImport.quoteLimit) characters and "
                    + "\(LedgerEventImport.quoteBytes) bytes.")
        }
        if let payee = input.payee, payee.utf8.count > Self.payeeBytes {
            throw .init(field: "payee", reason: "The payee holds at most \(Self.payeeBytes) bytes.")
        }
        if let note = input.note, note.utf8.count > Self.noteBytes {
            throw .init(field: "note", reason: "The note holds at most \(Self.noteBytes) bytes.")
        }
        let fields = input.inferred ?? []
        guard fields.allSatisfy({ LedgerEventImport.Field(rawValue: $0) != nil }) else {
            throw .init(field: "inferred", reason: "An inferred field is category, counterparty, kind, or date.")
        }
    }

    func capital(_ input: NativeHistoryStageInput.Capital, staged: Set<String>) throws(NativeHistoryFailure)
        -> NativeHistoryCapital
    {
        guard let text = input.date, let date = NativeAgentValue.day(text) else {
            throw .init(field: "date", reason: "The date has the form YYYY-MM-DD.")
        }
        guard Self.isMonthEnd(date) else {
            throw .init(field: "date", reason: "A capital value is for the last day of a month.")
        }
        let first = sheet.book.openings.filter(\.metadata.state.hasFinancialEffect).map(\.date).min()
        guard let first, date < first else {
            throw .init(field: "date", reason: "A capital value is before the first opening of the book.")
        }
        if let saved = sheet.book.capital.snapshots.first(where: { $0.date == date }) {
            throw .init(field: "date", reason: "The book holds a \(saved.origin.rawValue) capital value on \(text).")
        }
        guard !staged.contains(text) else {
            throw .init(field: "date", reason: "The import holds a capital value for \(text).")
        }
        guard let currency = input.currency?.uppercased(), Currency(isoCode: currency) != nil else {
            throw .init(field: "currency", reason: "The currency is an ISO 4217 code.")
        }
        let figures = [input.assets, input.liabilities, input.netWorth].compactMap(\.self)
        guard !figures.isEmpty, figures.allSatisfy({ ExactDecimal(exactly: $0) != nil }) else {
            throw .init(
                field: "netWorth", reason: "A value holds assets, liabilities, or net worth as decimal strings.")
        }
        return .init(
            date: text, currency: currency, assets: input.assets, liabilities: input.liabilities,
            netWorth: input.netWorth)
    }

    private static func isMonthEnd(_ date: FinancialDate) -> Bool {
        do {
            return try date.adding(days: 1).month != date.month
        } catch {
            return false
        }
    }
}
