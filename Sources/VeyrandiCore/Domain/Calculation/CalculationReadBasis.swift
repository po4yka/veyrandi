public import Foundation

public struct CalculationReadBasis: Hashable, Sendable {
    public let spaceID: SpaceID
    public let principal: EntityID<LocalIdentity>
    public let storeID: UUID
    public let storeGeneration: Revision
    public let accessRevision: AccessRevision

    public init(
        spaceID: SpaceID, principal: EntityID<LocalIdentity>, storeID: UUID,
        storeGeneration: Revision, accessRevision: AccessRevision
    ) throws {
        guard accessRevision.spaceID == spaceID else { throw DomainValidationError.scopeMismatch }
        self.spaceID = spaceID
        self.principal = principal
        self.storeID = storeID
        self.storeGeneration = storeGeneration
        self.accessRevision = accessRevision
    }
}

public struct CalculationProvenance: Hashable, Sendable {
    public let source: String
    public let vintage: String
    public let observedAt: Date?

    public init(source: String, vintage: String, observedAt: Date? = nil) throws {
        try DomainValidation.name(source)
        try DomainValidation.name(vintage)
        guard observedAt?.timeIntervalSinceReferenceDate.isFinite ?? true else {
            throw DomainValidationError.invalidValue("calculation provenance time")
        }
        self.source = source
        self.vintage = vintage
        self.observedAt = observedAt
    }
}

public enum FinancialDomain: Hashable, Sendable, CaseIterable {
    case accounts, activity, budgets, obligations, subscriptions, goals, plans, debt
    case investments, lifeTools, statistics, attachments
}

public struct CalculationDisclosure: Hashable, Sendable {
    public let domains: Set<FinancialDomain>
    public let includesPrivateDocuments: Bool

    public init(domains: Set<FinancialDomain>, includesPrivateDocuments: Bool = false) throws {
        guard !domains.isEmpty else { throw DomainValidationError.invalidValue("calculation disclosure") }
        guard !includesPrivateDocuments || domains.contains(.attachments) else {
            throw DomainValidationError.scopeMismatch
        }
        self.domains = domains
        self.includesPrivateDocuments = includesPrivateDocuments
    }
}

extension EntityPointer {
    var calculationOrder: String { stableTag + ":" + rawValue.uuidString }
}

extension CalculationReadBasis {
    public func isSameStoreNotNewer(than current: CalculationReadBasis) -> Bool {
        guard spaceID == current.spaceID, storeID == current.storeID, principal == current.principal,
            accessRevision.spaceID == current.accessRevision.spaceID
        else { return false }
        if accessRevision.generation != current.accessRevision.generation {
            return accessRevision.generation < current.accessRevision.generation
        }
        return storeGeneration <= current.storeGeneration
    }
}
