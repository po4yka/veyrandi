import VeyrandiCore

struct NativeImportRowDraft {
    let index: Int
    let id: String
    let date: FinancialDate?
    let signed: ExactDecimal?
    let currency: Currency?
    let accountKey: String?
    let accountName: String
    var issues: [NativeImportIssue]
}

extension NativeImportEvaluation {
    func draft(_ index: Int) -> NativeImportRowDraft {
        var issues: [NativeImportIssue] = []
        if sheet.invalidSplitRows.contains(index) { issues.append(.splitTotal) }
        let date = NativeImportValues.date(cell(.date, index), formatter: dateFormatter)
        if date == nil { issues.append(.date) }
        var signed: ExactDecimal?
        do {
            signed = try NativeImportValues.amount(cell(.amount, index), decimalSeparator: settings.decimalSeparator)
        } catch {
            issues.append(.amount)
        }
        if let signed, signed.isZero { issues.append(.amount) }
        let written = cell(.currency, index).uppercased()
        let marks = [
            "TL": "TRY", "₺": "TRY", "บาท": "THB", "฿": "THB", "₪": "ILS", "ש״ח": "ILS", "ש\"ח": "ILS", "NIS": "ILS",
        ]
        let code = marks[written] ?? written
        let currency = code.isEmpty ? nil : Currency(isoCode: code)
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
        func include(_ key: String, _ draft: NativeImportRowDraft) {
            guard openAccounts[key] == nil else { return }
            if grouped[key] == nil { order.append(key) }
            grouped[key, default: []].append(draft)
        }
        for draft in drafts {
            if let key = draft.accountKey { include(key, draft) }
            guard file.isHistory, !settings.accountEdits.isEmpty else { continue }
            let destination = NativeImportValues.key(cell(.transfer, draft.index))
            if settings.accountEdits[destination] != nil { include(destination, draft) }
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
        let source = rows.first(where: { $0.accountKey == key })?.accountName ?? settings.accountEdits[key]?.name ?? key
        let edit = settings.accountEdits[key]
        let word = accountTypes[key] ?? ""
        let recognized = word.isEmpty ? nil : NativeImportAccountTypes.type(word)
        var choice = edit?.choice ?? .create
        if choice == .target, settings.target == nil { choice = .create }
        let currencies = rows.compactMap { $0.currency ?? settings.currency }
        let counts = Dictionary(currencies.map { ($0.code, 1) }, uniquingKeysWith: +)
        let currency = counts.max { ($0.value, $1.key) < ($1.value, $0.key) }
            .flatMap { best in currencies.first { $0.code == best.key } }
        let earliest = rows.compactMap(\.date).min()
        var openingDate: FinancialDate?
        do {
            openingDate = try earliest?.adding(days: -1)
        } catch {
            NativeFailureLog.record("import account opening date", error)
        }
        return .init(
            key: key, sourceName: source,
            name: edit?.name ?? String(NativeImportValues.plain(source).prefix(40)),
            type: edit?.type ?? recognized ?? .bank, typeRecognized: word.isEmpty || recognized != nil,
            choice: choice, currency: edit?.currency ?? currency, openingDate: openingDate, rowCount: rows.count,
            nameIsValid: true)
    }

    mutating func finish(
        _ draft: NativeImportRowDraft, plans: [NativeImportAccountPlan], catalog: NativeImportCatalogPlanner,
        generation: Int, lines: inout NativeImportLineMatches?
    ) -> NativeImportRow {
        var issues = draft.issues
        let income = isIncome(draft)
        let purpose: ComponentPurpose = file.lines[draft.id]?.isRefund == true ? .refund : income ? .income : .expense
        let resolved = account(draft, plans: plans)
        if let issue = resolved.issue ?? markIssue(draft.index, currency: resolved.currency) { issues.append(issue) }
        let transfer = transfer(draft, from: resolved, plans: plans)
        if let issue = transfer.issue { issues.append(issue) }
        let other: NativeImportAccountRef? = if case .account(let ref)? = transfer.value { ref } else { nil }
        if let issue = boundary(draft.date, [resolved.ref, other]) { issues.append(issue) }
        var amount: Money?
        if let signed = draft.signed, !signed.isZero, let currency = resolved.currency {
            let money = Money(signed.isNegative ? signed.negated() : signed, currency: currency)
            if money.hasEntryPrecision { amount = money } else { issues.append(.precision) }
        }
        let category =
            other == nil ? catalog.resolve(draft.index, purpose: purpose, income: income) : (ref: nil, failed: false)
        if category.failed { issues.append(.category) }
        let payee = NativeImportValues.plain(cell(.payee, draft.index))
        let counterparty = payee.isEmpty ? nil : counterparties[NativeImportValues.key(payee)]
        let note = [counterparty == nil ? payee : "", NativeImportValues.plain(cell(.note, draft.index))]
            .filter { !$0.isEmpty }.joined(separator: "; ")
        let source = file.lines[draft.id]?.source.sourceLabel
        let lineKeys = [resolved.ref, other].compactMap {
            key(draft.date, amount, account: $0, purpose: other == nil ? purpose : .transferPrincipal)
        }
        let match: NativeRecordMatch? =
            if let source { lineKeys.compactMap { lines?.match($0, source: source) }.first } else {
                nameMatch(draft.date, amount, income: income, names: [payee, note])
            }
        let state = state(draft, issues: issues, resolved: resolved, generation: generation, match: match)
        for key in lineKeys where state == .ready {
            if let source { lines?.stage(key, source: source, row: draft.id) }
        }
        return NativeImportRow(
            id: draft.id, state: state, date: draft.date,
            amount: amount, isIncome: income, purpose: purpose, account: resolved.ref, transfer: transfer.value,
            category: category.ref,
            counterparty: counterparty.map { .init(spaceID: book.spaceID, id: $0.id) }, note: note,
            repeatNotRecognized: repeatNotRecognized(draft.index))
    }

    private func markIssue(_ index: Int, currency: Currency?) -> NativeImportIssue? {
        guard let currency, !NativeImportValues.marksFit(cell(.amount, index), currency: currency) else { return nil }
        return .currency
    }

    private func nameMatch(
        _ date: FinancialDate?, _ amount: Money?, income: Bool, names: [String]
    ) -> NativeRecordMatch? {
        guard let date, let amount else { return nil }
        return names.lazy
            .compactMap { NativeRecordMatchIndex.Key(date: date, amount: amount, isIncome: income, name: $0) }
            .compactMap(matches.match).first
    }

    private func key(
        _ date: FinancialDate?, _ amount: Money?, account: NativeImportAccountRef?, purpose: ComponentPurpose
    ) -> NativeImportLineMatches.Key? {
        guard let date, let amount, let account else { return nil }
        return .init(account: account, date: date, amount: amount, purpose: purpose)
    }

    private mutating func state(
        _ draft: NativeImportRowDraft, issues: [NativeImportIssue], resolved: NativeImportResolvedAccount,
        generation: Int,
        match: NativeRecordMatch?
    ) -> NativeImportRowState {
        if settings.excluded.contains(draft.id) { return .excluded }
        if resolved.skipped { return .skipped }
        if !issues.isEmpty { return .failed(Array(Set(issues)).sorted { $0.rawValue < $1.rawValue }) }
        let key = NativeImportIdentity.rowKey(file, row: draft.id, account: resolved.ref)
        let event = NativeImportIdentity.event(space: book.spaceID, file: file, row: key, generation: generation)
        let bankRow = NativeImportIdentity.bankRow(file, row: draft.id, key: key)
        if events[event] != nil || importedRows.contains(bankRow) { return .duplicate }
        if let match, !settings.keptDuplicates.contains(draft.id) { return .possibleDuplicate(match) }
        importedRows.insert(bankRow)
        return .ready
    }
}
