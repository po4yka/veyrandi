extension LedgerBook {
    func detailedChange(
        _ target: LedgerEntityReference, next: LedgerCommandWorkingRead, reason: String?
    ) -> DetailedRevisionChange? {
        let before: LedgerRevisionSnapshot?
        let after: LedgerRevisionSnapshot?
        switch target {
        case .asset, .assetPosition, .debt, .noncashPosition:
            return capitalOwnerChange(target, next: next, reason: reason)
        case .subscription, .budget, .fundingTarget, .goal, .fundingAllocation:
            return planningOwnerChange(target, next: next, reason: reason)
        case .event(let ref):
            before = events.first { $0.id == ref.id }.map { .event($0.content, $0.dates) }
            after = next.events.first { $0.id == ref.id }.map { .event($0.content, $0.dates) }
        case .opening(let ref):
            before = openings.first { $0.id == ref.id }.map { .opening($0.amount, $0.date) }
            after = next.openings.first { $0.id == ref.id }.map { .opening($0.amount, $0.date) }
        case .account(let ref):
            before = accounts.first { $0.id == ref.id }.map(Self.snapshot)
            after = next.accounts.first { $0.id == ref.id }.map(Self.snapshot)
        case .unit(let ref):
            before = units.first { $0.id == ref.id }.map { .unit(account: $0.account, currency: $0.currency) }
            after = next.units.first { $0.id == ref.id }.map { .unit(account: $0.account, currency: $0.currency) }
        case .category(let ref):
            before = catalog.categories.first { $0.id == ref.id }.map(Self.snapshot)
            after = next.categories.first { $0.id == ref.id }.map(Self.snapshot)
        case .counterparty(let ref):
            before = catalog.counterparties.first { $0.id == ref.id }.map {
                .counterparty(name: $0.name, roles: $0.roles)
            }
            after = next.counterparties.first { $0.id == ref.id }.map { .counterparty(name: $0.name, roles: $0.roles) }
        default: return nil
        }
        guard let before, let after, before != after else { return nil }
        return DetailedRevisionChange(before: before, after: after, reason: reason)
    }

    private static func snapshot(_ value: Account) -> LedgerRevisionSnapshot {
        .account(name: value.name, type: value.type, inclusion: value.inclusion, expiry: value.expiry)
    }

    private static func snapshot(_ value: Category) -> LedgerRevisionSnapshot {
        .category(
            name: value.name, parent: value.parent, applicability: value.applicability, icon: value.icon,
            color: value.color)
    }
}
