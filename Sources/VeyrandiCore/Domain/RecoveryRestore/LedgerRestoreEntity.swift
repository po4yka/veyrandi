extension LedgerRestoreMapper {
    // The compiler requires this mapping to cover every case of the closed typed reference enum.
    // swiftlint:disable:next cyclomatic_complexity
    func entity(_ value: LedgerEntityReference) throws -> LedgerEntityReference {
        switch value {
        case .account(let value): try .account(reference(value))
        case .unit(let value): try .unit(reference(value))
        case .opening(let value): try .opening(reference(value))
        case .event(let value): try .event(reference(value))
        case .component(let value): try .component(reference(value))
        case .classification(let value): try .classification(reference(value))
        case .draft(let value): try .draft(reference(value))
        case .importBatch(let value): try .importBatch(reference(value))
        case .attachment(let value): try .attachment(reference(value))
        case .evidence(let value): try .evidence(reference(value))
        case .movement(let value): try .movement(reference(value))
        case .category(let value): try .category(reference(value))
        case .tag(let value): try .tag(reference(value))
        case .place(let value): try .place(reference(value))
        case .counterparty(let value): try .counterparty(reference(value))
        case .template(let value): try .template(reference(value))
        case .rule(let value): try .rule(reference(value))
        case .importRow(let value): try .importRow(reference(value))
        case .reconciliation(let value): try .reconciliation(reference(value))
        case .refund(let value): try .refund(reference(value))
        case .subscription(let value): try .subscription(reference(value))
        case .budget(let value): try .budget(reference(value))
        case .fundingTarget(let value): try .fundingTarget(reference(value))
        case .asset(let value): try .asset(reference(value))
        case .assetPosition(let value): try .assetPosition(reference(value))
        case .noncashPosition(let value): try .noncashPosition(reference(value))
        case .capitalSnapshot(let value): try .capitalSnapshot(reference(value))
        case .debt(let value): try .debt(reference(value))
        case .goal(let value): try .goal(reference(value))
        case .repeatingPayment(let value): try .repeatingPayment(reference(value))
        case .fundingAllocation(let value): try .fundingAllocation(reference(value))
        case .fundingUse(let value): try .fundingUse(reference(value))
        }
    }
}
