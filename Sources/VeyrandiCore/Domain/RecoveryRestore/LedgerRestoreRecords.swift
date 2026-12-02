extension LedgerRestoreMapper {
    func account(_ value: Account) throws -> Account {
        try .init(
            id: id(value.id), metadata: metadata(value.metadata), name: value.name,
            type: value.type, inclusion: value.inclusion, expiry: value.expiry)
    }
    func unit(_ value: AccountUnit) throws -> AccountUnit {
        let result = try AccountUnit(
            id: id(value.id), metadata: metadata(value.metadata), account: reference(value.account),
            currency: value.currency)
        units[value.id] = result
        return result
    }
    func opening(_ value: AccountOpening) throws -> AccountOpening {
        guard let unit = units[value.accountUnit.id] else {
            throw DomainValidationError.missingReference("restore opening unit")
        }
        return try .init(
            id: id(value.id), metadata: metadata(value.metadata), unit: unit, amount: value.amount, date: value.date)
    }
    func reconciliation(_ value: Reconciliation) throws -> Reconciliation {
        guard let unit = units[value.accountUnit.id] else {
            throw DomainValidationError.missingReference("restore reconciliation unit")
        }
        return try .init(
            id: id(value.id), metadata: metadata(value.metadata),
            basis: .init(
                unit: unit, cutoff: value.cutoff, statement: value.statement, ledger: value.ledger,
                ledgerGeneration: value.basis.ledgerGeneration), adjustment: value.adjustment.map(reference))
    }
    func category(_ value: Category) throws -> Category {
        try .init(
            id: id(value.id), metadata: metadata(value.metadata), name: value.name,
            parent: value.parent.map(reference), applicability: value.applicability, icon: value.icon,
            color: value.color)
    }
    func counterparty(_ value: Counterparty) throws -> Counterparty {
        try .init(id: id(value.id), metadata: metadata(value.metadata), name: value.name, roles: value.roles)
    }
    func event(_ value: LedgerEvent) throws -> LedgerEvent {
        try .init(
            id: id(value.id), metadata: metadata(value.metadata), dates: value.dates, content: content(value.content),
            bankImportRow: value.bankImportRow, origin: value.origin)
    }
    func content(_ value: LedgerEventContent) throws -> LedgerEventContent {
        try .init(
            components: value.components.map(component), movements: value.movements.map(movement),
            classifications: value.classifications.map(classification), tagLinks: value.tagLinks.map(tagLink),
            annotations: annotations(value.annotations))
    }
    private func component(_ value: EventComponent) throws -> EventComponent {
        try .init(
            id: id(value.id), metadata: metadata(value.metadata), purpose: value.purpose, amount: value.amount,
            counterparty: value.counterparty.map(reference))
    }
    private func movement(_ value: AccountMovement) throws -> AccountMovement {
        guard let unit = units[value.accountUnit.id] else {
            throw DomainValidationError.missingReference("restore movement unit")
        }
        return try .init(
            id: id(value.id), metadata: metadata(value.metadata), component: reference(value.component),
            unit: unit, amount: value.amount)
    }
    private func classification(_ value: ClassificationSplit) throws -> ClassificationSplit {
        try .init(
            id: id(value.id), metadata: metadata(value.metadata), component: reference(value.component),
            amount: value.amount, category: value.category.map(reference), note: value.note)
    }
    private func annotations(_ value: LedgerEventAnnotations) throws -> LedgerEventAnnotations {
        let topology: TransferTopology
        switch value.transferTopology {
        case .local: topology = .local
        case .bilateralSide(let correlation, let direction):
            topology = .bilateralSide(correlation: id(correlation), direction: direction)
        }
        return try .init(
            note: value.note, conversionRates: value.conversionRates.map(rate), transferTopology: topology,
            excludedFromReports: value.excludedFromReports, place: value.place.map(reference),
            settles: value.settles.map(reference), refundLinks: value.refundLinks.map(refundLink))
    }

    private func refundLink(_ value: RefundLink) throws -> RefundLink {
        let coverage = try value.allocation.coverageBasis.map {
            try RefundCoverageBasis(purchaseMoney: $0.purchaseMoney, conversionBasis: $0.conversionBasis.map(rate))
        }
        return try .init(
            id: id(value.id), metadata: metadata(value.metadata),
            allocation: .init(
                refund: reference(value.refund), purchase: value.purchase.map(reference),
                amount: value.amount, coverageBasis: coverage), received: value.amount)
    }
}
