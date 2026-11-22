import VeyrandiCore

/// The values of one row before its account and category are resolved.
struct NativeImportRowDraft {
    let index: Int
    let id: String
    let date: FinancialDate?
    let signed: ExactDecimal?
    let currency: Currency?
    /// The folded Account value, or nil when the row has none.
    let accountKey: String?
    let accountName: String
    var issues: [NativeImportIssue]
}

extension NativeImportEvaluation {
    func draft(_ index: Int) -> NativeImportRowDraft {
        var issues: [NativeImportIssue] = []
        let date = NativeImportValues.date(cell(.date, index), formatter: dateFormatter)
        if date == nil { issues.append(.date) }
        let signed = try? NativeImportValues.amount(cell(.amount, index), decimalSeparator: settings.decimalSeparator)
        if signed == nil || signed?.isZero == true { issues.append(.amount) }
        let code = cell(.currency, index).uppercased()
        let currency = code.isEmpty ? nil : try? Currency(code: code)
        if !code.isEmpty, currency == nil { issues.append(.currency) }
        let account = cell(.account, index)
        return NativeImportRowDraft(
            index: index, id: sheet.rowIDs[index], date: date, signed: signed, currency: currency,
            accountKey: account.isEmpty ? nil : NativeImportValues.key(account), accountName: account, issues: issues)
    }

    func isIncome(_ draft: NativeImportRowDraft) -> Bool {
        guard let signed = draft.signed else { return false }
        return settings.expenseSign == .negative ? !signed.isNegative : signed.isNegative
    }

    func accountPlans(_ drafts: [NativeImportRowDraft]) -> [NativeImportAccountPlan] {
        var order: [String] = []
        var grouped: [String: [NativeImportRowDraft]] = [:]
        for draft in drafts {
            guard let key = draft.accountKey, openAccounts[key] == nil else { continue }
            if grouped[key] == nil { order.append(key) }
            grouped[key, default: []].append(draft)
        }
        let plans = order.map { plan($0, rows: grouped[$0] ?? []) }
        let openNames = Set(openAccounts.keys)
        return plans.map { plan in
            let key = NativeImportValues.key(plan.name)
            let clash =
                openNames.contains(key)
                || plans.contains {
                    $0.key != plan.key && $0.choice == .create && NativeImportValues.key($0.name) == key
                }
            return .init(
                key: plan.key, sourceName: plan.sourceName, name: plan.name, type: plan.type,
                typeRecognized: plan.typeRecognized, choice: plan.choice, currency: plan.currency,
                openingDate: plan.openingDate, rowCount: plan.rowCount,
                nameIsValid: !clash && NativeImportValues.name(plan.name, maximumLength: 40) == plan.name)
        }
    }

    private func plan(_ key: String, rows: [NativeImportRowDraft]) -> NativeImportAccountPlan {
        let source = rows.first?.accountName ?? key
        let edit = settings.accountEdits[key]
        let word = accountTypes[key] ?? ""
        let recognized = word.isEmpty ? nil : NativeImportAccountTypes.type(word)
        var choice = edit?.choice ?? .create
        if choice == .target, settings.target == nil { choice = .create }
        let currencies = rows.compactMap { $0.currency ?? settings.currency }
        let counts = Dictionary(currencies.map { ($0.code, 1) }, uniquingKeysWith: +)
        // The most frequent currency; a tie goes to the first code in alphabetical order, so every run agrees.
        let currency = counts.max { ($0.value, $1.key) < ($1.value, $0.key) }
            .flatMap { best in currencies.first { $0.code == best.key } }
        let earliest = rows.compactMap(\.date).min()
        return .init(
            key: key, sourceName: source,
            name: edit?.name ?? String(NativeImportValues.plain(source).prefix(40)),
            type: edit?.type ?? recognized ?? .bank, typeRecognized: word.isEmpty || recognized != nil,
            choice: choice, currency: currency, openingDate: try? earliest?.adding(days: -1), rowCount: rows.count,
            nameIsValid: true)
    }

    func finish(
        _ draft: NativeImportRowDraft, plans: [NativeImportAccountPlan], catalog: NativeImportCatalogPlanner,
        generation: Int
    ) -> NativeImportRow {
        var issues = draft.issues
        let income = isIncome(draft)
        let resolved = account(draft, plans: plans)
        if let issue = resolved.issue { issues.append(issue) }
        var amount: Money?
        if let signed = draft.signed, !signed.isZero, let currency = resolved.currency {
            amount = try? Money(signed.isNegative ? signed.negated() : signed, currency: currency)
            if (try? amount?.requireEntryPrecision()) == nil { issues.append(.precision); amount = nil }
        }
        let category = catalog.resolve(draft.index, income: income)
        if category.failed { issues.append(.category) }
        let payee = NativeImportValues.plain(cell(.payee, draft.index))
        let counterparty = payee.isEmpty ? nil : counterparties[NativeImportValues.key(payee)]
        let note = [counterparty == nil ? payee : "", NativeImportValues.plain(cell(.note, draft.index))]
            .filter { !$0.isEmpty }.joined(separator: "; ")
        // An earlier import of the same row saved the payee as a counterparty name or inside this note.
        var match: NativeRecordMatch?
        if let amount, let date = draft.date {
            let keys = [payee, note].compactMap {
                NativeRecordMatchIndex.Key(date: date, amount: amount, isIncome: income, name: $0)
            }
            match = keys.lazy.compactMap(matches.match).first
        }
        return NativeImportRow(
            id: draft.id,
            state: state(draft, issues: issues, skipped: resolved.skipped, generation: generation, match: match),
            date: draft.date,
            amount: amount, isIncome: income, account: resolved.ref, category: category.ref,
            counterparty: counterparty.map { .init(spaceID: book.spaceID, id: $0.id) }, note: note,
            repeatNotRecognized: repeatNotRecognized(draft.index))
    }

    private func state(
        _ draft: NativeImportRowDraft, issues: [NativeImportIssue], skipped: Bool, generation: Int,
        match: NativeRecordMatch?
    ) -> NativeImportRowState {
        if settings.excluded.contains(draft.id) { return .excluded }
        if skipped { return .skipped }
        if !issues.isEmpty { return .failed(Array(Set(issues)).sorted { $0.rawValue < $1.rawValue }) }
        let event = NativeImportIdentity.event(
            space: book.spaceID, digest: file.digest, row: draft.id, generation: generation)
        if events[event] != nil
            || importedRows.contains(NativeImportIdentity.bankRow(digest: file.digest, row: draft.id))
        {
            return .duplicate
        }
        if let match, !settings.keptDuplicates.contains(draft.id) { return .possibleDuplicate(match) }
        return .ready
    }
}
