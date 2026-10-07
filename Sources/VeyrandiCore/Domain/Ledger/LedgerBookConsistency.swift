/// Cross-checks between trash groups, journal results and revision records of a reconstructed read.
extension LedgerBook {
    /// Each trashed event belongs to exactly one trash group.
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

    /// A journal result is committed and names every explicit target of its command. A restore names its
    /// events through the trash entry, which the restore removes, so only the other operations count.
    func validateCommitted(_ record: LedgerCommandRecord) throws {
        guard case .committed(let committed) = record.result.outcome else {
            throw DomainValidationError.invalidState("command outcome")
        }
        guard explicitTargets(of: record.command).isSubset(of: committed) else {
            throw DomainValidationError.invalidState("command result targets")
        }
    }

    /// A revision record names an existing entity at or below its revision and one committed target of its
    /// command, and each committed target has exactly one record.
    func validateRevisionRecords() throws {
        var committed: [EntityID<CommandResult>: [LedgerEntityReference]] = [:]
        for record in journal {
            if case .committed(let targets) = record.result.outcome { committed[record.result.id] = targets }
        }
        var revisionKeys = Set<RevisionKey>()
        var commandKeys = Set<CommandTargetKey>()
        let entities = metadataIndex()
        for record in revisions {
            guard let entity = entities[record.target] else {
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

    private func explicitTargets(of command: LedgerCommand) -> Set<LedgerEntityReference> {
        var targets = Set<LedgerEntityReference>()
        for operation in command.operations {
            switch operation {
            case .account(let value): targets.insert(.account(.init(spaceID: spaceID, id: value.id)))
            case .unit(let value): targets.insert(.unit(.init(spaceID: spaceID, id: value.id)))
            case .opening(let value): targets.insert(.opening(.init(spaceID: spaceID, id: value.id)))
            case .event(let value): targets.insert(.event(.init(spaceID: spaceID, id: value.id)))
            case .category(let value): targets.insert(.category(.init(spaceID: spaceID, id: value.id)))
            case .counterparty(let value): targets.insert(.counterparty(.init(spaceID: spaceID, id: value.id)))
            case .trashEvents(let ids):
                for id in ids { targets.insert(.event(.init(spaceID: spaceID, id: id))) }
            case .restore: break
            }
        }
        return targets
    }
}

private struct RevisionKey: Hashable {
    let target: LedgerEntityReference
    let revision: Revision
}

private struct CommandTargetKey: Hashable {
    let command: EntityID<CommandResult>
    let target: LedgerEntityReference
}
