public import Foundation

public enum ComponentPurpose: String, Hashable, Sendable, CaseIterable {
    case expense, income, transferPrincipal, fee, refund, interest, reconciliation
    case assetPrincipal, debtPrincipal, depositExposure, depositReturn, retainedDeposit
}

public struct EventComponent: Hashable, DomainEntity {
    public static let stableTag = "EventComponent"
    public let id: EntityID<EventComponent>
    public let metadata: RecordMetadata
    public let purpose: ComponentPurpose
    public let amount: Money
    public let counterparty: ScopedReference<Counterparty>?

    public init(
        id: EntityID<EventComponent> = .init(), metadata: RecordMetadata,
        purpose: ComponentPurpose, amount: Money, counterparty: ScopedReference<Counterparty>? = nil
    ) throws {
        try amount.requirePositive()
        try amount.requireEntryPrecision()
        try counterparty?.require(spaceID: metadata.spaceID)
        self.id = id
        self.metadata = metadata
        self.purpose = purpose
        self.amount = amount
        self.counterparty = counterparty
    }
}

public struct AccountMovement: Hashable, DomainEntity {
    public static let stableTag = "AccountMovement"
    public let id: EntityID<AccountMovement>
    public let metadata: RecordMetadata
    public let component: ScopedReference<EventComponent>
    public let accountUnit: ScopedReference<AccountUnit>
    public let amount: Money

    public init(
        id: EntityID<AccountMovement> = .init(), metadata: RecordMetadata,
        component: ScopedReference<EventComponent>, unit: AccountUnit, amount: Money
    ) throws {
        try component.require(spaceID: metadata.spaceID)
        try unit.metadata.require(spaceID: metadata.spaceID)
        guard amount.currency == unit.currency else { throw DomainValidationError.currencyMismatch }
        try amount.requireEntryPrecision()
        self.id = id
        self.metadata = metadata
        self.component = component
        self.accountUnit = .init(spaceID: metadata.spaceID, id: unit.id)
        self.amount = amount
    }
}

public enum TransferCorrelation: DomainEntity {
    public static let stableTag = "TransferCorrelation"
}

public enum TransferDirection: Hashable, Sendable { case outgoing, incoming }
public enum TransferTopology: Hashable, Sendable {
    case local
    case bilateralSide(correlation: EntityID<TransferCorrelation>, direction: TransferDirection)
}

public struct LedgerEventAnnotations: Hashable, Sendable {
    public let note: String?
    public let conversionRates: [ExchangeRateBasis]
    public let transferTopology: TransferTopology
    public let excludedFromReports: Bool
    public let place: ScopedReference<Place>?
    public let refundLinks: [RefundLink]
    public let settles: ScopedReference<LedgerEvent>?
    public init(
        note: String? = nil, conversionRates: [ExchangeRateBasis] = [], transferTopology: TransferTopology = .local,
        excludedFromReports: Bool = false, place: ScopedReference<Place>? = nil,
        settles: ScopedReference<LedgerEvent>? = nil, refundLinks: [RefundLink] = []
    ) {
        self.note = note
        self.conversionRates = conversionRates
        self.transferTopology = transferTopology
        self.excludedFromReports = excludedFromReports
        self.place = place
        self.refundLinks = refundLinks
        self.settles = settles
    }
}

public struct LedgerEventContent: Hashable, Sendable {
    public let components: [EventComponent]
    public let movements: [AccountMovement]
    public let classifications: [ClassificationSplit]
    public let tagLinks: [TagLink]
    public let annotations: LedgerEventAnnotations
    public var note: String? { annotations.note }
    public var conversionRates: [ExchangeRateBasis] { annotations.conversionRates }

    public init(
        components: [EventComponent], movements: [AccountMovement],
        classifications: [ClassificationSplit] = [], tagLinks: [TagLink] = [],
        annotations: LedgerEventAnnotations = .init()
    ) {
        self.components = components
        self.movements = movements
        self.classifications = classifications
        self.tagLinks = tagLinks
        self.annotations = annotations
    }
}

public struct LedgerEventOrigin: Hashable, Sendable {
    public static let agentLimit = 60
    public static let agentBytes = 240
    public let agent: String
    public let imported: LedgerEventImport?

    public init(agent: String, imported: LedgerEventImport? = nil) throws {
        guard let label = DomainText.label(agent, maximumLength: Self.agentLimit), label.utf8.count <= Self.agentBytes
        else {
            throw DomainValidationError.invalidValue("event origin agent")
        }
        self.agent = label
        self.imported = imported
    }

}

public struct LedgerEventImport: Hashable, Sendable {
    public enum SourceKind: String, CaseIterable, Hashable, Sendable {
        case statement, message, receipt, other
    }

    public enum Field: String, CaseIterable, Hashable, Sendable {
        case category, counterparty, kind, date

    }

    public static let labelLimit = 60
    public static let labelBytes = 240
    public static let quoteLimit = 200
    public static let quoteBytes = 800
    public let id: UUID
    public let sourceKind: SourceKind
    public let sourceLabel: String
    public let quote: String?
    public let inferred: Set<Field>

