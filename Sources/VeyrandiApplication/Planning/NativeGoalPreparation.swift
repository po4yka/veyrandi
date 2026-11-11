import CryptoKit
public import Foundation
public import VeyrandiCore

public struct NativeGoalSource: Hashable, Sendable {
    public let goal: SavingsGoal
    public let target: FundingTarget
    public init(goal: SavingsGoal, target: FundingTarget) throws {
        guard goal.target == ScopedReference(spaceID: target.metadata.spaceID, id: target.id) else {
            throw DomainValidationError.missingReference("goal funding target")
        }
        self.goal = goal; self.target = target
    }
}

/// A goal is an intent; it does not allocate cash until a separate assignment is reviewed.
public struct NativeGoalInput: Hashable, Sendable {
    public let spaceID: SpaceID
    public let goalID: EntityID<SavingsGoal>
    public let targetID: EntityID<FundingTarget>
    public let operationID: UUID
    public let original: NativeGoalSource?
    public var name: String
    public var currency: Currency?
    public var deadline: FinancialDate?
    /// The savings account unit that holds the goal money, in the goal currency.
    public var account: EntityID<AccountUnit>?
    /// The amount that a release must keep in the goal unless the person confirms it.
    public var minimumReserve: Money?
    /// A contribution that the goal suggests once each month. A goal has a deadline or a monthly contribution.
    public var monthlyContribution: Money?

    public init(spaceID: SpaceID) {
        self.spaceID = spaceID; goalID = .init(); targetID = .init(); operationID = UUID()
        original = nil; name = ""; currency = nil; deadline = nil
    }

    public init(editing source: NativeGoalSource) throws {
        guard source.goal.metadata.state.isActive, source.target.metadata.state.isActive,
            source.target.definition.purpose == .goal
        else { throw DomainValidationError.invalidState("inactive or unsupported goal") }
        switch source.target.definition.policy {
        case .manual: deadline = nil
        case .amountByDate(let date): deadline = date
        case .recurringContribution(let amount, 1): deadline = nil; monthlyContribution = amount
        default: throw DomainValidationError.invalidState("unsupported goal contribution policy")
        }
        guard source.target.definition.priority == 0 else {
            throw DomainValidationError.invalidState("unsupported goal context")
        }
        spaceID = source.goal.metadata.spaceID; goalID = source.goal.id; targetID = source.target.id
        original = source; operationID = UUID(); name = source.target.name
        currency = source.target.definition.target?.currency
        account = source.goal.account?.id
        minimumReserve = source.target.definition.minimumReserve
    }
    public init(
        restoringGoalID: EntityID<SavingsGoal>, targetID: EntityID<FundingTarget>, operationID: UUID,
        spaceID: SpaceID, original: NativeGoalSource?, name: String, currency: Currency?, deadline: FinancialDate?,
        account: EntityID<AccountUnit>? = nil, minimumReserve: Money? = nil, monthlyContribution: Money? = nil
    ) throws {
        if let original {
            try original.goal.metadata.require(spaceID: spaceID)
            guard original.goal.id == restoringGoalID, original.target.id == targetID,
                original.target.definition.priority == 0, original.target.definition.purpose == .goal
            else {
                throw DomainValidationError.conflict
            }
        }
        if let original {
            switch original.target.definition.policy {
            case .manual, .amountByDate, .recurringContribution(_, 1): break
            default: throw DomainValidationError.invalidState("unsupported goal contribution policy")
            }
        }
        self.spaceID = spaceID; goalID = restoringGoalID; self.targetID = targetID; self.operationID = operationID
        self.original = original; self.name = name; self.currency = currency; self.deadline = deadline
        self.account = account; self.minimumReserve = minimumReserve; self.monthlyContribution = monthlyContribution
    }

    /// The contribution policy: a deadline, a monthly contribution, or manual contributions.
    func policy() throws -> ContributionPolicy {
        switch (deadline, monthlyContribution) {
        case (let date?, nil): return .amountByDate(date)
        case (nil, let amount?): return .recurringContribution(amount, everyCycles: 1)
        case (nil, nil): return .manual
        case (_?, _?): throw DomainValidationError.invalidValue("goal deadline or monthly contribution")
        }
    }

}

