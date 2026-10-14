import Foundation
import VeyrandiApplication
import VeyrandiCore

extension SwiftDataLocalDataRegistry {
    /// Every checked restore path observes the same durable cancellation, including direct reviewed restoration.
    func requireNotCancelledRestore(_ operationID: UUID, basis: NativeLocalRegistryContents) throws {
        guard FileManager.default.fileExists(atPath: restoreIntentsURL.path) else { return }
        let context = try NativeRestoreIntentDisk.context(url: restoreIntentsURL, allowsSave: storageAllowsSave)
        let records = try NativeRestoreIntentDisk.records(context, basis: basis.read.basis)
        guard !records.contains(where: { $0.operationKey == operationID.uuidString && $0.protectedInput == nil }) else {
            throw DomainValidationError.conflict
        }
    }
}
