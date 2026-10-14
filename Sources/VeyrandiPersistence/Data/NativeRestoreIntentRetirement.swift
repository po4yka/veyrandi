import Foundation
import SwiftData
import VeyrandiApplication
import VeyrandiCore

extension SwiftDataLocalDataRegistry {
    func retireRestoreInputs(book: NativeLocalBook, registry: NativeLocalRegistryContents) throws {
        try retireStagingForSource(book, current: registry)
        guard FileManager.default.fileExists(atPath: restoreIntentsURL.path) else { return }
        try cleanupObserver?(restoreIntentsURL)
        let context = try NativeRestoreIntentDisk.context(url: restoreIntentsURL, allowsSave: storageAllowsSave)
        let retiredOperations = Set(registry.retiredRestores.map { $0.operationID.uuidString })
        for record in try NativeRestoreIntentDisk.records(context, basis: registry.read.basis) {
            guard let intent = try NativeRestoreIntentDisk.value(record) else { continue }
            if intent.sourceSpaceID == book.spaceID || retiredOperations.contains(record.operationKey) {
                record.protectedInput = nil
            }
        }
        do { try Task.checkCancellation(); try context.save() } catch { context.rollback(); throw error }
    }
}