public struct NativeGoalPrepared: Hashable, Sendable {
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
    public let source: NativeGoalSource
    public init(command: LedgerCommand, expectedBasis: CalculationReadBasis, source: NativeGoalSource) {
        self.command = command; self.expectedBasis = expectedBasis; self.source = source
    }
}

public enum NativeGoalPreparation {
    public static func prepare(
        _ input: NativeGoalInput, amount: Money, read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativeGoalPrepared {
        let currency = try requireValid(input, amount: amount, read: read)
        let targetMetadata = try RecordMetadata(
            spaceID: input.spaceID, createdAt: input.original?.target.metadata.createdAt ?? instant,
            updatedAt: instant)
        let goalMetadata = try RecordMetadata(
            spaceID: input.spaceID, createdAt: input.original?.goal.metadata.createdAt ?? instant,
            updatedAt: instant)
        if let account = input.account {
            try NativeGoalAssignmentPreparation.requireSource(
                .accountUnit(.init(spaceID: input.spaceID, id: account)), currency: currency, book: read.ledger)
        }
        let target = try FundingTarget(
            id: input.targetID, metadata: targetMetadata, name: input.name,
            definition: .init(
                purpose: .goal, target: amount, policy: try input.policy(), minimumReserve: input.minimumReserve))
        let goal = try SavingsGoal(
            id: input.goalID, metadata: goalMetadata, target: .init(spaceID: input.spaceID, id: target.id),
            account: input.account.map { .init(spaceID: input.spaceID, id: $0) }, image: input.original?.goal.image)
        let expected = expectedRevisions(input, goal: goal, target: target)
        let digest = try payloadDigest(input, amount: amount, deviceID: deviceID, at: instant)
        let command = try LedgerCommand(
            identity: .init(operationID: input.operationID, payloadDigest: digest, expectedRevisions: expected),
            operations: [.fundingTarget(target), .goal(goal)], authorDeviceID: deviceID, detailedHistory: true)
        let trial = try read.ledger.applying(command, at: instant)
        guard let acceptedGoal = trial.book.planning.goals.first(where: { $0.id == goal.id }),
            let acceptedTarget = trial.book.planning.targets.first(where: { $0.id == target.id })
        else { throw DomainValidationError.missingReference("prepared goal") }
        return try .init(
            command: command, expectedBasis: read.basis,
            source: .init(goal: acceptedGoal, target: acceptedTarget))
    }
    private static func requireValid(_ input: NativeGoalInput, amount: Money, read: FinancialEngineRead) throws
        -> Currency
    {
        guard input.spaceID == read.ledger.spaceID else { throw DomainValidationError.scopeMismatch }
        guard let currency = input.currency else { throw DomainValidationError.missingReference("goal currency") }
        try amount.require(currency: currency); try amount.requireEntryPrecision()
        if let original = input.original {
            guard read.ledger.planning.goals.contains(original.goal),
                read.ledger.planning.targets.contains(original.target),
                original.goal.metadata.state.isActive, original.target.metadata.state.isActive
            else { throw DomainValidationError.conflict }
            guard currency == original.target.definition.target?.currency else {
                throw DomainValidationError.invalidState("goal target currency requires new target")
            }
        }
        return currency
    }

    private static func expectedRevisions(
        _ input: NativeGoalInput, goal: SavingsGoal, target: FundingTarget
    ) -> [ExpectedLedgerRevision] {
        guard let original = input.original else { return [] }
        return [
            .init(
                target: .goal(.init(spaceID: input.spaceID, id: goal.id)), revision: original.goal.metadata.revision
            ),
            .init(
                target: .fundingTarget(.init(spaceID: input.spaceID, id: target.id)),
                revision: original.target.metadata.revision),
        ]
    }
    private static func payloadDigest(
        _ input: NativeGoalInput, amount: Money, deviceID: UUID, at instant: Date
    ) throws -> String {
        let values = [
            input.spaceID.rawValue.uuidString, input.goalID.rawValue.uuidString, input.targetID.rawValue.uuidString,
            input.name, amount.currency.code, amount.amount.canonicalString,
            input.deadline.map { "\($0.year)-\($0.month)-\($0.day)" } ?? "manual",
            input.account?.rawValue.uuidString ?? "no-account",
            input.minimumReserve?.amount.canonicalString ?? "no-reserve",
            input.monthlyContribution?.amount.canonicalString ?? "no-monthly",
            deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }

}