    public init(id: UUID, sourceKind: SourceKind, sourceLabel: String, quote: String?, inferred: Set<Field>) throws {
        guard let label = DomainText.label(sourceLabel, maximumLength: Self.labelLimit),
            label.utf8.count <= Self.labelBytes
        else {
            throw DomainValidationError.invalidValue("import source label")
        }
        var text: String?
        let line = quote?.split(whereSeparator: \.isWhitespace).joined(separator: " ") ?? ""
        if !line.isEmpty {
            guard let checked = DomainText.label(line, maximumLength: Self.quoteLimit),
                checked.utf8.count <= Self.quoteBytes
            else {
                throw DomainValidationError.invalidValue("import quote")
            }
            text = checked
        }
        self.id = id
        self.sourceKind = sourceKind
        self.sourceLabel = label
        self.quote = text
        self.inferred = inferred
    }

    func inferring(_ fields: Set<Field>) throws -> LedgerEventImport {
        try .init(id: id, sourceKind: sourceKind, sourceLabel: sourceLabel, quote: quote, inferred: fields)
    }
}

public struct LedgerEvent: Hashable, DomainEntity {
    public static let stableTag = "LedgerEvent"
    public let id: EntityID<LedgerEvent>
    public let metadata: RecordMetadata
    public let dates: DateRoles
    public let content: LedgerEventContent
    public let bankImportRow: UUID?
    public let origin: LedgerEventOrigin?
    public var affectsBalance: Bool { metadata.state.hasFinancialEffect && origin?.imported == nil }
    public var components: [EventComponent] { content.components }
    public var movements: [AccountMovement] { content.movements }

    public init(
        id: EntityID<LedgerEvent> = .init(), metadata: RecordMetadata,
        dates: DateRoles, content: LedgerEventContent, bankImportRow: UUID? = nil,
        origin: LedgerEventOrigin? = nil
    ) throws {
        guard !content.components.isEmpty, !content.movements.isEmpty else {
            throw DomainValidationError.invalidValue("empty financial event")
        }
        self.id = id
        self.metadata = metadata
        self.dates = dates
        self.content = content
        self.bankImportRow = bankImportRow
        self.origin = origin
        try validateReferences()
        try validateRefundOwners()
        try validateTagLinks()
        try validateFinancialLifecycle()
        try validateClassifications()
        try validateConversions()
        try validateMovementMoney()
        try validateTransferTopology()
    }

    private func validateFinancialLifecycle() throws {
        let childMetadata =
            components.map(\.metadata) + movements.map(\.metadata)
            + content.classifications.map(\.metadata)
        guard childMetadata.allSatisfy({ $0.state.hasFinancialEffect == metadata.state.hasFinancialEffect }) else {
            throw DomainValidationError.invalidState("partial financial deletion")
        }
    }

    private func validateReferences() throws {
        let componentIDs = Set(components.map(\.id))
        guard componentIDs.count == components.count,
            Set(movements.map(\.id)).count == movements.count
        else { throw DomainValidationError.duplicateIdentity }
        for component in components { try component.metadata.require(spaceID: metadata.spaceID) }
        for movement in movements {
            try movement.metadata.require(spaceID: metadata.spaceID)
            guard componentIDs.contains(movement.component.id) else {
                throw DomainValidationError.missingReference("movement component")
            }
        }
        for split in content.classifications {
            try split.metadata.require(spaceID: metadata.spaceID)
            guard componentIDs.contains(split.component.id) else {
                throw DomainValidationError.missingReference("classification component")
            }
        }
        try content.annotations.place?.require(spaceID: metadata.spaceID)
        try content.annotations.settles?.require(spaceID: metadata.spaceID)
    }

    private func validateClassifications() throws {
        let splits = content.classifications
        guard Set(splits.map(\.id)).count == splits.count else {
            throw DomainValidationError.duplicateIdentity
        }
        for component in components {
            let selected = splits.filter { $0.component.id == component.id }
            if !selected.isEmpty { try ClassificationSplit.validateTotal(selected, component: component) }
        }
    }

    public func validateTransferPrincipal() throws {
        let principalIDs = Set(components.filter { $0.purpose == .transferPrincipal }.map(\.id))
        let principal = movements.filter { principalIDs.contains($0.component.id) }
        guard principal.count >= 2, Set(principal.map(\.accountUnit)).count >= 2,
            principal.contains(where: { $0.amount.isPositive }),
            principal.contains(where: { $0.amount.isNegative })
        else { throw DomainValidationError.invalidValue("transfer sides") }
        let currencies = Set(principal.map { $0.amount.currency })
        if currencies.count == 1, let first = principal.first {
            var sum = Money(.zero, currency: first.amount.currency)
            for movement in principal { sum = try sum.adding(movement.amount) }
            guard sum.amount.isZero else { throw DomainValidationError.invalidValue("transfer principal") }
        }
    }
}

extension LedgerEvent {
    func originAfterEdit(to value: LedgerEvent) throws -> LedgerEventOrigin? {
        guard let origin, let imported = origin.imported else { return origin }
        let retained = imported.inferred.filter { importValue($0) == value.importValue($0) }
        return try LedgerEventOrigin(agent: origin.agent, imported: imported.inferring(retained))
    }

    private func importValue(_ field: LedgerEventImport.Field) -> [String] {
        switch field {
        case .category: Set(content.classifications.compactMap { $0.category?.id.rawValue.uuidString }).sorted()
        case .counterparty: Set(components.compactMap { $0.counterparty?.id.rawValue.uuidString }).sorted()
        case .kind: Set(components.map(\.purpose.rawValue)).sorted()
        case .date: [dates.financialDate].map { "\($0.year)-\($0.month)-\($0.day)" }
        }
    }
}
