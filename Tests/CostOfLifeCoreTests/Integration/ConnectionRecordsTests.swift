import CostOfLifeCore
import Testing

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

}
