import Foundation

/// A typed destination binding for immutable imported command provenance.
public struct LedgerImportedTargetBinding: Hashable, Sendable {
    public let source: LedgerEntityReference
    public let destination: LedgerEntityReference

    public init(source: LedgerEntityReference, destination: LedgerEntityReference) {
        self.source = source
        self.destination = destination
    }
}

/// Imported history is evidence. It is never part of the destination's execution journal.
public struct ImportedLedgerReceipt: Hashable, Sendable {
    public let source: LedgerCommandRecord
    public let sourceUnits: [AccountUnit]
    public let destinationResult: ScopedReference<CommandResult>
    public let targetBindings: [LedgerImportedTargetBinding]

    public init(
        source: LedgerCommandRecord, sourceUnits: [AccountUnit],
        destinationResult: ScopedReference<CommandResult>, targetBindings: [LedgerImportedTargetBinding]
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
        let scope = try LedgerBook(spaceID: sourceSpace)
        try scope.validateCommandScope(source.command)
        try scope.validateCommitted(source)
        try Self.requireHistoricalUnits(source.command, units: sourceUnits)
        self.source = source
        self.sourceUnits = sourceUnits
        self.destinationResult = destinationResult
        self.targetBindings = targetBindings
    }
}

extension ImportedLedgerReceipt {
    private static func requireHistoricalUnits(_ command: LedgerCommand, units: [AccountUnit]) throws {
        let lookup = Dictionary(uniqueKeysWithValues: units.map { ($0.id, $0) })
        func require(_ reference: ScopedReference<AccountUnit>, _ amount: Money) throws {
            guard let unit = lookup[reference.id], unit.metadata.spaceID == reference.spaceID else {
                throw DomainValidationError.missingReference("imported command unit")
            }
            guard unit.currency == amount.currency else { throw DomainValidationError.currencyMismatch }
        }
        for operation in command.operations {
            switch operation {
            case .opening(let value): try require(value.accountUnit, value.amount)
            case .event(let value):
                for movement in value.movements { try require(movement.accountUnit, movement.amount) }
            default: break
            }
        }
    }
}
