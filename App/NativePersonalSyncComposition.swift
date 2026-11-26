import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

enum NativePersonalSyncComposition {
    static func engine(
        spaceID: SpaceID, repository: SwiftDataLedgerRepository?, root: URL, deviceID: UUID, name: String
    ) -> NativeSyncEngine {
        let sharedZone = try? NativeSpaceAccessDisk(root: root).read(spaceID: spaceID)?.sharedZone
        let sharing = sharing(root: root)
        let participant = NativeSyncParticipantCache(spaceID: spaceID, sharing: sharing)
        return NativeSyncEngine(
            spaceID: spaceID,
            services: .init(
                ledger: repository, transport: CloudKitSyncTransport(sharedZone: sharedZone),
                crypto: CryptoKitSyncCrypto(), keys: NativeSyncKeychain(),
                state: NativeSyncStateDisk(root: root), access: sharing,
                device: .init(id: deviceID, name: name, participant: { await participant.value() })))
    }

    static func sharing(root: URL) -> NativeSharingService {
        NativeSharingService(
            services: .init(
                authority: CloudKitSharingAuthority(), crypto: CryptoKitSyncCrypto(), keys: NativeSyncKeychain(),
                state: NativeSyncStateDisk(root: root), access: NativeSpaceAccessDisk(root: root)))
    }
}

actor NativeSyncParticipantCache {
    private let spaceID: SpaceID
    private let sharing: NativeSharingService
    private var cached: (value: String?, at: Date)?

    init(spaceID: SpaceID, sharing: NativeSharingService) {
        self.spaceID = spaceID
        self.sharing = sharing
    }

    func value() async -> String? {
        if let cached, Date().timeIntervalSince(cached.at) < 3600 { return cached.value }
        let overview = try? await sharing.overview(spaceID: spaceID, at: Date())
        let value = overview?.members.first(where: \.isCurrentUser)?.id
        cached = (value, Date())
        return value
    }
}
