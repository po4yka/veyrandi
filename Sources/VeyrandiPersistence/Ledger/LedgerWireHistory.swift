import Foundation
import VeyrandiCore

struct LedgerWireJournal: Codable {
    let command: LedgerWireCommand
    let resultID: UUID
    let metadata: LedgerWireMetadata
    let identity: LedgerWireIdentity
    let targets: [LedgerWireEntityReference]
    init(_ value: LedgerCommandRecord) throws {
        guard case .committed(let references) = value.result.outcome else {
            throw LedgerPersistenceError.invalidArchive
        }
        command = .init(value.command); resultID = value.result.id.rawValue
        metadata = .init(value.result.metadata); identity = .init(value.result.identity)
        targets = references.map(LedgerWireEntityReference.init)
    }
    func value(units: [UUID: AccountUnit]) throws -> LedgerCommandRecord {
        try .init(
            command: command.value(units: units),
            result: .init(
                id: .init(resultID),
                metadata: metadata.value(), identity: identity.value(), outcome: .committed(targets.map { $0.value() }))
        )
    }
}

struct LedgerWireTrash: Codable {
    let id: UUID
    let metadata: LedgerWireMetadata
    let members: [LedgerWireEntityReference]
    let removed: Date
    let command: LedgerWireReference
    let prior: [LedgerWireEvent]
    let snapshots: [LedgerWireCapitalSnapshot]
    init(_ value: LedgerTrashEntry) {
        id = value.group.id.rawValue; metadata = .init(value.group.metadata)
        members = value.group.members.map(LedgerWireEntityReference.init)
        removed = value.group.removedAt; command = .init(value.group.removalCommand)
        prior = value.priorEvents.map(LedgerWireEvent.init)
        snapshots = value.snapshots.map(LedgerWireCapitalSnapshot.init)
    }
    func value(units: [UUID: AccountUnit]) throws -> LedgerTrashEntry {
        let references = members.map { $0.value() }
        guard Set(references).count == references.count else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            group: .init(
                id: .init(id), metadata: metadata.value(), members: Set(references),
                removedAt: removed, removalCommand: command.value()),
            priorEvents: prior.map { try $0.value(units: units) }, snapshots: snapshots.map { try $0.value() })
    }
}

