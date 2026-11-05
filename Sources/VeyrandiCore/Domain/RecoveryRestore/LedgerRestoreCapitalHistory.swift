extension LedgerRestoreMapper {
    func capitalSnapshot(_ value: LedgerRevisionSnapshot) throws -> LedgerRevisionSnapshot {
        switch value {
        case .investmentAsset(let value): try .investmentAsset(investmentAsset(value))
        case .investmentHolding(let value): try .investmentHolding(investmentHolding(value))
        case .debt(let value): try .debt(debtPlan(value))
        case .noncashPosition(let value): try .noncashPosition(noncash(value))
        default: throw DomainValidationError.invalidValue("capital revision snapshot")
        }
    }
}
