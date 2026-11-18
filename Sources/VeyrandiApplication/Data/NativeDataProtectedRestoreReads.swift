import Foundation
import VeyrandiCore

extension NativeDataSnapshotService {
    func readProtectedRestores(
        spaceIDs: [SpaceID], registry: NativeLocalRegistryRead
    ) async throws -> [NativePendingRestoreEvidence] {
        let pending = try await restoreIntents.pendingRestores()
        guard Set(pending.map { $0.identity.operationID }).count == pending.count,
            pending.allSatisfy({
                $0.registryBasis.storeID == registry.basis.storeID
                    && $0.registryBasis.principal == registry.basis.principal
                    && $0.registryBasis.revision <= registry.basis.revision
            })
        else { throw DomainValidationError.conflict }
        let selected = Set(spaceIDs)
        // The archive keeps the evidence of each waiting restore, never the bytes of its backup.
        return pending.filter { $0.sourceSpaceID.map(selected.contains) ?? true }.sorted {
            $0.identity.operationID.uuidString < $1.identity.operationID.uuidString
        }.map(NativePendingRestoreEvidence.init)
    }
}
