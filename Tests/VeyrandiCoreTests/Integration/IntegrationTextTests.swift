import Foundation
import Testing
import VeyrandiCore

@Suite("Integration identifier text")
struct IntegrationTextTests {
    private static let blank = ["", "   ", "\n\t", "a\u{200B}b", "a\u{0007}b"]

    @Test("Provider and credential identity are trimmed and reject blank text", arguments: blank)
    func providerIdentity(_ text: String) throws {
        #expect(throws: DomainValidationError.self) {
            try CredentialReference(serviceID: text, owner: .init(), authentication: .userAPIKey)
        }
        #expect(throws: DomainValidationError.self) {
            try ProviderProfile(serviceID: text, label: "Provider", route: .direct)
        }
        #expect(throws: DomainValidationError.self) {
            try ProviderProfile(serviceID: "service", label: text, route: .direct)
        }
    }

    @Test("Padded provider and credential text is stored trimmed")
    func providerTrimmed() throws {
        let credential = try CredentialReference(
            serviceID: " service ", owner: .init(), authentication: .userAPIKey)
        #expect(credential.serviceID == "service")
        let profile = try ProviderProfile(
            serviceID: " service ", label: " My provider ", route: .direct, credential: credential)
        #expect(profile.serviceID == "service")
        #expect(profile.label == "My provider")
    }

    @Test("Source and account identity reject blank text", arguments: blank)
    func sourceIdentity(_ text: String) throws {
        let eligibility = try SourceEligibility(regionCodes: ["US"], availability: .supported)
        #expect(throws: DomainValidationError.self) {
            try SourceCapability(
                connectorID: text, contractRevision: "1", datasets: [.accounts],
                eligibility: eligibility, authentication: .nativeOAuth)
        }
        #expect(throws: DomainValidationError.self) {
            try SourceCapability(
                connectorID: "source-a", contractRevision: text, datasets: [.accounts],
                eligibility: eligibility, authentication: .nativeOAuth)
        }
        #expect(throws: DomainValidationError.self) {
            try ExternalAccountIdentity(connectorID: text, connection: .init(), accountID: "ext-1")
        }
        #expect(throws: DomainValidationError.self) {
            try ExternalAccountIdentity(connectorID: "source-a", connection: .init(), accountID: text)
        }
    }

    @Test("Padded source and account identity is stored trimmed")
    func sourceTrimmed() throws {
        let eligibility = try SourceEligibility(regionCodes: ["US"], availability: .supported)
        let capability = try SourceCapability(
            connectorID: " source-a ", contractRevision: " 1 ", datasets: [.accounts],
            eligibility: eligibility, authentication: .nativeOAuth)
        #expect(capability.connectorID == "source-a")
        #expect(capability.contractRevision == "1")
        let identity = try ExternalAccountIdentity(
            connectorID: " source-a ", connection: .init(), accountID: " ext-1 ")
        #expect(identity.connectorID == "source-a")
        #expect(identity.accountID == "ext-1")
    }

    @Test("Feed cursors reject blank text and are stored trimmed", arguments: blank)
    func cursors(_ text: String) throws {
        #expect(throws: DomainValidationError.self) {
            try FeedProgress(batchStartCursor: text, acceptance: .staged)
        }
        #expect(throws: DomainValidationError.self) {
            try FeedProgress(stagedPageCursor: text, acceptance: .staged)
        }
        #expect(throws: DomainValidationError.self) {
            try FeedProgress(finalCursor: text, acceptance: .complete)
        }
        let progress = try FeedProgress(batchStartCursor: " start ", acceptance: .staged)
        #expect(progress.batchStartCursor == "start")
    }

    @Test("Action definition identity and labels reject blank text", arguments: blank)
    func actionText(_ text: String) throws {
        #expect(throws: DomainValidationError.self) { try LocalizedLabel(english: text, russian: "Метка") }
        #expect(throws: DomainValidationError.self) { try LocalizedLabel(english: "Label", russian: text) }
        let title = try LocalizedLabel(english: " Label ", russian: " Метка ")
        #expect(title.english == "Label")
        #expect(title.russian == "Метка")
        #expect(throws: DomainValidationError.self) {
            try ActionDefinition(stableID: text, title: title, kind: .query)
        }
        let definition = try ActionDefinition(stableID: " query.balance ", title: title, kind: .query)
        #expect(definition.stableID == "query.balance")
    }

    @Test("A provider reference rejects blank text and is stored trimmed", arguments: blank)
    func providerReference(_ text: String) throws {
        let spaceID = SpaceID()
        let metadata = try RecordMetadata(spaceID: spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let intent = ScopedReference<ActionIntent>(spaceID: spaceID, id: .init())
        #expect(throws: DomainValidationError.self) {
            try AuthorizationResult(
                metadata: metadata, intent: intent, state: .confirmed, providerReference: text)
        }
        let result = try AuthorizationResult(
            metadata: metadata, intent: intent, state: .confirmed, providerReference: " ref-1 ")
        #expect(result.providerReference == "ref-1")
    }
}
