public import Foundation
public import VeyrandiCore

public enum NativeCaptureSource: String, CaseIterable, Hashable, Sendable { case text, voice, receipt, document }

public enum NativeEntryKind: String, CaseIterable, Hashable, Sendable {
    case expense, income, transfer, refund

    public var purpose: ComponentPurpose {
        switch self {
        case .expense: .expense
        case .income: .income
        case .transfer: .transferPrincipal
        case .refund: .refund
        }
    }

    public var isIncoming: Bool { self == .income || self == .refund }
}

public struct NativeEntryPlanPayment: Hashable, Sendable {
    public let plan: UUID
    public let stage: EntityID<PaymentStage>

    public let refundable: Bool

    public init(plan: UUID, stage: EntityID<PaymentStage>, refundable: Bool = false) {
        self.plan = plan
        self.stage = stage
        self.refundable = refundable
    }
}

public struct NativeEntryDraft: Hashable, Sendable {
    public let id: UUID
    public let spaceID: SpaceID
    public let inputLocaleIdentifier: String
    public var kind: NativeEntryKind
    public var amountText: String
    public var receivedText: String
    public var feeText: String
    public var rateText: String
    public var source: ScopedReference<AccountUnit>?
    public var destination: ScopedReference<AccountUnit>?
    public var category: ScopedReference<VeyrandiCore.Category>?
    public var counterparty: ScopedReference<Counterparty>?
    public var tags: Set<ScopedReference<Tag>> = []
    public var excludedFromReports = false
    public var ruleChoiceConfirmed = false
    public var date: FinancialDate
    public var note: String
    public var place: NativeRecordPlaceChoice?
    public var overviewTripID: UUID?
    public var captureSource: NativeCaptureSource?
    public var origin: LedgerEventOrigin?
    public var purpose: ComponentPurpose { planPayment?.refundable == true ? .depositExposure : kind.purpose }
    public var planPayment: NativeEntryPlanPayment?
    public let operationID: UUID
    public let eventID: EntityID<LedgerEvent>
    public let componentID: EntityID<EventComponent>
    public let classificationID: EntityID<ClassificationSplit>
    public let feeID: EntityID<EventComponent>
    public let sourceMovementID: EntityID<AccountMovement>
    public let destinationMovementID: EntityID<AccountMovement>
    public let feeMovementID: EntityID<AccountMovement>
    public var originalUnits: [AccountUnit] = []
    public var amountCurrency: Currency?
    public var destinationCurrency: Currency?
    public var foreignCurrency: Currency?
    public var namedTemplate: EntryTemplate?
    public var repeatedEvent: LedgerEvent?
    public var original: LedgerEvent?
    public var prepared: NativeEntryPrepared?

    public init(
        spaceID: SpaceID, date: FinancialDate, kind: NativeEntryKind = .expense,
        inputLocaleIdentifier: String = Locale.current.identifier
    ) {
        id = UUID()
        self.spaceID = spaceID
        self.date = date
        self.kind = kind
        self.inputLocaleIdentifier = inputLocaleIdentifier
        amountText = ""
        receivedText = ""
        feeText = ""
        rateText = ""
        note = ""
        counterparty = nil
        operationID = UUID()
        eventID = .init()
        componentID = .init()
        classificationID = .init()
        feeID = .init()
        sourceMovementID = .init()
        destinationMovementID = .init()
        feeMovementID = .init()
    }

