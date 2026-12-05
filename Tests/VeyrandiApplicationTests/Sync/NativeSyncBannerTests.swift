import Foundation
import Testing
import VeyrandiApplication

@Suite("Sync banner on the root screens")
struct NativeSyncBannerTests {
    private func status(waiting: Int = 0, conflicts: Int = 0) -> NativeSyncStatus {
        .init(
            enabled: true, waitingEvents: [], waitingCommands: waiting,
            conflicts: (0..<conflicts).map { _ in
                .init(operationID: UUID(), origin: .otherDevice, committedAt: Date())
            },
            lastSync: nil, damaged: 0)
    }

    @Test("Sync off or up to date shows no banner")
    func quiet() {
        #expect(NativeSyncBanner(status: .off, failure: .transport) == nil)
        #expect(NativeSyncBanner(status: status(), failure: nil) == nil)
        #expect(NativeSyncBanner(status: status(waiting: 2), failure: nil) == nil)
        #expect(NativeSyncBanner(status: status(), failure: .transport) == nil)
    }

    @Test("A conflict wins over every other state")
    func review() {
        #expect(NativeSyncBanner(status: status(waiting: 1, conflicts: 2), failure: .storageFull) == .needsReview(2))
    }

    @Test("Waiting changes show why they wait")
    func waiting() {
        #expect(NativeSyncBanner(status: status(waiting: 2), failure: .transport) == .offline(waiting: 2))
        #expect(NativeSyncBanner(status: status(waiting: 1), failure: .storageFull) == .storageFull(waiting: 1))
        #expect(NativeSyncBanner(status: status(), failure: .accountUnavailable) == .signedOut)
    }

    @Test("A book with a new key in iCloud asks the person to join again")
    func keyReplaced() {
        #expect(NativeSyncBanner(status: status(waiting: 2), failure: .keyReplaced) == .keyReplaced)
        #expect(NativeSyncBanner(status: .off, failure: .keyReplaced) == nil)
    }

    @Test("Each state that stops sync until the person acts has a banner")
    func stopped() {
        #expect(NativeSyncBanner(status: status(), failure: .missingKey) == .keyMissing)
        #expect(NativeSyncBanner(status: status(waiting: 3), failure: .cloudCopyRemoved) == .copyRemoved)
        #expect(NativeSyncBanner(status: status(), failure: .notRebuildable) == .cannotSync)
        #expect(NativeSyncBanner(status: .off, failure: .missingKey) == nil)
    }

    @Test("A device with a stored stop shows that sync stopped")
    func storedStop() {
        #expect(NativeSyncBanner(status: status(), failure: .stopStored) == .stopped)
        #expect(NativeSyncBanner(status: .off, failure: .stopStored) == nil)
    }
}
