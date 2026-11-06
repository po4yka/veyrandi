extension LedgerBook {
    func capitalOwnerChange(
        _ target: LedgerEntityReference, next: LedgerCommandWorkingRead, reason: String?
    ) -> DetailedRevisionChange? {
        let before: LedgerRevisionSnapshot?
        let after: LedgerRevisionSnapshot?
        switch target {
        case .asset(let ref):
            before = capital.assets.first { $0.asset.id == ref.id }.map { .investmentAsset($0) }
            after = next.assets.first { $0.asset.id == ref.id }.map { .investmentAsset($0) }
        case .assetPosition(let ref):
            before = capital.holdings.first { $0.position.id == ref.id }.map { .investmentHolding($0) }
            after = next.holdings.first { $0.position.id == ref.id }.map { .investmentHolding($0) }
        case .noncashPosition(let ref):
            before = capital.noncash.first { $0.id == ref.id }.map { .noncashPosition($0) }
            after = next.noncash.first { $0.id == ref.id }.map { .noncashPosition($0) }
        case .debt(let ref):
            before = capital.debts.first { $0.debt.id == ref.id }.map { .debt($0) }
            after = next.debts.first { $0.debt.id == ref.id }.map { .debt($0) }
        default: return nil
        }
        guard let before, let after, before != after else { return nil }
        return .init(before: before, after: after, reason: reason)
    }
}
