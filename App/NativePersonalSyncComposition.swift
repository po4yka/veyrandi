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
        return NativeSyncEngine(
            spaceID: spaceID,
            services: .init(
                ledger: repository, transport: CloudKitSyncTransport(sharedZone: sharedZone),
                crypto: CryptoKitSyncCrypto(), keys: NativeSyncKeychain(),
                state: NativeSyncStateDisk(root: root), access: sharing,
                device: .init(
                    id: deviceID, name: name, participant: { try await sharing.currentParticipantID(spaceID: spaceID) }
                )))
    }

    static func sharing(root: URL) -> NativeSharingService {
        NativeSharingService(
            services: .init(
                authority: CloudKitSharingAuthority(), crypto: CryptoKitSyncCrypto(), keys: NativeSyncKeychain(),
                state: NativeSyncStateDisk(root: root), access: NativeSpaceAccessDisk(root: root)))
    }
}
