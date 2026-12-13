public struct LedgerImportedTargetBinding: Hashable, Sendable {
    public let source: LedgerEntityReference
    public let destination: LedgerEntityReference

    public init(source: LedgerEntityReference, destination: LedgerEntityReference) {
        self.source = source
        self.destination = destination
    }
}

public struct ImportedLedgerReceipt: Hashable, Sendable {
    public let source: LedgerCommandRecord
    public let sourceUnits: [AccountUnit]
    public let destinationResult: ScopedReference<CommandReceipt>
    public let targetBindings: [LedgerImportedTargetBinding]

    public init(
        source: LedgerCommandRecord, sourceUnits: [AccountUnit],
        destinationResult: ScopedReference<CommandReceipt>, targetBindings: [LedgerImportedTargetBinding]
    ) throws {
        let sourceSpace = source.result.metadata.spaceID
        guard destinationResult.spaceID != sourceSpace else { throw DomainValidationError.scopeMismatch }
        guard destinationResult.id != source.result.id else { throw DomainValidationError.duplicateIdentity }
        guard case .committed(let targets) = source.result.outcome,
            Set(targetBindings.map(\.source)) == Set(targets),
            targetBindings.count == targets.count,
            Set(targetBindings.map(\.destination)).count == targets.count
        else { throw DomainValidationError.invalidState("imported receipt target bindings") }
        for binding in targetBindings {
            try binding.source.requireLedgerSpace(sourceSpace)
            try binding.destination.requireLedgerSpace(destinationResult.spaceID)
            guard binding.source.restoreKind == binding.destination.restoreKind else {
                throw DomainValidationError.invalidValue("imported receipt target kind")
            }
        }
        guard Set(sourceUnits.map(\.id)).count == sourceUnits.count else {
            throw DomainValidationError.duplicateIdentity
        }
        for unit in sourceUnits { try unit.metadata.require(spaceID: sourceSpace) }
        let scope = LedgerCommandScope(spaceID: sourceSpace)
        try scope.validateCommandScope(source.command)
        try scope.validateCommitted(source)
        self.source = source
        self.sourceUnits = try Self.historicalUnits(source.command, from: sourceUnits)
        self.destinationResult = destinationResult
        self.targetBindings = targetBindings
    }
}

extension ImportedLedgerReceipt {
    private static func historicalUnits(
        _ command: LedgerCommand, from units: [AccountUnit]
    ) throws -> [AccountUnit] {
        let lookup = Dictionary(uniqueKeysWithValues: units.map { ($0.id, $0) })
        var used: Set<EntityID<AccountUnit>> = []
        func require(_ reference: ScopedReference<AccountUnit>, _ amount: Money) throws {
            guard let unit = lookup[reference.id], unit.metadata.spaceID == reference.spaceID else {
                throw DomainValidationError.missingReference("imported command unit")
            }
            guard unit.currency == amount.currency else { throw DomainValidationError.currencyMismatch }
            used.insert(unit.id)
        }
        for operation in command.operations {
            switch operation {
            case .reconciliation(let value): try require(value.accountUnit, value.statement)
            case .opening(let value): try require(value.accountUnit, value.amount)
            case .event(let value):
                for movement in value.movements { try require(movement.accountUnit, movement.amount) }
            default:
                for movement in reviewedEvents(operation).flatMap(\.movements) { used.insert(movement.accountUnit.id) }
            }
        }
        return units.filter { used.contains($0.id) }
    }

    private static func reviewedEvents(_ operation: LedgerCommandOperation) -> [LedgerEvent] {
        switch operation {
        case .reviewedInvestmentTrade(let value): [value.event]
        case .reviewedInvestmentAction(let value): [value.event].compactMap { $0 }
        case .reviewedDebtSettlement(let value): [value.event]
        default: []
        }
    }
}
