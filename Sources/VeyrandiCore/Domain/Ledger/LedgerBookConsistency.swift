extension LedgerBook {
    func validateTrashCoverage() throws {
        var groupCounts: [LedgerEntityReference: Int] = [:]
        for entry in trash {
            for member in entry.group.members { groupCounts[member, default: 0] += 1 }
        }
        for event in events where !event.metadata.state.hasFinancialEffect {
            let reference = LedgerEntityReference.event(.init(spaceID: spaceID, id: event.id))
            let groups = groupCounts[reference, default: 0]
            guard groups > 0 else { throw DomainValidationError.invalidState("trashed event without group") }
            guard groups == 1 else { throw DomainValidationError.duplicateIdentity }
        }
    }

    func validateRevisionRecords() throws {
        var committed: [EntityID<CommandReceipt>: Set<LedgerEntityReference>] = [:]
        for record in journal {
            if case .committed(let targets) = record.result.outcome { committed[record.result.id] = Set(targets) }
        }
        for receipt in execution.importedReceipts {
            committed[receipt.destinationResult.id] = Set(receipt.targetBindings.map(\.destination))
        }
        var revisionKeys = Set<RevisionKey>()
        var commandKeys = Set<CommandTargetKey>()
        for record in revisions {
            guard let entity = metadata(for: record.target) else {
                throw DomainValidationError.missingReference("revision entity")
            }
            guard record.revision <= entity.revision else {
                throw DomainValidationError.invalidState("revision above entity")
            }
            guard committed[record.command.id]?.contains(record.target) == true else {
                throw DomainValidationError.invalidState("revision target")
            }
            guard revisionKeys.insert(.init(target: record.target, revision: record.revision)).inserted,
                commandKeys.insert(.init(command: record.command.id, target: record.target)).inserted
            else { throw DomainValidationError.duplicateIdentity }
        }
        for (command, targets) in committed {
            for target in targets where !commandKeys.contains(.init(command: command, target: target)) {
                throw DomainValidationError.missingReference("revision record")
            }
        }
    }

}

private struct RevisionKey: Hashable {
    let target: LedgerEntityReference
    let revision: Revision
}

private struct CommandTargetKey: Hashable {
    let command: EntityID<CommandReceipt>
    let target: LedgerEntityReference
}
