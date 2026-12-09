import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

enum NativePersonalSyncComposition {
    static func engine(
        spaceID: SpaceID, repository: SwiftDataLedgerRepository?, root: URL, deviceID: UUID, name: String
    ) throws -> NativeSyncEngine {
        let sharedZone = try NativeSpaceAccessDisk(root: root).read(spaceID: spaceID)?.sharedZone
        let sharing = sharing(root: root)
        let transport = CloudKitSyncTransport(sharedZone: sharedZone)
        return NativeSyncEngine(
            spaceID: spaceID,
            services: .init(
                ledger: repository, transport: transport,
                crypto: CryptoKitSyncCrypto(), keys: NativeSyncKeychain(),
                state: NativeSyncStateDisk(root: root),
                related: repository.map { NativeRelatedSyncDisk(ledger: $0, transport: transport) }, access: sharing,
                device: .init(
                    id: deviceID, name: name, participant: { try await sharing.currentParticipantID(spaceID: spaceID) }
                )), now: Date.init)
    }

    static func attachmentSource(spaceID: SpaceID, root: URL) throws -> NativeRelatedAttachmentSource {
        let sharedZone = try NativeSpaceAccessDisk(root: root).read(spaceID: spaceID)?.sharedZone
        return .init(transport: CloudKitSyncTransport(sharedZone: sharedZone), keys: NativeSyncKeychain())
    }

    static func sharing(root: URL) -> NativeSharingService {
        NativeSharingService(
            services: .init(
                authority: CloudKitSharingAuthority(), crypto: CryptoKitSyncCrypto(), keys: NativeSyncKeychain(),
                state: NativeSyncStateDisk(root: root), access: NativeSpaceAccessDisk(root: root)))
    }
}
