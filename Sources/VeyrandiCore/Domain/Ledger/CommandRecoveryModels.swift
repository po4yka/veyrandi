public import Foundation

public enum LedgerEntityReference: Hashable, Sendable {
    case account(ScopedReference<Account>)
    case unit(ScopedReference<AccountUnit>)
    case opening(ScopedReference<AccountOpening>)
    case event(ScopedReference<LedgerEvent>)
    case component(ScopedReference<EventComponent>)
    case classification(ScopedReference<ClassificationSplit>)
    case draft(ScopedReference<Draft>)
    case importBatch(ScopedReference<ImportBatch>)
    case attachment(ScopedReference<Attachment>)
    case evidence(ScopedReference<SourceEvidence>)
    case movement(ScopedReference<AccountMovement>)
    case category(ScopedReference<Category>)
    case tag(ScopedReference<Tag>)
    case place(ScopedReference<Place>)
    case counterparty(ScopedReference<Counterparty>)
    case template(ScopedReference<EntryTemplate>)
    case rule(ScopedReference<ClassificationRule>)
    case importRow(ScopedReference<ImportRow>)
    case reconciliation(ScopedReference<Reconciliation>)
    case refund(ScopedReference<RefundLink>)
    case budget(ScopedReference<Budget>)
    case subscription(ScopedReference<Subscription>)
    case fundingTarget(ScopedReference<FundingTarget>)
    case debt(ScopedReference<Debt>)
    case asset(ScopedReference<Asset>)
    case assetPosition(ScopedReference<AssetPosition>)
    case noncashPosition(ScopedReference<NoncashPosition>)
    case capitalSnapshot(ScopedReference<CapitalSnapshot>)
    case goal(ScopedReference<SavingsGoal>)
    case repeatingPayment(ScopedReference<RepeatingPayment>)
    case fundingAllocation(ScopedReference<FundingAllocation>)
    case fundingUse(ScopedReference<FundingUse>)

    public var spaceID: SpaceID {
        switch self {
        case .account(let reference): reference.spaceID
        case .unit(let reference): reference.spaceID
        case .opening(let reference): reference.spaceID
        case .event(let reference): reference.spaceID
        case .component(let reference): reference.spaceID
        case .classification(let reference): reference.spaceID
        case .draft(let reference): reference.spaceID
        case .importBatch(let reference): reference.spaceID
        case .attachment(let reference): reference.spaceID
        case .evidence(let reference): reference.spaceID
        case .movement(let reference): reference.spaceID
        case .category(let reference): reference.spaceID
        case .tag(let reference): reference.spaceID
        case .place(let reference): reference.spaceID
        case .counterparty(let reference): reference.spaceID
        case .template(let reference): reference.spaceID
        case .rule(let reference): reference.spaceID
        case .importRow(let reference): reference.spaceID
        case .reconciliation(let reference): reference.spaceID
        case .refund(let reference): reference.spaceID
        case .budget(let reference): reference.spaceID
        case .subscription(let reference): reference.spaceID
        case .fundingTarget(let reference): reference.spaceID
        case .asset(let reference): reference.spaceID
        case .assetPosition(let reference): reference.spaceID
        case .noncashPosition(let reference): reference.spaceID
        case .capitalSnapshot(let reference): reference.spaceID
        case .debt(let reference): reference.spaceID
        case .goal(let reference): reference.spaceID
        case .repeatingPayment(let reference): reference.spaceID
        case .fundingAllocation(let reference): reference.spaceID
        case .fundingUse(let reference): reference.spaceID
        }
    }
}

public struct ExpectedLedgerRevision: Hashable, Sendable {
    public let target: LedgerEntityReference
    public let revision: Revision
    public init(target: LedgerEntityReference, revision: Revision) {
        self.target = target
        self.revision = revision
    }
}

public struct CommandIdentity: Hashable, Sendable {
    public let operationID: UUID
    public let payloadDigest: String
    public let expectedRevisions: [ExpectedLedgerRevision]
    public init(
        operationID: UUID = UUID(), payloadDigest: String, expectedRevisions: [ExpectedLedgerRevision] = []
    ) throws {
        guard !payloadDigest.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DomainValidationError.invalidValue("payload digest")
        }
        guard Set(expectedRevisions.map(\.target)).count == expectedRevisions.count else {
            throw DomainValidationError.duplicateIdentity
        }
        self.operationID = operationID
        self.payloadDigest = payloadDigest
        self.expectedRevisions = expectedRevisions
    }

    /// Expected revisions have unique targets, so they are a mapping and their order carries no meaning.
    public static func == (lhs: CommandIdentity, rhs: CommandIdentity) -> Bool {
        lhs.operationID == rhs.operationID && lhs.payloadDigest == rhs.payloadDigest
            && Set(lhs.expectedRevisions) == Set(rhs.expectedRevisions)
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(operationID)
        hasher.combine(payloadDigest)
        hasher.combine(Set(expectedRevisions))
    }
}

public enum CommandOutcome: Hashable, Sendable {
    case committed([LedgerEntityReference])
    case unresolved(String)
    case rejected(DomainValidationError)
}

