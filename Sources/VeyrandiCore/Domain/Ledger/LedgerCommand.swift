public import Foundation

public enum LedgerCommandOperation: Hashable, Sendable {
    case account(Account)
    case unit(AccountUnit)
    case opening(AccountOpening)
    case event(LedgerEvent)
    case reconciliation(Reconciliation)
    case category(Category)
    case tag(Tag)
    case place(Place)
    case rule(ClassificationRule)
    case template(EntryTemplate)
    case reorderCategories([EntityID<Category>])
    case reorderAccounts([EntityID<Account>])
    case counterparty(Counterparty)
    case budget(BudgetPlan)
    case reviewedSubscription(ReviewedSubscriptionOwner)
    case repeatingPayment(RepeatingPaymentPlan)
    case fundingTarget(FundingTarget)
    case goal(SavingsGoal)
    case debt(DebtPlan)
    case investmentAsset(InvestmentAsset)
    case investmentHolding(InvestmentHoldingPlan)
    case noncashPosition(NoncashPosition)
    case capitalSnapshot(CapitalSnapshot)
    case reviewedInvestmentOpening(ReviewedInvestmentOpening)
    case reviewedInvestmentTrade(ReviewedInvestmentTrade)
    case reviewedInvestmentReversal(ReviewedInvestmentReversal)
    case reviewedInvestmentAction(ReviewedInvestmentAction)
    case reviewedInvestmentActionReversal(ReviewedInvestmentActionReversal)
    case reviewedDebtSettlement(ReviewedDebtSettlement)
    case reviewedDebtSettlementChange(ReviewedDebtSettlementChange)
    case receivedCashAssignment(ReceivedCashAssignment)
    case reviewedFundingUse(ReviewedFundingUse)
    case reviewedPlanFundingUse(ReviewedPlanFundingUse)
    case reviewedFundingProposal(ReviewedFundingProposal)
    case reviewedFundingMove(ReviewedFundingMove)
    case reviewedGoalRelease(ReviewedGoalRelease)
    case trashEvents(Set<EntityID<LedgerEvent>>)
    case restore(EntityID<TrashGroup>)

    public var directTarget: LedgerEntityReference? {
        switch self {
        case .account(let value): .account(.init(spaceID: value.metadata.spaceID, id: value.id))
        case .unit(let value): .unit(.init(spaceID: value.metadata.spaceID, id: value.id))
        case .reconciliation(let value): .reconciliation(.init(spaceID: value.metadata.spaceID, id: value.id))
        case .opening(let value): .opening(.init(spaceID: value.metadata.spaceID, id: value.id))
        case .event(let value): .event(.init(spaceID: value.metadata.spaceID, id: value.id))
        case .category(let value): .category(.init(spaceID: value.metadata.spaceID, id: value.id))
        case .tag(let value): .tag(.init(spaceID: value.metadata.spaceID, id: value.id))
        case .place(let value): .place(.init(spaceID: value.metadata.spaceID, id: value.id))
        case .rule(let value): .rule(.init(spaceID: value.metadata.spaceID, id: value.id))
        case .template(let value): .template(.init(spaceID: value.metadata.spaceID, id: value.id))
        case .counterparty(let value): .counterparty(.init(spaceID: value.metadata.spaceID, id: value.id))
        case .reviewedSubscription(let value):
            .subscription(.init(spaceID: value.basis.spaceID, id: value.plan.subscription.id))
        case .budget(let value): .budget(.init(spaceID: value.budget.metadata.spaceID, id: value.budget.id))
        case .fundingTarget(let value): .fundingTarget(.init(spaceID: value.metadata.spaceID, id: value.id))
        case .reviewedDebtSettlement(let value): .debt(.init(spaceID: value.basis.spaceID, id: value.source.debt.id))
        case .reviewedDebtSettlementChange(let value):
            .debt(.init(spaceID: value.basis.spaceID, id: value.source.debt.id))
        case .reviewedInvestmentOpening(let value):
            .assetPosition(.init(spaceID: value.basis.spaceID, id: value.source.position.id))
        case .reviewedInvestmentTrade(let value):
            .assetPosition(.init(spaceID: value.basis.spaceID, id: value.source.position.id))
        case .reviewedInvestmentReversal(let value):
            .assetPosition(.init(spaceID: value.basis.spaceID, id: value.source.position.id))
        case .reviewedInvestmentAction(let value):
            .assetPosition(.init(spaceID: value.basis.spaceID, id: value.source.position.id))
        case .reviewedInvestmentActionReversal(let value):
            .assetPosition(.init(spaceID: value.basis.spaceID, id: value.source.position.id))
        case .investmentAsset(let value): .asset(.init(spaceID: value.asset.metadata.spaceID, id: value.asset.id))
        case .investmentHolding(let value):
            .assetPosition(.init(spaceID: value.position.metadata.spaceID, id: value.position.id))
        case .noncashPosition(let value): .noncashPosition(.init(spaceID: value.metadata.spaceID, id: value.id))
        case .capitalSnapshot(let value): .capitalSnapshot(.init(spaceID: value.metadata.spaceID, id: value.id))
        case .debt(let value): .debt(.init(spaceID: value.debt.metadata.spaceID, id: value.debt.id))
        case .goal(let value): .goal(.init(spaceID: value.metadata.spaceID, id: value.id))
        case .repeatingPayment(let value):
            .repeatingPayment(.init(spaceID: value.payment.metadata.spaceID, id: value.payment.id))
        case .receivedCashAssignment(let value):
            .fundingAllocation(.init(spaceID: value.basis.spaceID, id: value.allocation.id))
        case .reviewedFundingUse(let value):
            .fundingUse(.init(spaceID: value.basis.spaceID, id: value.use.id))
        case .reviewedPlanFundingUse(let value):
            .fundingUse(.init(spaceID: value.basis.spaceID, id: value.use.id))
        case .reviewedFundingProposal(let value):
            .fundingAllocation(.init(spaceID: value.basis.spaceID, id: value.allocations[0].id))
        case .reviewedFundingMove(let value):
            .fundingUse(.init(spaceID: value.basis.spaceID, id: value.use.id))
        case .reviewedGoalRelease(let value):
            .fundingUse(.init(spaceID: value.basis.spaceID, id: value.use.id))
        case .trashEvents, .restore, .reorderCategories, .reorderAccounts: nil
        }
    }
}

