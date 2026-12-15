extension LedgerRestoreMapper {
    func receipt(_ value: LedgerCommandRecord, sourceUnits: [AccountUnit]) throws -> ImportedLedgerReceipt {
        guard case .committed(let targets) = value.result.outcome else {
            throw DomainValidationError.invalidState("restore command outcome")
        }
        return try .init(
            source: value, sourceUnits: sourceUnits,
            destinationResult: reference(.init(spaceID: source, id: value.result.id)),
            targetBindings: targets.map { .init(source: $0, destination: try entity($0)) })
    }
    func importedReceipt(_ value: ImportedLedgerReceipt) throws -> ImportedLedgerReceipt {
        try .init(
            source: value.source, sourceUnits: value.sourceUnits, destinationResult: reference(value.destinationResult),
            targetBindings: value.targetBindings.map {
                .init(source: $0.source, destination: try entity($0.destination))
            })
    }
    func trash(_ value: LedgerTrashEntry) throws -> LedgerTrashEntry {
        try .init(
            group: .init(
                id: id(value.group.id), metadata: metadata(value.group.metadata),
                members: Set(value.group.members.map(entity)), removedAt: value.group.removedAt,
                removalCommand: reference(value.group.removalCommand)),
            priorEvents: value.priorEvents.map(event), snapshots: value.snapshots.map(capitalSnapshotRecord))
    }
    func revision(_ value: RevisionRecord) throws -> RevisionRecord {
        let detail = try value.detailedChange.map { detail in
            try DetailedRevisionChange(
                before: snapshot(detail.before), after: snapshot(detail.after), reason: detail.reason)
        }
        return try .init(
            target: entity(value.target), revision: value.revision, command: reference(value.command),
            authorDeviceID: value.authorDeviceID, detailedChange: detail)
    }
    func snapshot(_ value: LedgerRevisionSnapshot) throws -> LedgerRevisionSnapshot {
        switch value {
        case .subscription, .budget, .fundingTarget, .goal, .fundingAllocation: try planningSnapshot(value)
        case .investmentAsset, .investmentHolding, .debt, .noncashPosition, .capitalSnapshot: try capitalSnapshot(value)
        case .event(let value, let dates): try .event(content(value), dates)
        case .opening, .account, .counterparty: value
        case .unit(let account, let currency): try .unit(account: reference(account), currency: currency)
        case .category(let name, let parent, let applicability, let icon, let color):
            try .category(
                name: name, parent: parent.map(reference), applicability: applicability, icon: icon, color: color)
        case .classification(let money, let category):
            try .classification(amount: money, category: category.map(reference))
        }
    }
    private func planningSnapshot(_ value: LedgerRevisionSnapshot) throws -> LedgerRevisionSnapshot {
        switch value {
        case .subscription(let value): try .subscription(subscriptionPlan(value))
        case .budget(let value): try .budget(plan(value))
        case .fundingTarget(let value): try .fundingTarget(target(value))
        case .goal(let value): try .goal(goal(value))
        case .fundingAllocation(let value): try .fundingAllocation(allocation(value))
        default: throw DomainValidationError.invalidValue("planning snapshot kind")
        }
    }
}
