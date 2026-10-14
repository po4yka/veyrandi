import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeAnalysisRetirementTests {
    @Test(
        "Accepted retirement blocks old analysis actors before deferred cleanup and prevents reopening deleted history")
    func lateHistoryCannotDiscloseOrRecreateRetiredBookFiles() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let source = try await fixture.disk.repository.read(spaceID: fixture.space)
        let history = fixture.inputStores.analysis
        let record = try #require(fixture.inputs.analysis.first)
        let owner = try LocalIdentity(id: source.basis.principal, displayName: "Synthetic capture owner")
        let url = fixture.disk.directory.appending(path: "analysis-history.sqlite")
        let registry = try SwiftDataLocalDataRegistry(
            rootURL: fixture.disk.directory, currentLedgerURL: fixture.disk.directory.appending(path: "ledger.sqlite"),
            currentSpaceID: fixture.space, owner: owner, cleanupObserver: { _ in throw AnalysisRetirementFault.cleanup }
        )
        let review = try await registry.prepareDeletion(source: source.basis, replacementSpaceID: nil)
        let retired = try await registry.delete(review, at: Date())
        #expect(retired.cleanup == .deferred)
        #expect(FileManager.default.fileExists(atPath: url.path))
        await #expect(throws: DomainValidationError.invalidState("retired local book")) {
            try await history.records(
                spaceID: fixture.space, principal: source.basis.principal, storeID: source.basis.storeID)
        }
        await #expect(throws: DomainValidationError.invalidState("retired local book")) {
            try await history.save(record, expectedRevision: record.revision)
        }
        #expect(throws: DomainValidationError.invalidState("retired local book")) {
            try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: fixture.space)
        }
        let cleanup = try await fixture.registry.delete(review, at: Date())
        #expect(cleanup.cleanup == .complete)
        #expect(!FileManager.default.fileExists(atPath: url.path))
        #expect(throws: DomainValidationError.invalidState("retired local book")) {
            try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: fixture.space)
        }
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }
}
private enum AnalysisRetirementFault: Error { case cleanup }
