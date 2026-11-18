import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeAIReviewPolicyDeletionTests {
    @Test("Book deletion removes the AI review policies of that book and keeps the others")
    func completedDeletionRemovesReviewPoliciesOfTheBook() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let source = try await fixture.disk.repository.read(spaceID: fixture.space)
        let preferences = try SwiftDataAIPreferencesStore(storeURL: fixture.disk.directory.appending(path: "ai.sqlite"))
        let kept = try NativeAIReviewPolicy(spaceID: SpaceID(), name: "Other book", cadence: .weekly, paused: false)
        let removed = try NativeAIReviewPolicy(
            spaceID: fixture.space, name: "Deleted book", cadence: .weekly, paused: false)
        _ = try await preferences.save(.init(reviews: [removed, kept]), expectedRevision: .initial)
        let recovery = NativeDataAggregateDeletionRecovery(
            registry: fixture.registry, files: fixture.registry, deliveries: fixture.deliveryHistory,
            aiPreferences: preferences)
        let review = try await fixture.registry.prepareDeletion(source: source.basis, replacementSpaceID: nil)
        let accepted = try await fixture.registry.delete(review, at: Date())
        let completed = try await recovery.completeDeletion(accepted)
        #expect(completed.cleanup == .complete)
        #expect(try await preferences.read().reviews == [kept])
        // The removal can repeat.
        let retried = try await recovery.retryDeletionCleanup(
            operationID: accepted.receipt.operationID, expected: accepted.registry.basis)
        #expect(retried.cleanup == .complete)
        #expect(try await preferences.read().reviews == [kept])
    }
}
