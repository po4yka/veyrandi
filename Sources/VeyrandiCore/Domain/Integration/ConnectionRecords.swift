import Foundation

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
        guard !serviceID.isEmpty else { throw DomainValidationError.invalidValue("credential service") }
        self.handle = handle
        self.serviceID = serviceID
        self.owner = owner
        self.authentication = authentication
    }
}

public struct ProviderProfile: Hashable, DomainEntity {
    public let id: EntityID<Self>
    public let serviceID: String
    public let label: String
    public let route: ServiceRoute
    public let credential: CredentialReference?

    public init(
        id: EntityID<Self> = .init(), serviceID: String, label: String, route: ServiceRoute,
        credential: CredentialReference? = nil
    ) throws {
        guard !serviceID.isEmpty, !label.isEmpty else { throw DomainValidationError.invalidValue("provider identity") }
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
        guard !regionCodes.isEmpty, regionCodes.allSatisfy({ !$0.isEmpty }) else {
            throw DomainValidationError.invalidValue("source regions")
        }
        guard !requiresOperatorBackend || availability != .supported else {
            throw DomainValidationError.invalidState("operator backend required")
        }
        self.regionCodes = regionCodes
        self.availability = availability
        self.requiresOperatorBackend = requiresOperatorBackend
    }
}

public struct SourceCapability: Hashable, DomainEntity {
    public let connectorID: String
    public let contractRevision: String
    public let datasets: Set<SourceDataset>
    public let eligibility: SourceEligibility
    public let authentication: ServiceAuthentication

    public init(
        connectorID: String, contractRevision: String, datasets: Set<SourceDataset>,
        eligibility: SourceEligibility, authentication: ServiceAuthentication
    ) throws {
        guard !connectorID.isEmpty, !contractRevision.isEmpty, !datasets.isEmpty else {
            throw DomainValidationError.invalidValue("source capability")
        }
        self.connectorID = connectorID
        self.contractRevision = contractRevision
        self.datasets = datasets
        self.eligibility = eligibility
        self.authentication = authentication
    }

    public func supports(_ dataset: SourceDataset, regionCode: String) -> Bool {
        eligibility.availability == .supported && !eligibility.requiresOperatorBackend
            && eligibility.regionCodes.contains(regionCode) && datasets.contains(dataset)
    }
}

public struct ExternalAccountIdentity: Hashable, Sendable {
    public let connectorID: String
    public let connection: EntityID<ProviderProfile>
    public let accountID: String

    public init(connectorID: String, connection: EntityID<ProviderProfile>, accountID: String) throws {
        guard !connectorID.isEmpty, !accountID.isEmpty else {
            throw DomainValidationError.invalidValue("external account identity")
        }
        self.connectorID = connectorID
        self.connection = connection
        self.accountID = accountID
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
        let cursors = [batchStartCursor, stagedPageCursor, finalCursor].compactMap { $0 }
        guard cursors.allSatisfy({ !$0.isEmpty }) else {
            throw DomainValidationError.invalidValue("empty cursor")
        }
        guard finalCursor == nil || acceptance == .complete else {
            throw DomainValidationError.invalidState("incomplete final cursor")
        }
        self.batchStartCursor = batchStartCursor
        self.stagedPageCursor = stagedPageCursor
        self.finalCursor = finalCursor
        self.acceptance = acceptance
    }
}

public struct FeedCheckpoint: Hashable, DomainEntity {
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
        guard scope.connectionGeneration == generation else { throw DomainValidationError.conflict }
    }
}