public struct LedgerAgentReceipt: Codable, Hashable, Sendable {
    public let grantID: UUID
    public let records: Data
    public let trashGroupID: UUID?

    public init(grantID: UUID, records: Data, trashGroupID: UUID?) {
        self.grantID = grantID
        self.records = records
        self.trashGroupID = trashGroupID
    }
}

public struct LedgerCommand: Hashable, Sendable {
    public let identity: CommandIdentity
    public let operations: [LedgerCommandOperation]
    public let authorDeviceID: UUID
    public let detailedHistory: Bool
    public let reason: String?
    public let agentReceipt: LedgerAgentReceipt?

    public init(
        identity: CommandIdentity, operations: [LedgerCommandOperation], authorDeviceID: UUID,
        detailedHistory: Bool = false, reason: String? = nil, agentReceipt: LedgerAgentReceipt? = nil
    ) throws {
        guard !operations.isEmpty else { throw DomainValidationError.invalidValue("empty ledger command") }
        self.identity = identity
        self.operations = operations
        self.authorDeviceID = authorDeviceID
        self.detailedHistory = detailedHistory
        self.reason = reason
        self.agentReceipt = agentReceipt
    }
}

public struct LedgerCommandRecord: Hashable, Sendable {
    public let command: LedgerCommand
    public let result: CommandResult

    public init(command: LedgerCommand, result: CommandResult) throws {
        guard command.identity == result.identity else { throw DomainValidationError.conflict }
        guard result.id.rawValue == command.identity.operationID else {
            throw DomainValidationError.invalidState("command result identity")
        }
        self.command = command
        self.result = result
    }
}

public struct LedgerTrashEntry: Hashable, Sendable {
    public let group: TrashGroup
    public let priorEvents: [LedgerEvent]

    public init(group: TrashGroup, priorEvents: [LedgerEvent]) throws {
        guard Set(priorEvents.flatMap(\.ownedReferences)) == group.members,
            Set(priorEvents.map(\.id)).count == priorEvents.count,
            priorEvents.allSatisfy({ $0.metadata.state.hasFinancialEffect })
        else { throw DomainValidationError.invalidState("trash prior effects") }
        self.group = group
        self.priorEvents = priorEvents
    }
}

public struct LedgerCommandApplication: Hashable, Sendable {
    public let book: LedgerBook
    public let result: CommandResult
    public let replayed: Bool
}

public struct LedgerExecutionState: Hashable, Sendable {
    public let purgedEventIDs: Set<EntityID<LedgerEvent>>
    public let purgedOperationIDs: Set<UUID>
    public let importedReceipts: [ImportedLedgerReceipt]
    public let journalRows: LedgerPages<LedgerCommandRecord>
    public var journal: [LedgerCommandRecord] { journalRows.array }
    public let trash: [LedgerTrashEntry]
    public let revisionRows: LedgerPages<RevisionRecord>
    public var revisions: [RevisionRecord] { revisionRows.array }

    public init(
        journal: [LedgerCommandRecord] = [], trash: [LedgerTrashEntry] = [], revisions: [RevisionRecord] = [],
        importedReceipts: [ImportedLedgerReceipt] = [], purgedEventIDs: Set<EntityID<LedgerEvent>> = [],
        purgedOperationIDs: Set<UUID> = []
    ) {
        self.purgedEventIDs = purgedEventIDs
        self.purgedOperationIDs = purgedOperationIDs
        self.importedReceipts = importedReceipts
        journalRows = LedgerPages(journal)
        self.trash = trash
        revisionRows = LedgerPages(revisions)
    }

    init(_ prior: Self, adding record: LedgerCommandRecord, revision: RevisionRecord) {
        purgedEventIDs = prior.purgedEventIDs
        purgedOperationIDs = prior.purgedOperationIDs
        importedReceipts = prior.importedReceipts
        trash = prior.trash
        journalRows = LedgerPages(prior.journalRows, writing: record, at: prior.journalRows.count)
        revisionRows = LedgerPages(prior.revisionRows, writing: revision, at: prior.revisionRows.count)
    }
}

public struct LedgerCatalog: Hashable, Sendable {
    public let categories: [Category]
    public let counterparties: [Counterparty]
    public let tags: [Tag]
    public let rules: [ClassificationRule]
    public let templates: [EntryTemplate]
    public let places: [Place]

    public init(
        categories: [Category] = [], counterparties: [Counterparty] = [], tags: [Tag] = [],
        rules: [ClassificationRule] = [], templates: [EntryTemplate] = [], places: [Place] = []
    ) {
        self.categories = categories
        self.counterparties = counterparties
        self.tags = tags
        self.rules = rules
        self.templates = templates
        self.places = places
    }
}
