import VeyrandiCore

struct NativeImportResolvedAccount {
    var ref: NativeImportAccountRef?
    var currency: Currency?
    var issue: NativeImportIssue?
    var skipped = false
}

extension NativeImportEvaluation {
    func account(_ draft: NativeImportRowDraft, plans: [NativeImportAccountPlan]) -> NativeImportResolvedAccount {
        guard let key = draft.accountKey else { return target(draft) }
        if let matches = openAccounts[key], let first = matches.first {
            guard matches.count > 1 else { return existing(first, draft: draft) }
            guard let choice = settings.ambiguousAccounts[key],
                let unit = book.units.first(where: { $0.id == choice && $0.metadata.state.isActive }),
                let account = matches.first(where: { $0.id == unit.account.id })
            else { return .init(issue: .account) }
            if let currency = draft.currency, currency != unit.currency { return existing(account, draft: draft) }
            return .init(ref: .existing(unit), currency: unit.currency)
        }
        guard let plan = plans.first(where: { $0.key == key }) else { return .init(issue: .account) }
        switch plan.choice {
        case .skip: return .init(skipped: true)
        case .target: return target(draft)
        case .create:
            let currency = draft.currency ?? settings.currency
            guard let currency, currency == plan.currency else { return .init(ref: .planned(key), issue: .currency) }
            return .init(ref: .planned(key), currency: currency)
        }
    }

    func transfer(
        _ draft: NativeImportRowDraft, from account: NativeImportResolvedAccount, plans: [NativeImportAccountPlan]
    ) -> (value: NativeImportTransfer?, issue: NativeImportIssue?) {
        let name = cell(.transfer, draft.index)
        guard !name.isEmpty, let currency = account.currency else { return (nil, nil) }
        let key = NativeImportValues.key(name)
        guard key != draft.accountKey,
            let value = secondAccount(key, currency: currency, draft: draft, plans: plans),
            account.ref.map({ value != .account($0) }) ?? true
        else { return (nil, .transfer) }
        return (value, nil)
    }

    private func secondAccount(
        _ key: String, currency: Currency, draft: NativeImportRowDraft, plans: [NativeImportAccountPlan]
    ) -> NativeImportTransfer? {
        if let matches = openAccounts[key] {
            guard matches.count == 1, let match = matches.first,
                let unit = book.units.first(where: {
                    $0.account.id == match.id && $0.metadata.state.isActive && $0.currency == currency
                })
            else { return nil }
            return .account(.existing(unit))
        }
        guard let plan = plans.first(where: { $0.key == key }) else { return .outside }
        switch plan.choice {
        case .skip: return .outside
        case .create: return plan.currency == currency ? .account(.planned(key)) : nil
        case .target:
            guard let ref = target(draft).ref, case .existing(let unit) = ref, unit.currency == currency else {
                return nil
            }
            return .account(ref)
        }
    }

    func boundary(_ date: FinancialDate?, _ refs: [NativeImportAccountRef?]) -> NativeImportIssue? {
        guard file.isHistory, let date else { return nil }
        for case .existing(let unit)? in refs {
            let opening = book.openings.first {
                $0.accountUnit.id == unit.id && $0.metadata.state.hasFinancialEffect
            }
            guard let opening, date < opening.date else { return .opening }
        }
        return nil
    }

    private func target(_ draft: NativeImportRowDraft) -> NativeImportResolvedAccount {
        guard let id = settings.target,
            let unit = book.units.first(where: { $0.id == id && $0.metadata.state.isActive }),
            let account = book.accounts.first(where: { $0.id == unit.account.id && $0.metadata.state.isActive })
        else { return .init(issue: .account) }
        if let currency = draft.currency, currency != unit.currency {
            return existing(account, draft: draft)
        }
        return .init(ref: .existing(unit), currency: unit.currency)
    }

    private func existing(_ account: Account, draft: NativeImportRowDraft) -> NativeImportResolvedAccount {
        let units = book.units.filter { $0.account.id == account.id && $0.metadata.state.isActive }
        let unit: AccountUnit? =
            if let currency = draft.currency { units.first { $0.currency == currency } } else {
                units.count == 1 ? units.first : nil
            }
        guard let unit else { return .init(currency: draft.currency, issue: .currency) }
        return .init(ref: .existing(unit), currency: unit.currency)
    }
}
