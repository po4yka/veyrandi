extension LedgerRestoreMapper {
    func capitalSnapshot(_ value: LedgerRevisionSnapshot) throws -> LedgerRevisionSnapshot {
        switch value {
        case .investmentAsset(let value): try .investmentAsset(investmentAsset(value))
        case .investmentHolding(let value): try .investmentHolding(investmentHolding(value))
        case .debt(let value): try .debt(debtPlan(value))
        case .noncashPosition(let value): try .noncashPosition(noncash(value))
        case .capitalSnapshot(let value): try .capitalSnapshot(capitalSnapshotRecord(value))
        default: throw DomainValidationError.invalidValue("capital revision snapshot")
        }
    }

    /// A retained snapshot keeps its date and figures in the restored book.
    func capitalSnapshotRecord(_ value: CapitalSnapshot) throws -> CapitalSnapshot {
        try .init(
            id: id(value.id), metadata: metadata(value.metadata), date: value.date, origin: value.origin,
            currency: value.currency, assets: value.assets, liabilities: value.liabilities, netWorth: value.netWorth)
    }
}
