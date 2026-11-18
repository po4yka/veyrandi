public import Foundation
public import VeyrandiCore

/// The raw reserve and monthly fields of a goal draft. The goal input holds them only while both texts are valid,
/// so a paused draft keeps the typed text and the switch here.
public struct NativeGoalDraftExtras: Hashable, Sendable {
    public var reserveText: String
    public var monthlyText: String
    public var monthlyEnabled: Bool

    public init(reserveText: String, monthlyText: String, monthlyEnabled: Bool) {
        self.reserveText = reserveText; self.monthlyText = monthlyText; self.monthlyEnabled = monthlyEnabled
    }
}

/// Raw input provenance never grants financial execution authority.
public enum NativePlanningDraftContent: Hashable, Sendable {
    case budget(
        NativeBudgetInput, limitText: String, capText: String, envelopeTexts: [EntityID<BudgetRule>: String] = [:])
    case cashBudget(NativeCashBudgetInput, categoryKey: String?, categoryName: String)
    case goal(
        NativeGoalInput, amountText: String, deadlineEnabled: Bool, deadlineDate: FinancialDate,
        extras: NativeGoalDraftExtras)
    case goalAssignment(NativeGoalAssignmentInput, amountText: String)
    case cashAssignment(NativeCashBudgetAssignmentInput, amountText: String)
    case cashUse(NativeCashBudgetUseInput, amountText: String)
    case cashProposal(NativeCashBudgetProposalInput)
    case cashMove(NativeCashBudgetMoveInput, amountText: String)

    public var spaceID: SpaceID {
        switch self {
        case .budget(let input, _, _, _): input.spaceID
        case .cashBudget(let input, _, _): input.spaceID
        case .goal(let input, _, _, _, _): input.spaceID
        case .goalAssignment(let input, _): input.goal.goal.metadata.spaceID
        case .cashAssignment(let input, _): input.budget.plan.budget.metadata.spaceID
        case .cashUse(let input, _): input.budget.plan.budget.metadata.spaceID
        case .cashProposal(let input): input.spaceID
        case .cashMove(let input, _): input.budget.plan.budget.metadata.spaceID
        }
    }
    public var operationID: UUID {
        switch self {
        case .budget(let input, _, _, _): input.operationID
        case .cashBudget(let input, _, _): input.operationID
        case .goal(let input, _, _, _, _): input.operationID
        case .goalAssignment(let input, _): input.operationID
        case .cashAssignment(let input, _): input.operationID
        case .cashUse(let input, _): input.operationID
        case .cashProposal(let input): input.operationID
        case .cashMove(let input, _): input.operationID
        }
    }
    func requireBoundedInput() throws {
        let text: [String]
        switch self {
        case .budget(let input, let limit, let cap, let envelopes):
            guard Set(envelopes.keys).isSubset(of: Set(input.envelopes.map(\.ruleID))) else {
                throw DomainValidationError.conflict
            }
            text = [input.name, limit, cap] + envelopes.values
        case .cashBudget(let input, let key, let name):
            text = [
                input.name, key ?? "", name, input.rule.targetText, input.rule.contributionText,
                input.rule.minimumText,
            ]
        case .goal(let input, let amount, let enabled, let date, let extras):
            guard !enabled || input.deadline == date else { throw DomainValidationError.conflict }
            guard enabled || input.deadline == nil else { throw DomainValidationError.conflict }
            text = [input.name, amount, extras.reserveText, extras.monthlyText]
        case .goalAssignment(_, let amount), .cashAssignment(_, let amount), .cashUse(_, let amount),
            .cashMove(_, let amount):
            text = [amount]
        case .cashProposal: text = []
        }
        guard text.allSatisfy({ $0.utf8.count <= 16384 }) else {
            throw DomainValidationError.outOfRange("planning draft text")
        }
    }
}

public struct NativePlanningPreparedReference: Hashable, Sendable {
    public let operationID: UUID
    public let payloadDigest: String
    public init(operationID: UUID, payloadDigest: String) throws {
        _ = try CommandIdentity(operationID: operationID, payloadDigest: payloadDigest)
        self.operationID = operationID; self.payloadDigest = payloadDigest
    }
}

public struct NativePlanningDraft: Hashable, Sendable {
    public let id: UUID
    public let sourceBasis: CalculationReadBasis
    public let units: [AccountUnit]
    public var content: NativePlanningDraftContent
    public let inputLocaleIdentifier: String
    public let revision: Revision
    public var preparedReference: NativePlanningPreparedReference?
    public var spaceID: SpaceID { sourceBasis.spaceID }

    public init(
        content: NativePlanningDraftContent, source: FinancialEngineRead, inputLocaleIdentifier: String
    ) throws {
        try self.init(
            id: UUID(), sourceBasis: source.basis, units: source.ledger.units, content: content,
            inputLocaleIdentifier: inputLocaleIdentifier, revision: .initial, preparedReference: nil)
    }
    public init(
        id: UUID, sourceBasis: CalculationReadBasis, units: [AccountUnit], content: NativePlanningDraftContent,
        inputLocaleIdentifier: String, revision: Revision, preparedReference: NativePlanningPreparedReference?
    ) throws {
        guard content.spaceID == sourceBasis.spaceID else { throw DomainValidationError.scopeMismatch }
        guard !inputLocaleIdentifier.isEmpty, inputLocaleIdentifier.utf8.count <= 128 else {
            throw DomainValidationError.invalidValue("planning draft locale")
        }
        guard units.count <= 8192, Set(units.map(\.id)).count == units.count else {
            throw DomainValidationError.invalidValue("planning draft units")
        }
        for unit in units { try unit.metadata.require(spaceID: sourceBasis.spaceID) }
        try content.requireBoundedInput()
        try content.requireScopedIntent(units: units)
        guard preparedReference == nil || preparedReference?.operationID == content.operationID else {
            throw DomainValidationError.conflict
        }
        self.id = id; self.sourceBasis = sourceBasis; self.units = units; self.content = content
        self.inputLocaleIdentifier = inputLocaleIdentifier; self.revision = revision
        self.preparedReference = preparedReference
    }

    public func requireSameOrigin(_ read: FinancialEngineRead) throws {
        guard sourceBasis.spaceID == read.basis.spaceID, sourceBasis.storeID == read.basis.storeID,
            sourceBasis.principal == read.basis.principal, sourceBasis.accessRevision == read.basis.accessRevision
        else {
            throw DomainValidationError.conflict
        }
    }
}

public protocol NativePlanningDraftStore: Sendable {
    func read(spaceID: SpaceID) async throws -> [NativePlanningDraft]
    func save(_ draft: NativePlanningDraft, expectedRevision: Revision) async throws -> NativePlanningDraft
    func discard(_ draft: NativePlanningDraft, expectedRevision: Revision) async throws
}