public struct CommandResult: Hashable, DomainEntity {
    public static let stableTag = "CommandResult"
    public let id: EntityID<CommandResult>
    public let metadata: RecordMetadata
    public let identity: CommandIdentity
    public let outcome: CommandOutcome
    public init(
        id: EntityID<CommandResult> = .init(), metadata: RecordMetadata,
        identity: CommandIdentity, outcome: CommandOutcome
    ) throws {
        for expected in identity.expectedRevisions where expected.target.spaceID != metadata.spaceID {
            throw DomainValidationError.scopeMismatch
        }
        if case .committed(let references) = outcome {
            guard references.allSatisfy({ $0.spaceID == metadata.spaceID }) else {
                throw DomainValidationError.scopeMismatch
            }
            guard Set(references).count == references.count else { throw DomainValidationError.duplicateIdentity }
        }
        self.id = id
        self.metadata = metadata
        self.identity = identity
        self.outcome = outcome
    }

    public func replay(_ command: CommandIdentity, spaceID: SpaceID) throws -> CommandOutcome? {
        guard spaceID == metadata.spaceID else { throw DomainValidationError.scopeMismatch }
        guard command.operationID == identity.operationID else { return nil }
        guard command == identity else { throw DomainValidationError.conflict }
        return outcome
    }
}

public struct TrashGroup: Hashable, DomainEntity {
    public static let stableTag = "TrashGroup"
    public let id: EntityID<TrashGroup>
    public let metadata: RecordMetadata
    public let members: Set<LedgerEntityReference>
    public let removedAt: Date
    public let removalCommand: ScopedReference<CommandResult>
    public var purgeAfter: Date { removedAt.addingTimeInterval(LifecycleState.recoveryWindow) }

    public init(
        id: EntityID<TrashGroup> = .init(), metadata: RecordMetadata,
        members: Set<LedgerEntityReference>, removedAt: Date, removalCommand: ScopedReference<CommandResult>
    ) throws {
        guard !members.isEmpty else { throw DomainValidationError.invalidValue("empty trash group") }
        guard removedAt.timeIntervalSince1970.isFinite,
            removedAt.addingTimeInterval(LifecycleState.recoveryWindow).timeIntervalSince1970.isFinite
        else { throw DomainValidationError.invalidValue("trash removal time") }
        guard members.allSatisfy({ $0.spaceID == metadata.spaceID }) else {
            throw DomainValidationError.scopeMismatch
        }
        try removalCommand.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.members = members
        self.removedAt = removedAt
        self.removalCommand = removalCommand
    }

    public func requireRestorable(at instant: Date, availableMembers: Set<LedgerEntityReference>) throws {
        guard instant >= removedAt else { throw DomainValidationError.invalidValue("restore before removal") }
        guard instant < purgeAfter else { throw DomainValidationError.expired }
        guard members.isSubset(of: availableMembers) else {
            throw DomainValidationError.missingReference("trash group member")
        }
    }
}

public enum LedgerRevisionSnapshot: Hashable, Sendable {
    case budget(BudgetPlan)
    case subscription(SubscriptionPlan)
    case fundingTarget(FundingTarget)
    case debt(DebtPlan)
    case investmentAsset(InvestmentAsset)
    case investmentHolding(InvestmentHoldingPlan)
    case noncashPosition(NoncashPosition)
    case capitalSnapshot(CapitalSnapshot)
    case goal(SavingsGoal)
    case fundingAllocation(FundingAllocation)
    case event(LedgerEventContent, DateRoles)
    case opening(Money, FinancialDate)
    case account(name: String, type: AccountType, inclusion: AccountInclusionPolicy, expiry: FinancialDate?)
    case unit(account: ScopedReference<Account>, currency: Currency)
    case category(
        name: String, parent: ScopedReference<Category>?, applicability: CategoryApplicability, icon: CategoryIcon,
        color: CategoryColor)
    case counterparty(name: String, roles: Set<CounterpartyRole>)
    case classification(amount: Money, category: ScopedReference<Category>?)
}

public struct DetailedRevisionChange: Hashable, Sendable {
    public let before: LedgerRevisionSnapshot
    public let after: LedgerRevisionSnapshot
    public let reason: String?
    public init(before: LedgerRevisionSnapshot, after: LedgerRevisionSnapshot, reason: String? = nil) {
        self.before = before
        self.after = after
        self.reason = reason
    }
}

public struct RevisionRecord: Hashable, Sendable {
    public let target: LedgerEntityReference
    public let revision: Revision
    public let command: ScopedReference<CommandResult>
    public let authorDeviceID: UUID
    public let detailedChange: DetailedRevisionChange?
    public init(
        target: LedgerEntityReference, revision: Revision, command: ScopedReference<CommandResult>,
        authorDeviceID: UUID, detailedChange: DetailedRevisionChange? = nil
    ) throws {
        try command.require(spaceID: target.spaceID)
        self.target = target
        self.revision = revision
        self.command = command
        self.authorDeviceID = authorDeviceID
        self.detailedChange = detailedChange
    }
}
