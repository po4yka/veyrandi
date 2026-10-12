public import Foundation

public enum ServiceAuthentication: Hashable, Sendable {
    case nativeOAuth, userAPIKey, appAttest, localOnly
}

public enum ServiceRoute: Hashable, Sendable {
    case local, direct, providerHosted
}

/// A local secure-storage identifier, not the credential value.
public struct CredentialReference: Hashable, Sendable {
    public let handle: UUID
    public let serviceID: String
    public let owner: EntityID<LocalIdentity>
    public let authentication: ServiceAuthentication

    public init(
        handle: UUID = UUID(), serviceID: String, owner: EntityID<LocalIdentity>,
        authentication: ServiceAuthentication
    ) throws {
        self.handle = handle
        self.serviceID = try IntegrationValidation.requireNonblank(serviceID, field: "credential service")
        self.owner = owner
        self.authentication = authentication
    }
}

public struct ProviderProfile: Hashable, DomainEntity {
    public static let stableTag = "ProviderProfile"
    public let id: EntityID<Self>
    public let serviceID: String
    public let label: String
    public let route: ServiceRoute
    public let credential: CredentialReference?

    public init(
        id: EntityID<Self> = .init(), serviceID: String, label: String, route: ServiceRoute,
        credential: CredentialReference? = nil
    ) throws {
        let serviceID = try IntegrationValidation.requireNonblank(serviceID, field: "provider identity")
        let label = try IntegrationValidation.requireNonblank(label, field: "provider identity")
        guard credential.map({ $0.serviceID == serviceID }) ?? true else {
            throw DomainValidationError.invalidValue("credential service mismatch")
        }
        guard route != .local || credential == nil else {
            throw DomainValidationError.invalidValue("credential on local route")
        }
        guard credential?.authentication != .localOnly else {
            throw DomainValidationError.invalidValue("local-only credential on remote route")
        }
        self.id = id
        self.serviceID = serviceID
        self.label = label
        self.route = route
        self.credential = credential
    }
}

public enum SourceDataset: Hashable, Sendable {
    case accounts, balances, transactions, holdings, trades, transfers, fees, income
}

public enum SourceAvailability: Hashable, Sendable {
    case supported, conditional, unavailable, disabled
}

public struct SourceEligibility: Hashable, Sendable {
    public let regionCodes: Set<String>
    public let availability: SourceAvailability
    public let requiresOperatorBackend: Bool

    public init(
        regionCodes: Set<String>, availability: SourceAvailability,
        requiresOperatorBackend: Bool = false
    ) throws {
        let normalized = regionCodes.map(Self.normalizedRegion)
        guard !normalized.isEmpty, normalized.allSatisfy({ $0 != nil }) else {
            throw DomainValidationError.invalidValue("source regions")
        }
        guard !requiresOperatorBackend || availability != .supported else {
            throw DomainValidationError.invalidState("operator backend required")
        }
        self.regionCodes = Set(normalized.compactMap { $0 })
        self.availability = availability
        self.requiresOperatorBackend = requiresOperatorBackend
    }

    /// Returns the trimmed, upper-cased two-letter ASCII code, or nil for any other text.
    /// No code expands to others: "EU" does not include "DE".
    static func normalizedRegion(_ code: String) -> String? {
        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        let letters = CharacterSet(charactersIn: "A"..."Z").union(CharacterSet(charactersIn: "a"..."z"))
        guard trimmed.unicodeScalars.count == 2, trimmed.unicodeScalars.allSatisfy(letters.contains) else {
            return nil
        }
        return trimmed.uppercased()
    }
}

public struct SourceCapability: Hashable, DomainEntity {
    public static let stableTag = "SourceCapability"
    public let connectorID: String
    public let contractRevision: String
    public let datasets: Set<SourceDataset>
    public let eligibility: SourceEligibility
    public let authentication: ServiceAuthentication