    public init(
        id: UUID, spaceID: SpaceID, kind: NativeEntryKind, inputLocaleIdentifier: String, amountText: String,
        receivedText: String,
        feeText: String, rateText: String, source: ScopedReference<AccountUnit>?,
        destination: ScopedReference<AccountUnit>?, category: ScopedReference<VeyrandiCore.Category>?,
        date: FinancialDate, note: String,
        operationID: UUID, eventID: EntityID<LedgerEvent>, componentID: EntityID<EventComponent>,
        classificationID: EntityID<ClassificationSplit>, feeID: EntityID<EventComponent>,
        sourceMovementID: EntityID<AccountMovement>,
        destinationMovementID: EntityID<AccountMovement>, feeMovementID: EntityID<AccountMovement>,
        originalUnits: [AccountUnit] = [], repeatedEvent: LedgerEvent? = nil, original: LedgerEvent? = nil,
        prepared: NativeEntryPrepared? = nil, overviewTripID: UUID? = nil, planPayment: NativeEntryPlanPayment? = nil,
        counterparty: ScopedReference<Counterparty>? = nil, tags: Set<ScopedReference<Tag>> = [],
        excludedFromReports: Bool = false, ruleChoiceConfirmed: Bool = false,
        amountCurrency: Currency? = nil, destinationCurrency: Currency? = nil,
        foreignCurrency: Currency? = nil, namedTemplate: EntryTemplate? = nil,
        place: NativeRecordPlaceChoice? = nil
    ) throws {
        try source?.require(spaceID: spaceID)
        try destination?.require(spaceID: spaceID)
        try category?.require(spaceID: spaceID)
        try counterparty?.require(spaceID: spaceID)
        for tag in tags { try tag.require(spaceID: spaceID) }
        try place?.saved?.require(spaceID: spaceID)
        try original?.metadata.require(spaceID: spaceID)
        try namedTemplate?.metadata.require(spaceID: spaceID)
        try repeatedEvent?.metadata.require(spaceID: spaceID)
        for unit in originalUnits { try unit.metadata.require(spaceID: spaceID) }
        if let prepared { try prepared.require(spaceID: spaceID, operationID: operationID) }
        guard original == nil || original?.id == eventID else { throw DomainValidationError.conflict }
        self.id = id
        self.spaceID = spaceID
        self.kind = kind
        self.inputLocaleIdentifier = inputLocaleIdentifier
        self.amountText = amountText
        self.receivedText = receivedText
        self.feeText = feeText
        self.rateText = rateText
        self.source = source
        self.destination = destination
        self.category = category
        self.counterparty = counterparty
        self.tags = tags
        self.excludedFromReports = excludedFromReports
        self.ruleChoiceConfirmed = ruleChoiceConfirmed
        self.amountCurrency = amountCurrency
        self.destinationCurrency = destinationCurrency
        self.foreignCurrency = foreignCurrency
        self.namedTemplate = namedTemplate
        self.date = date
        self.note = note
        self.place = place
        self.overviewTripID = overviewTripID
        self.planPayment = planPayment
        self.operationID = operationID
        self.eventID = eventID
        self.componentID = componentID
        self.classificationID = classificationID
        self.feeID = feeID
        self.sourceMovementID = sourceMovementID
        self.destinationMovementID = destinationMovementID
        self.feeMovementID = feeMovementID
        self.originalUnits = originalUnits
        self.repeatedEvent = repeatedEvent
        self.original = original
        self.prepared = prepared
    }
}

public struct NativeEntryPrepared: Hashable, Sendable {
    public let command: LedgerCommand
    public let basis: CalculationReadBasis
    public let units: [AccountUnit]
    public init(command: LedgerCommand, basis: CalculationReadBasis, units: [AccountUnit]) {
        self.command = command
        self.basis = basis
        self.units = units
    }
    public func require(spaceID: SpaceID, operationID: UUID) throws {
        guard basis.spaceID == spaceID else { throw DomainValidationError.scopeMismatch }
        guard command.identity.operationID == operationID else { throw DomainValidationError.conflict }
        for unit in units { try unit.metadata.require(spaceID: spaceID) }
        for operation in command.operations {
            switch operation {
            case .event(let event): try event.metadata.require(spaceID: spaceID)
            case .place(let place): try place.metadata.require(spaceID: spaceID)
            default: throw DomainValidationError.invalidState("entry command")
            }
        }
    }
}

public protocol NativeEntryDraftImporting: NativeEntryDraftStore {
    func importDrafts(_ drafts: [NativeEntryDraft], requestID: UUID) async throws -> UUID?
}

public protocol NativeEntryDraftStore: Sendable {
    func read(spaceID: SpaceID) async throws -> [NativeEntryDraft]
    func save(_ draft: NativeEntryDraft) async throws
    func remove(id: UUID, spaceID: SpaceID) async throws
}
