import VeyrandiCore

struct NativeImportResolvedAccount {
    var ref: NativeImportAccountRef?
    var currency: Currency?
    var issue: NativeImportIssue?
    var skipped = false
}

extension NativeImportEvaluation {
    /// A row goes to the open account its Account value names, to a planned account, or to the target account.
    /// A row never converts: its currency must be a currency unit of the account. There is no unexplained rate.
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
