import Foundation
import VeyrandiCore

struct LedgerWireIdentity: Codable {
    struct Expected: Codable {
        let target: LedgerWireEntityReference
        let revision: UInt64
        init(_ value: ExpectedLedgerRevision) { target = .init(value.target); revision = value.revision.rawValue }
        func value() -> ExpectedLedgerRevision { .init(target: target.value(), revision: .init(revision)) }
    }
    let operation: UUID
    let digest: String
    let expected: [Expected]
    init(_ value: CommandIdentity) {
        operation = value.operationID; digest = value.payloadDigest
        expected = value.expectedRevisions.map(Expected.init)
    }
    func value() throws -> CommandIdentity {
        try .init(operationID: operation, payloadDigest: digest, expectedRevisions: expected.map { $0.value() })
    }
}

enum LedgerWireOperation: Codable {
    case account(LedgerWireAccount), unit(LedgerWireUnit), opening(LedgerWireOpening), event(LedgerWireEvent)
    case tag(LedgerWireTag), place(LedgerWirePlace), reorderCategories([UUID]), reorderAccounts([UUID])
    case rule(LedgerWireRule)
    case template(LedgerWireTemplate)
    case category(LedgerWireCategory), counterparty(LedgerWireCounterparty)
    case debt(LedgerWireDebtPlan)
    case investmentAsset(LedgerWireInvestmentAsset), investmentHolding(LedgerWireInvestmentHolding)
    case reviewedInvestmentOpening(LedgerWireReviewedInvestmentOpening)
    case reconciliation(LedgerWireReconciliation)
    case reviewedInvestmentTrade(LedgerWireReviewedInvestmentTrade)
    case reviewedInvestmentReversal(LedgerWireReviewedInvestmentReversal)
    case reviewedInvestmentAction(LedgerWireReviewedInvestmentAction)
    case reviewedInvestmentActionReversal(LedgerWireReviewedActionReversal)
    case noncashPosition(LedgerWireNoncashPosition)
    case capitalSnapshot(LedgerWireCapitalSnapshot)
    case reviewedDebtSettlement(LedgerWireReviewedDebtSettlement)
    case reviewedDebtSettlementChange(LedgerWireReviewedDebtSettlementChange)
    case reviewedSubscription(LedgerWireReviewedSubscription)
    case repeatingPayment(LedgerWireRepeatingPayment)
    case budget(LedgerWireBudget)
    case receivedCashAssignment(LedgerWireReceivedAssignment)
    case reviewedFundingUse(LedgerWireReviewedUse)
    case reviewedPlanFundingUse(LedgerWireReviewedPlanUse)
    case reviewedFundingProposal(LedgerWireReviewedProposal)
    case reviewedFundingMove(LedgerWireReviewedMove)
    case reviewedGoalRelease(LedgerWireReviewedGoalRelease)
    case fundingTarget(LedgerWireFundingTarget), goal(LedgerWireGoal)
    case trashEvents([UUID], snapshots: [UUID]), restore(UUID)
    // swiftlint:disable:next cyclomatic_complexity
    init(_ value: LedgerCommandOperation) {
        switch value {
        case .account(let record): self = .account(.init(record))
        case .unit(let record): self = .unit(.init(record))
        case .reconciliation(let record): self = .reconciliation(.init(record))
        case .opening(let record): self = .opening(.init(record))
        case .event(let record): self = .event(.init(record))
        case .category(let record): self = .category(.init(record))
        case .tag(let record): self = .tag(.init(record))
        case .place(let record): self = .place(.init(record))
        case .rule(let record): self = .rule(.init(record))
        case .template(let record): self = .template(.init(record))
        case .reorderCategories(let ids): self = .reorderCategories(ids.map(\.rawValue))
        case .reorderAccounts(let ids): self = .reorderAccounts(ids.map(\.rawValue))
        case .counterparty(let record): self = .counterparty(.init(record))
        case .reviewedInvestmentOpening(let record): self = .reviewedInvestmentOpening(.init(record))
        case .reviewedInvestmentTrade(let record): self = .reviewedInvestmentTrade(.init(record))
        case .reviewedInvestmentReversal(let record): self = .reviewedInvestmentReversal(.init(record))
        case .reviewedInvestmentAction(let record): self = .reviewedInvestmentAction(.init(record))
        case .reviewedInvestmentActionReversal(let record): self = .reviewedInvestmentActionReversal(.init(record))
        case .noncashPosition(let record): self = .noncashPosition(.init(record))
        case .capitalSnapshot(let record): self = .capitalSnapshot(.init(record))
        case .reviewedDebtSettlement(let record): self = .reviewedDebtSettlement(.init(record))
        case .reviewedDebtSettlementChange(let record): self = .reviewedDebtSettlementChange(.init(record))
        case .investmentAsset(let record): self = .investmentAsset(.init(record))
        case .investmentHolding(let record): self = .investmentHolding(.init(record))
        case .debt(let record): self = .debt(.init(record))
        case .reviewedSubscription(let record): self = .reviewedSubscription(.init(record))
        case .repeatingPayment(let record): self = .repeatingPayment(.init(record))
        case .budget(let record): self = .budget(.init(record))
        case .fundingTarget(let record): self = .fundingTarget(.init(record))
        case .goal(let record): self = .goal(.init(record))
        case .receivedCashAssignment(let record): self = .receivedCashAssignment(.init(record))
        case .reviewedFundingUse(let record): self = .reviewedFundingUse(.init(record))
        case .reviewedPlanFundingUse(let record): self = .reviewedPlanFundingUse(.init(record))
        case .reviewedFundingProposal(let record): self = .reviewedFundingProposal(.init(record))
        case .reviewedFundingMove(let record): self = .reviewedFundingMove(.init(record))
        case .reviewedGoalRelease(let record): self = .reviewedGoalRelease(.init(record))
        case .trashEvents(let ids, let snapshots):
            self = .trashEvents(
                ids.map(\.rawValue).sorted { $0.uuidString < $1.uuidString },
                snapshots: snapshots.map(\.rawValue).sorted { $0.uuidString < $1.uuidString })
        case .restore(let id): self = .restore(id.rawValue)
        }
    }
    // swiftlint:disable:next cyclomatic_complexity
    func value(units: [UUID: AccountUnit]) throws -> LedgerCommandOperation {
        switch self {
        case .account(let record): return try .account(record.value())
        case .unit(let record): return try .unit(record.value())
        case .reconciliation(let record): return try .reconciliation(record.value(units: units))
        case .opening(let record): return try .opening(record.value(units: units))
        case .event(let record): return try .event(record.value(units: units))
        case .category(let record): return try .category(record.value())
        case .tag(let record): return try .tag(record.value())
        case .place(let record): return try .place(record.value())
        case .rule(let record): return try .rule(record.value())
        case .template(let record): return try .template(record.value())
        case .reorderCategories(let ids): return .reorderCategories(ids.map { .init($0) })
        case .reorderAccounts(let ids): return .reorderAccounts(ids.map { .init($0) })
        case .counterparty(let record): return try .counterparty(record.value())
        case .reviewedInvestmentOpening(let record): return try .reviewedInvestmentOpening(record.value())
        case .reviewedInvestmentTrade(let record): return try .reviewedInvestmentTrade(record.value(units: units))
        case .reviewedInvestmentReversal(let record): return try .reviewedInvestmentReversal(record.value())
        case .reviewedInvestmentAction(let record): return try .reviewedInvestmentAction(record.value(units: units))
        case .reviewedInvestmentActionReversal(let record): return try .reviewedInvestmentActionReversal(record.value())
        case .noncashPosition(let record): return try .noncashPosition(record.value())
        case .capitalSnapshot(let record): return try .capitalSnapshot(record.value())
        case .reviewedDebtSettlement(let record): return try .reviewedDebtSettlement(record.value(units: units))
        case .reviewedDebtSettlementChange(let record): return try .reviewedDebtSettlementChange(record.value())
        case .investmentAsset(let record): return try .investmentAsset(record.value())
        case .investmentHolding(let record): return try .investmentHolding(record.value())
        case .debt(let record): return try .debt(record.value())
        case .reviewedSubscription(let record): return try .reviewedSubscription(record.value())
        case .repeatingPayment(let record): return try .repeatingPayment(record.value())
        case .budget(let record): return try .budget(record.value())
        case .fundingTarget(let record): return try .fundingTarget(record.value())
        case .goal(let record): return try .goal(record.value())
        case .receivedCashAssignment(let record): return try .receivedCashAssignment(record.value())
        case .reviewedPlanFundingUse(let record): return try .reviewedPlanFundingUse(record.value())
        case .reviewedFundingUse(let record): return try .reviewedFundingUse(record.value())
        case .reviewedFundingProposal(let record): return try .reviewedFundingProposal(record.value())
        case .reviewedFundingMove(let record): return try .reviewedFundingMove(record.value())
        case .reviewedGoalRelease(let record): return try .reviewedGoalRelease(record.value())
        case .trashEvents(let ids, let snapshots):
            guard Set(ids).count == ids.count, Set(snapshots).count == snapshots.count else {
                throw LedgerPersistenceError.invalidArchive
            }
            return .trashEvents(
                Set(ids.map { EntityID<LedgerEvent>($0) }),
                snapshots: Set(snapshots.map { EntityID<CapitalSnapshot>($0) }))
        case .restore(let id): return .restore(.init(id))
        }
    }
}

struct LedgerWireCommand: Codable {
    let identity: LedgerWireIdentity
    let operations: [LedgerWireOperation]
    let device: UUID
    let detailed: Bool
    let reason: String?
    let agentReceipt: LedgerAgentReceipt?
    init(_ value: LedgerCommand) {
        identity = .init(value.identity); operations = value.operations.map(LedgerWireOperation.init)
        device = value.authorDeviceID; detailed = value.detailedHistory; reason = value.reason
        agentReceipt = value.agentReceipt
    }
    func value(units: [UUID: AccountUnit]) throws -> LedgerCommand {
        try .init(
            identity: identity.value(), operations: operations.map { try $0.value(units: units) },
            authorDeviceID: device, detailedHistory: detailed, reason: reason, agentReceipt: agentReceipt)
    }
}
