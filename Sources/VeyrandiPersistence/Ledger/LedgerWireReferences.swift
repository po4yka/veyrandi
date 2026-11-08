import VeyrandiCore

/// Every persistent reference discriminator is a compiled domain case, never an arbitrary type name.
struct LedgerWireEntityReference: Codable {
    enum Kind: String, Codable {
        case repeatingPayment, place
        case account, unit, opening, event, component, classification, draft, importBatch, attachment, evidence,
            movement, category, tag, counterparty, template, rule, importRow, reconciliation, refund, budget,
            fundingTarget, goal, fundingAllocation, fundingUse, debt, asset, assetPosition, subscription,
            noncashPosition, capitalSnapshot
    }
    let kind: Kind
    let reference: LedgerWireReference
    // The closed persisted discriminator must bind every Core reference case exhaustively.
    // swiftlint:disable:next cyclomatic_complexity
    init(_ value: LedgerEntityReference) {
        switch value {
        case .account(let ref): kind = .account; reference = .init(ref)
        case .unit(let ref): kind = .unit; reference = .init(ref)
        case .opening(let ref): kind = .opening; reference = .init(ref)
        case .event(let ref): kind = .event; reference = .init(ref)
        case .component(let ref): kind = .component; reference = .init(ref)
        case .classification(let ref): kind = .classification; reference = .init(ref)
        case .draft(let ref): kind = .draft; reference = .init(ref)
        case .importBatch(let ref): kind = .importBatch; reference = .init(ref)
        case .attachment(let ref): kind = .attachment; reference = .init(ref)
        case .evidence(let ref): kind = .evidence; reference = .init(ref)
        case .movement(let ref): kind = .movement; reference = .init(ref)
        case .category(let ref): kind = .category; reference = .init(ref)
        case .tag(let ref): kind = .tag; reference = .init(ref)
        case .place(let ref): kind = .place; reference = .init(ref)
        case .counterparty(let ref): kind = .counterparty; reference = .init(ref)
        case .template(let ref): kind = .template; reference = .init(ref)
        case .rule(let ref): kind = .rule; reference = .init(ref)
        case .importRow(let ref): kind = .importRow; reference = .init(ref)
        case .reconciliation(let ref): kind = .reconciliation; reference = .init(ref)
        case .refund(let ref): kind = .refund; reference = .init(ref)
        case .subscription(let ref): kind = .subscription; reference = .init(ref)
        case .budget(let ref): kind = .budget; reference = .init(ref)
        case .fundingTarget(let ref): kind = .fundingTarget; reference = .init(ref)
        case .asset(let ref): kind = .asset; reference = .init(ref)
        case .assetPosition(let ref): kind = .assetPosition; reference = .init(ref)
        case .noncashPosition(let ref): kind = .noncashPosition; reference = .init(ref)
        case .capitalSnapshot(let ref): kind = .capitalSnapshot; reference = .init(ref)
        case .debt(let ref): kind = .debt; reference = .init(ref)
        case .goal(let ref): kind = .goal; reference = .init(ref)
        case .repeatingPayment(let ref): kind = .repeatingPayment; reference = .init(ref)
        case .fundingAllocation(let ref): kind = .fundingAllocation; reference = .init(ref)
        case .fundingUse(let ref): kind = .fundingUse; reference = .init(ref)
        }
    }
    // Exhaustive reconstruction prevents untyped or silently substituted reference targets.
    // swiftlint:disable:next cyclomatic_complexity
    func value() -> LedgerEntityReference {
        switch kind {
        case .account: .account(reference.value())
        case .unit: .unit(reference.value())
        case .opening: .opening(reference.value())
        case .event: .event(reference.value())
        case .component: .component(reference.value())
        case .classification: .classification(reference.value())
        case .draft: .draft(reference.value())
        case .importBatch: .importBatch(reference.value())
        case .attachment: .attachment(reference.value())
        case .evidence: .evidence(reference.value())
        case .movement: .movement(reference.value())
        case .category: .category(reference.value())
        case .tag: .tag(reference.value())
        case .place: .place(reference.value())
        case .counterparty: .counterparty(reference.value())
        case .template: .template(reference.value())
        case .rule: .rule(reference.value())
        case .importRow: .importRow(reference.value())
        case .reconciliation: .reconciliation(reference.value())
        case .refund: .refund(reference.value())
        case .subscription: .subscription(reference.value())
        case .budget: .budget(reference.value())
        case .fundingTarget: .fundingTarget(reference.value())
        case .asset: .asset(reference.value())
        case .assetPosition: .assetPosition(reference.value())
        case .noncashPosition: .noncashPosition(reference.value())
        case .capitalSnapshot: .capitalSnapshot(reference.value())
        case .debt: .debt(reference.value())
        case .goal: .goal(reference.value())
        case .fundingAllocation: .fundingAllocation(reference.value())
        case .fundingUse: .fundingUse(reference.value())
        case .repeatingPayment: .repeatingPayment(reference.value())
        }
    }
}
