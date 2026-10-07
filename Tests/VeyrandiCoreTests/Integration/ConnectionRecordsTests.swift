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
        func binding(_ source: ExternalAccountIdentity, state: LifecycleState = .active) throws
            -> ExternalAccountBinding
        {
            try ExternalAccountBinding(
                metadata: RecordMetadata(spaceID: spaceID, state: state), source: source,
                account: .init(spaceID: spaceID, id: .init()))
        }
        let first = try binding(identity)
        try ExternalAccountBinding.requireUnique([first, binding(other)])
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try ExternalAccountBinding.requireUnique([first, binding(identity)])
        }
        try ExternalAccountBinding.requireUnique([first, binding(identity, state: .archived)])
        try ExternalAccountBinding.requireUnique([
            first, binding(identity, state: .trashed(removedAt: Date())),
        ])
    }
}
