import Foundation

public enum LedgerCommandOperation: Hashable, Sendable {
    case account(Account)
    case unit(AccountUnit)
    case opening(AccountOpening)
    case event(LedgerEvent)
    case category(Category)
    case counterparty(Counterparty)
    case trashEvents(Set<EntityID<LedgerEvent>>)
    case restore(EntityID<TrashGroup>)
}

public struct LedgerCommand: Hashable, Sendable {
    public let identity: CommandIdentity
    public let operations: [LedgerCommandOperation]
    public let authorDeviceID: UUID
    public let detailedHistory: Bool
    public let reason: String?

    public init(
        identity: CommandIdentity, operations: [LedgerCommandOperation], authorDeviceID: UUID,
        detailedHistory: Bool = false, reason: String? = nil
    ) throws {
        guard !operations.isEmpty else { throw DomainValidationError.invalidValue("empty ledger command") }
        self.identity = identity
        self.operations = operations
        self.authorDeviceID = authorDeviceID
        self.detailedHistory = detailedHistory
        self.reason = reason
    }
}

public struct LedgerCommandRecord: Hashable, Sendable {
    public let command: LedgerCommand
    public let result: CommandResult
}

public struct LedgerTrashEntry: Hashable, Sendable {
    public let group: TrashGroup
    public let priorEvents: [LedgerEvent]
}

public struct LedgerCommandApplication: Hashable, Sendable {
    public let book: LedgerBook
    public let result: CommandResult
    public let replayed: Bool
}

public struct LedgerExecutionState: Hashable, Sendable {
    public let journal: [LedgerCommandRecord]
    public let trash: [LedgerTrashEntry]
    public let revisions: [RevisionRecord]

    public init(journal: [LedgerCommandRecord] = [], trash: [LedgerTrashEntry] = [], revisions: [RevisionRecord] = []) {
        self.journal = journal
        self.trash = trash
        self.revisions = revisions
    }
}

public struct LedgerCatalog: Hashable, Sendable {
    public let categories: [Category]
    public let counterparties: [Counterparty]

    public init(categories: [Category] = [], counterparties: [Counterparty] = []) {
        self.categories = categories
        self.counterparties = counterparties
    }
}
