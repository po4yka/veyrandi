extension LedgerEntityReference {
    // This discriminator must cover each case of the closed typed reference representation.
    var restoreKind: Int {
        switch self {
        case .account: 0
        case .unit: 1
        case .opening: 2
        case .event: 3
        case .component: 4
        case .classification: 5
        case .draft: 6
        case .importBatch: 7
        case .attachment: 8
        case .evidence: 9
        case .movement: 10
        case .category: 11
        case .tag: 12
        case .counterparty: 13
        case .template: 14
        case .rule: 15
        case .importRow: 16
        case .reconciliation: 17
        case .refund: 18
        case .budget: 19
        case .fundingTarget: 20
        case .goal: 21
        case .fundingAllocation: 22
        case .fundingUse: 23
        case .debt: 24
        case .asset: 25
        case .assetPosition: 26
        case .subscription: 27
        case .repeatingPayment: 28
        case .noncashPosition: 29
        case .place: 30
        case .capitalSnapshot: 31
        }
    }
}
