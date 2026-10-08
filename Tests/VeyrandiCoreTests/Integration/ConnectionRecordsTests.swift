import Foundation
import Testing
import VeyrandiCore

@Suite("Integration source progress")
struct ConnectionRecordsTests {
    @Test("An incomplete source batch cannot publish its final cursor")
    func incompleteFinalCursor() throws {
        let staged = try FeedProgress(batchStartCursor: "start", stagedPageCursor: "page-1", acceptance: .staged)
        #expect(staged.stagedPageCursor == "page-1")
        #expect(throws: DomainValidationError.invalidState("incomplete final cursor")) {
            try FeedProgress(
                batchStartCursor: "start", stagedPageCursor: "page-1", finalCursor: "finished", acceptance: .staged
            )
        }
        let accepted = try FeedProgress(batchStartCursor: "start", finalCursor: "finished", acceptance: .complete)
        #expect(accepted.finalCursor == "finished")
    }

    @Test("A provider profile cannot use another service's credential handle")
    func credentialService() throws {
        let credential = try CredentialReference(serviceID: "source-a", owner: .init(), authentication: .userAPIKey)
        #expect(throws: DomainValidationError.invalidValue("credential service mismatch")) {
            try ProviderProfile(serviceID: "source-b", label: "My provider", route: .direct, credential: credential)
        }
    }

    @Test("One external account identity binds to at most one active account")
    func uniqueExternalAccountBinding() throws {
        let spaceID = SpaceID()
        let connection = EntityID<ProviderProfile>()
        let identity = try ExternalAccountIdentity(connectorID: "source-a", connection: connection, accountID: "ext-1")
        let other = try ExternalAccountIdentity(connectorID: "source-a", connection: connection, accountID: "ext-2")
        func bind(_ id: ExternalAccountIdentity, _ state: LifecycleState = .active) throws -> ExternalAccountBinding {
            try ExternalAccountBinding(
                metadata: RecordMetadata.fixture(spaceID: spaceID, state: state), source: id,
                account: .init(spaceID: spaceID, id: .init()))
        }
        let first = try bind(identity)
        try ExternalAccountBinding.requireUnique([first, bind(other)])
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try ExternalAccountBinding.requireUnique([first, bind(identity)])
        }
        try ExternalAccountBinding.requireUnique([first, bind(identity, .archived)])
        try ExternalAccountBinding.requireUnique([
            first, bind(identity, .trashed(removedAt: Date().addingTimeInterval(3600))),
        ])
    }

    @Test("A remote route cannot hold a local-only credential")
    func routeAuthentication() throws {
        let owner = EntityID<LocalIdentity>()
        func credential(_ authentication: ServiceAuthentication) throws -> CredentialReference {
            try CredentialReference(serviceID: "source-a", owner: owner, authentication: authentication)
        }
        for route in [ServiceRoute.direct, .providerHosted] {
            #expect(throws: DomainValidationError.invalidValue("local-only credential on remote route")) {
                try ProviderProfile(
                    serviceID: "source-a", label: "Provider", route: route,
                    credential: credential(.localOnly))
            }
        }
        let direct = try ProviderProfile(
            serviceID: "source-a", label: "Provider", route: .direct, credential: credential(.nativeOAuth))
        #expect(direct.credential?.authentication == .nativeOAuth)
        let hosted = try ProviderProfile(serviceID: "source-a", label: "Provider", route: .providerHosted)
        #expect(hosted.credential == nil)
    }

    @Test("A source supports a dataset only when it is available, backend-free and in the region")
    func supportsTruthTable() throws {
        func capability(
            _ availability: SourceAvailability, backend: Bool = false, regions: Set<String> = ["US"]
        ) throws -> SourceCapability {
            try SourceCapability(
                connectorID: "source-a", contractRevision: "1", datasets: [.accounts, .balances],
                eligibility: .init(
                    regionCodes: regions, availability: availability, requiresOperatorBackend: backend),
                authentication: .nativeOAuth)
        }
        #expect(try capability(.supported).supports(.accounts, regionCode: "US"))
        #expect(try !capability(.supported).supports(.trades, regionCode: "US"))
        #expect(try !capability(.supported).supports(.accounts, regionCode: "GE"))
        for availability in [SourceAvailability.conditional, .unavailable, .disabled] {
            #expect(try !capability(availability).supports(.accounts, regionCode: "US"))
        }
        #expect(try !capability(.conditional, backend: true).supports(.accounts, regionCode: "US"))
        #expect(try capability(.supported, regions: ["US", "GE"]).supports(.balances, regionCode: "GE"))
    }

    @Test("Region codes are normalized to two uppercase letters")
    func regionCodes() throws {
        let eligibility = try SourceEligibility(regionCodes: [" us ", "Ge"], availability: .supported)
        #expect(eligibility.regionCodes == ["US", "GE"])
        let capability = try SourceCapability(
            connectorID: "source-a", contractRevision: "1", datasets: [.accounts],
            eligibility: eligibility, authentication: .nativeOAuth)
        #expect(capability.supports(.accounts, regionCode: " us "))
        #expect(capability.supports(.accounts, regionCode: "ge"))
        #expect(!capability.supports(.accounts, regionCode: "USA"))
        #expect(!capability.supports(.accounts, regionCode: ""))
        for invalid in [" ", "USA", "1A", "U", "\u{0423}\u{0421}", "E\u{200B}U", "\u{00DF}"] {
            #expect(throws: DomainValidationError.invalidValue("source regions")) {
                try SourceEligibility(regionCodes: [invalid], availability: .supported)
            }
        }
        let europe = try SourceEligibility(regionCodes: ["EU"], availability: .supported)
        let source = try SourceCapability(
            connectorID: "source-a", contractRevision: "1", datasets: [.accounts],
            eligibility: europe, authentication: .nativeOAuth)
        #expect(source.supports(.accounts, regionCode: "EU"))
        #expect(!source.supports(.accounts, regionCode: "DE"))
    }

    @Test("A feed checkpoint is current only for its connection generation")
    func checkpointGeneration() throws {
        let spaceID = SpaceID()
        let identity = try ExternalAccountIdentity(connectorID: "source-a", connection: .init(), accountID: "ext-1")
        let checkpoint = try FeedCheckpoint(
            metadata: RecordMetadata(spaceID: spaceID),
            scope: .init(source: identity, dataset: .transactions, connectionGeneration: Revision(1)),
            progress: FeedProgress(batchStartCursor: "start", acceptance: .staged))
        try checkpoint.requireCurrent(generation: Revision(1))
        #expect(throws: DomainValidationError.conflict) { try checkpoint.requireCurrent(generation: Revision(2)) }
        #expect(throws: DomainValidationError.conflict) { try checkpoint.requireCurrent(generation: Revision(0)) }
    }

    @Test("A feed scope must match the source capability, the connection and the region")
    func scopeAgainstCapability() throws {
        let profile = try ProviderProfile(serviceID: "source-a", label: "Source A", route: .direct)
        let capability = try SourceCapability(
            connectorID: "source-a", contractRevision: "1", datasets: [.accounts, .transactions],
            eligibility: .init(regionCodes: ["US"], availability: .supported), authentication: .nativeOAuth)
        func scope(
            connector: String = "source-a", connection: EntityID<ProviderProfile>? = nil,
            dataset: SourceDataset = .transactions
        ) throws -> FeedScope {
            FeedScope(
                source: try ExternalAccountIdentity(
                    connectorID: connector, connection: connection ?? profile.id, accountID: "ext-1"),
                dataset: dataset, connectionGeneration: Revision(1))
        }
        try scope().validate(capability: capability, profile: profile, region: "us")
        #expect(throws: DomainValidationError.scopeMismatch) {
            try scope(connector: "source-b").validate(capability: capability, profile: profile, region: "US")
        }
        #expect(throws: DomainValidationError.scopeMismatch) {
            try scope(connection: .init()).validate(capability: capability, profile: profile, region: "US")
        }
        let renamed = try ProviderProfile(id: profile.id, serviceID: "source-b", label: "Source B", route: .direct)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try scope().validate(capability: capability, profile: renamed, region: "US")
        }
        #expect(throws: DomainValidationError.scopeMismatch) {
            try scope(dataset: .trades).validate(capability: capability, profile: profile, region: "US")
        }
        #expect(throws: DomainValidationError.scopeMismatch) {
            try scope().validate(capability: capability, profile: profile, region: "GE")
        }
    }

    @Test("A scope change bumps the connection generation and makes an older checkpoint stale")
    func scopeChangeStaleness() throws {
        let spaceID = SpaceID()
        let connection = EntityID<ProviderProfile>()
        let identity = try ExternalAccountIdentity(connectorID: "source-a", connection: connection, accountID: "ext-1")
        func checkpoint(_ dataset: SourceDataset, generation: Revision) throws -> FeedCheckpoint {
            try FeedCheckpoint(
                metadata: RecordMetadata(spaceID: spaceID),
                scope: .init(source: identity, dataset: dataset, connectionGeneration: generation),
                progress: FeedProgress(finalCursor: "cursor", acceptance: .complete))
        }
        let before = try checkpoint(.transactions, generation: Revision(1))
        try before.requireCurrent(generation: Revision(1))
        // A dataset was added, so the host moved the connection to generation 2.
        #expect(throws: DomainValidationError.conflict) { try before.requireCurrent(generation: Revision(2)) }
        try checkpoint(.balances, generation: Revision(2)).requireCurrent(generation: Revision(2))
    }

    @Test("Feed progress cursors must agree with the acceptance state")
    func progressCursors() throws {
        #expect(throws: DomainValidationError.invalidState("staged cursor on complete progress")) {
            try FeedProgress(stagedPageCursor: "page-1", acceptance: .complete)
        }
        #expect(throws: DomainValidationError.invalidState("staged cursor on complete progress")) {
            try FeedProgress(stagedPageCursor: "page-1", finalCursor: "done", acceptance: .complete)
        }
        #expect(throws: DomainValidationError.invalidState("staged progress without cursor")) {
            try FeedProgress(acceptance: .staged)
        }
        #expect(try FeedProgress(batchStartCursor: "start", acceptance: .staged).stagedPageCursor == nil)
        #expect(try FeedProgress(stagedPageCursor: "page-1", acceptance: .staged).batchStartCursor == nil)
        // A cursorless snapshot source has nothing to resume from, so a complete batch needs no cursor.
        #expect(try FeedProgress(acceptance: .complete).finalCursor == nil)
        #expect(
            try FeedProgress(batchStartCursor: "start", finalCursor: "done", acceptance: .complete).finalCursor
                == "done")
    }

    @Test("An archived or trashed feed checkpoint is never current")
    func inactiveCheckpoint() throws {
        let spaceID = SpaceID()
        let identity = try ExternalAccountIdentity(connectorID: "source-a", connection: .init(), accountID: "ext-1")
        let scope = FeedScope(source: identity, dataset: .accounts, connectionGeneration: Revision(1))
        for state in [LifecycleState.archived, .trashed(removedAt: Date().addingTimeInterval(3600))] {
            let checkpoint = try FeedCheckpoint(
                metadata: RecordMetadata.fixture(spaceID: spaceID, state: state), scope: scope,
                progress: FeedProgress(acceptance: .complete))
            #expect(throws: DomainValidationError.invalidState("inactive feed checkpoint")) {
                try checkpoint.requireCurrent(generation: Revision(1))
            }
        }
    }
}