    public init(
        connectorID: String, contractRevision: String, datasets: Set<SourceDataset>,
        eligibility: SourceEligibility, authentication: ServiceAuthentication
    ) throws {
        guard !datasets.isEmpty else { throw DomainValidationError.invalidValue("source capability") }
        self.connectorID = try IntegrationValidation.requireNonblank(connectorID, field: "source capability")
        self.contractRevision = try IntegrationValidation.requireNonblank(
            contractRevision, field: "source capability")
        self.datasets = datasets
        self.eligibility = eligibility
        self.authentication = authentication
    }

    public func supports(_ dataset: SourceDataset, regionCode: String) -> Bool {
        eligibility.availability == .supported && !eligibility.requiresOperatorBackend
            && SourceEligibility.normalizedRegion(regionCode).map(eligibility.regionCodes.contains) ?? false
            && datasets.contains(dataset)
    }
}

public struct ExternalAccountIdentity: Hashable, Sendable {
    public let connectorID: String
    public let connection: EntityID<ProviderProfile>
    public let accountID: String

    public init(connectorID: String, connection: EntityID<ProviderProfile>, accountID: String) throws {
        self.connectorID = try IntegrationValidation.requireNonblank(
            connectorID, field: "external account identity")
        self.connection = connection
        self.accountID = try IntegrationValidation.requireNonblank(accountID, field: "external account identity")
    }
}

public struct FeedScope: Hashable, Sendable {
    public let source: ExternalAccountIdentity
    public let dataset: SourceDataset
    public let connectionGeneration: Revision

    public init(source: ExternalAccountIdentity, dataset: SourceDataset, connectionGeneration: Revision) {
        self.source = source
        self.dataset = dataset
        self.connectionGeneration = connectionGeneration
    }

    /// The connector, connection profile, dataset and region must all agree with the source capability.
    /// By convention the connector identifier is the service identifier of the connection.
    public func validate(capability: SourceCapability, profile: ProviderProfile, region: String) throws {
        guard source.connectorID == capability.connectorID, source.connection == profile.id,
            profile.serviceID == capability.connectorID,
            capability.supports(dataset, regionCode: region)
        else { throw DomainValidationError.scopeMismatch }
    }
}

public enum FeedAcceptance: Hashable, Sendable {
    case staged, complete
}

public struct FeedProgress: Hashable, Sendable {
    public let batchStartCursor: String?
    public let stagedPageCursor: String?
    public let finalCursor: String?
    public let acceptance: FeedAcceptance

    public init(
        batchStartCursor: String? = nil, stagedPageCursor: String? = nil,
        finalCursor: String? = nil, acceptance: FeedAcceptance
    ) throws {
        func cursor(_ text: String?) throws -> String? {
            try text.map { try IntegrationValidation.requireNonblank($0, field: "empty cursor", maximumLength: 4096) }
        }
        let batchStartCursor = try cursor(batchStartCursor)
        let stagedPageCursor = try cursor(stagedPageCursor)
        let finalCursor = try cursor(finalCursor)
        guard finalCursor == nil || acceptance == .complete else {
            throw DomainValidationError.invalidState("incomplete final cursor")
        }
        guard acceptance != .complete || stagedPageCursor == nil else {
            throw DomainValidationError.invalidState("staged cursor on complete progress")
        }
        guard acceptance != .staged || batchStartCursor != nil || stagedPageCursor != nil else {
            throw DomainValidationError.invalidState("staged progress without cursor")
        }
        self.batchStartCursor = batchStartCursor
        self.stagedPageCursor = stagedPageCursor
        self.finalCursor = finalCursor
        self.acceptance = acceptance
    }
}

public struct FeedCheckpoint: Hashable, DomainEntity {
    public static let stableTag = "FeedCheckpoint"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let scope: FeedScope
    public let progress: FeedProgress

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata,
        scope: FeedScope, progress: FeedProgress
    ) {
        self.id = id
        self.metadata = metadata
        self.scope = scope
        self.progress = progress
    }

    public func requireCurrent(generation: Revision) throws {
        guard metadata.state == .active else { throw DomainValidationError.invalidState("inactive feed checkpoint") }
        guard scope.connectionGeneration == generation else { throw DomainValidationError.conflict }
    }
}
