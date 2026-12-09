import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

struct NativeRestoreRestartTests {
    @Test("A protected restart intent rebuilds the same reviewed destinations after code re-entry")
    func interruptedRestoreKeepsOriginalIdentityWithoutPlaintextOrKey() async throws {
        let fixture = try await DataDeliveryFixture.make()
        defer { fixture.dispose() }
        let protected = try CryptoKitNativeBackupProtection().seal(NativeDataArchiveEncoder().encode(fixture.archive))
        let source = try #require(fixture.archive.books.first?.source)
        let owner = try LocalIdentity(id: source.basis.principal, displayName: "Synthetic restore owner")
        func registry() throws -> SwiftDataLocalDataRegistry {
            try .init(
                rootURL: fixture.root, currentLedgerURL: fixture.root.appending(path: "ledger.sqlite"),
                currentSpaceID: source.basis.spaceID, owner: owner)
        }
        func recovery(_ store: SwiftDataLocalDataRegistry) -> NativeLocalRestoreRecovery {
            .init(
                store: store, encoding: NativeLocalRestoreIntentCodec(), archives: NativeDataArchiveEncoder(),
                backup: CryptoKitNativeBackupProtection(), protection: CryptoKitRestoreIntentProtection())
        }
        let original = try registry()
        let before = try await original.read()
        let review = try NativeReviewedLocalRestore.prepare(
            archive: fixture.archive, registry: before, authority: .selectedBook(source.basis),
            names: ["Protected destination 87127"])
        let intent = try await recovery(original).retain(
            opened: .init(artifactID: protected.artifactID, ciphertext: protected.bytes, archive: fixture.archive),
            review: review, recoveryCode: protected.recoveryCode)
        #expect(try await original.read() == before)
        #expect(try await original.lookup(operationID: review.operationID) == nil)
        #expect(intent.protectedContext.range(of: Data("Protected destination 87127".utf8)) == nil)
        #expect(intent.protectedContext.range(of: Data(protected.recoveryCode.displayText.utf8)) == nil)
        let reopened = try registry()
        #expect(try await reopened.pendingRestores() == [intent])
        let resumed = try await recovery(reopened).recover(
            operationID: review.operationID, recoveryCode: protected.recoveryCode)
        #expect(resumed.review == review)
        #expect(resumed.intent == intent)
        let accepted = try await recovery(reopened).execute(review: resumed.review, intent: resumed.intent, at: Date())
        #expect(accepted.receipt.destinations == review.destinations)
        #expect(accepted.registry.books.count == before.books.count + 1)
        #expect(try await reopened.pendingRestores().isEmpty)
        #expect(try await registry().restoreResults() == [.accepted(accepted.receipt)])
        let originalRepository = try SwiftDataLedgerRepository(
            storeURL: fixture.root.appending(path: "ledger.sqlite"), spaceID: source.basis.spaceID, localOwner: owner,
            clock: Date.init)
        #expect(try await originalRepository.read(spaceID: source.basis.spaceID) == source)
    }
}