enum LedgerWireRevisionSnapshot: Codable {
    case debt(LedgerWireDebtPlan)
    case investmentAsset(LedgerWireInvestmentAsset), investmentHolding(LedgerWireInvestmentHolding)
    case noncashPosition(LedgerWireNoncashPosition)
    case capitalSnapshot(LedgerWireCapitalSnapshot)
    case subscription(LedgerWireSubscription)
    case budget(LedgerWireBudget)
    case fundingAllocation(LedgerWireFundingAllocation)
    case fundingTarget(LedgerWireFundingTarget), goal(LedgerWireGoal)
    case event(LedgerWireContent, LedgerWireDates)
    case opening(LedgerWireMoney, LedgerWireDay)
    case account(String, String, Bool, Bool, LedgerWireDay?)
    case unit(LedgerWireReference, String)
    case category(String, LedgerWireReference?, String, String, String)
    case counterparty(String, [String])
    case classification(LedgerWireMoney, LedgerWireReference?)
    // swiftlint:disable:next cyclomatic_complexity
    init(_ value: LedgerRevisionSnapshot) {
        switch value {
        case .subscription(let value): self = .subscription(.init(value))
        case .budget(let value): self = .budget(.init(value))
        case .fundingTarget(let value): self = .fundingTarget(.init(value))
        case .investmentAsset(let value): self = .investmentAsset(.init(value))
        case .investmentHolding(let value): self = .investmentHolding(.init(value))
        case .noncashPosition(let value): self = .noncashPosition(.init(value))
        case .capitalSnapshot(let value): self = .capitalSnapshot(.init(value))
        case .debt(let value): self = .debt(.init(value))
        case .goal(let value): self = .goal(.init(value))
        case .fundingAllocation(let value): self = .fundingAllocation(.init(value))
        case .event(let content, let dates): self = .event(.init(content), .init(dates))
        case .opening(let money, let day): self = .opening(.init(money), .init(day))
        case .account(let name, let type, let inclusion, let expiry):
            self = .account(
                name, type.rawValue, inclusion.liquidFunding, inclusion.inTotals, expiry.map(LedgerWireDay.init))
        case .unit(let account, let currency): self = .unit(.init(account), currency.code)
        case .category(let name, let parent, let applicability, let icon, let color):
            self = .category(
                name, parent.map(LedgerWireReference.init), applicability.rawValue, icon.rawValue, color.rawValue)
        case .counterparty(let name, let roles):
            self = .counterparty(name, roles.map(\.rawValue).sorted())
        case .classification(let money, let category):
            self = .classification(.init(money), category.map(LedgerWireReference.init))
        }
    }
    // swiftlint:disable:next cyclomatic_complexity
    func value(units: [UUID: AccountUnit], space: SpaceID) throws -> LedgerRevisionSnapshot {
        switch self {
        case .subscription(let value): return try .subscription(value.value())
        case .budget(let value): return try .budget(value.value())
        case .fundingTarget(let value): return try .fundingTarget(value.value())
        case .investmentAsset(let value): return try .investmentAsset(value.value())
        case .investmentHolding(let value): return try .investmentHolding(value.value())
        case .noncashPosition(let value): return try .noncashPosition(value.value())
        case .capitalSnapshot(let value): return try .capitalSnapshot(value.value())
        case .debt(let value): return try .debt(value.value())
        case .goal(let value): return try .goal(value.value())
        case .fundingAllocation(let value): return try .fundingAllocation(value.value())
        case .event(let content, let dates):
            return try .event(content.value(units: units), dates.value())
        case .opening(let money, let day):
            let amount = try money.value()
            try amount.requireEntryPrecision()
            return try .opening(amount, day.value())
        case .account(let name, let type, let liquid, let inTotals, let expiry):
            guard let kind = AccountType(rawValue: type) else { throw LedgerPersistenceError.invalidArchive }
            let record = try Account(
                metadata: RecordMetadata(spaceID: space, createdAt: .distantPast), name: name, type: kind,
                inclusion: .init(liquidFunding: liquid, inTotals: inTotals), expiry: expiry?.value())
            return .account(
                name: record.name, type: record.type, inclusion: record.inclusion, expiry: record.expiry)
        case .unit(let account, let currency):
            let record = try AccountUnit(
                metadata: RecordMetadata(spaceID: space, createdAt: .distantPast), account: account.value(),
                currency: Currency(code: currency))
            return .unit(account: record.account, currency: record.currency)
        case .category(let name, let parent, let applicability, let icon, let color):
            guard let kind = CategoryApplicability(rawValue: applicability),
                let icon = CategoryIcon(rawValue: icon), let color = CategoryColor(rawValue: color)
            else { throw LedgerPersistenceError.invalidArchive }
            let record = try VeyrandiCore.Category(
                metadata: RecordMetadata(spaceID: space, createdAt: .distantPast), name: name, parent: parent?.value(),
                applicability: kind,
                icon: icon, color: color)
            return .category(
                name: record.name, parent: record.parent, applicability: record.applicability, icon: record.icon,
                color: record.color)
        case .counterparty(let name, let roles):
            return try decodedCounterparty(name: name, roles: roles, space: space)
        case .classification(let money, let category):
            return try decodedClassification(money: money, category: category, space: space)
        }
    }
    private func decodedClassification(
        money: LedgerWireMoney, category: LedgerWireReference?, space: SpaceID
    ) throws -> LedgerRevisionSnapshot {
        if let category {
            let reference: ScopedReference<VeyrandiCore.Category> = category.value()
            try reference.require(spaceID: space)
        }
        let amount = try money.value(); try amount.requirePositive(); try amount.requireEntryPrecision()
        return .classification(amount: amount, category: category?.value())
    }
    private func decodedCounterparty(name: String, roles: [String], space: SpaceID) throws -> LedgerRevisionSnapshot {
        let kinds = try roles.map { value -> CounterpartyRole in
            guard let kind = CounterpartyRole(rawValue: value) else { throw LedgerPersistenceError.invalidArchive }
            return kind
        }
        guard Set(kinds).count == kinds.count else { throw LedgerPersistenceError.invalidArchive }
        let record = try Counterparty(
            metadata: RecordMetadata(spaceID: space, createdAt: .distantPast), name: name, roles: Set(kinds))
        return .counterparty(name: record.name, roles: record.roles)
    }

}

struct LedgerWireRevision: Codable {
    struct Detail: Codable {
        let before: LedgerWireRevisionSnapshot
        let after: LedgerWireRevisionSnapshot
        let reason: String?
        init(_ value: DetailedRevisionChange) {
            before = .init(value.before); after = .init(value.after); reason = value.reason
        }
        func value(units: [UUID: AccountUnit], space: SpaceID) throws -> DetailedRevisionChange {
            try .init(
                before: before.value(units: units, space: space), after: after.value(units: units, space: space),
                reason: reason)
        }
    }
    let target: LedgerWireEntityReference
    let revision: UInt64
    let command: LedgerWireReference
    let device: UUID
    let detail: Detail?
    init(_ value: RevisionRecord) {
        target = .init(value.target); revision = value.revision.rawValue; command = .init(value.command)
        device = value.authorDeviceID; detail = value.detailedChange.map(Detail.init)
    }
    func value(units: [UUID: AccountUnit]) throws -> RevisionRecord {
        let reference = target.value()
        return try .init(
            target: reference, revision: .init(revision), command: command.value(), authorDeviceID: device,
            detailedChange: detail?.value(units: units, space: reference.spaceID))
    }
}
