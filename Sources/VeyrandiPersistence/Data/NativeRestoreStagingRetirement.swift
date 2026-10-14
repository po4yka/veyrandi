import Foundation
import SwiftData
import VeyrandiApplication
import VeyrandiCore

extension SwiftDataLocalDataRegistry {
    func retireStaging(operationID: UUID, digest: Data, current: NativeLocalRegistryContents) throws {
        let context = makeContext()
        guard
            let record = try context.fetch(FetchDescriptor<StoredNativeRestoreStaging>())
                .first(where: { $0.operationKey == operationID.uuidString })
        else { return }
        let binding = try requireStagingBinding(record, current: current)
        guard binding.digest == digest else { throw DomainValidationError.conflict }
        try removeReservedDirectories(binding, bytes: record.binding, current: current)
        context.delete(record)
        do { try Task.checkCancellation(); try context.save() } catch { context.rollback(); throw error }
    }

    func retireStagingForSource(_ book: NativeLocalBook, current: NativeLocalRegistryContents) throws {
        let context = makeContext()
        let retired = Set(current.retiredRestores.map(\.operationID))
        for record in try context.fetch(FetchDescriptor<StoredNativeRestoreStaging>()) {
            let binding = try requireStagingBinding(record, current: current)
            guard binding.sourceSpaceID == book.spaceID.rawValue || retired.contains(binding.operationID) else {
                continue
            }
            try removeReservedDirectories(binding, bytes: record.binding, current: current)
            context.delete(record)
        }
        do { try Task.checkCancellation(); try context.save() } catch { context.rollback(); throw error }
    }

    private func requireStagingBinding(
        _ record: StoredNativeRestoreStaging, current: NativeLocalRegistryContents
    ) throws -> NativeRestoreStagingBinding {
        guard record.binding.count <= 64 * 1024 else { throw LedgerPersistenceError.invalidArchive }
        let binding = try JSONDecoder().decode(NativeRestoreStagingBinding.self, from: record.binding)
        guard binding.format == "veyrandi-native-restore-staging", try binding.encoded() == record.binding,
            binding.operationID.uuidString == record.operationKey,
            binding.registryStoreID == current.read.basis.storeID,
            binding.principal == current.read.basis.principal.rawValue,
            !binding.destinations.isEmpty,
            Set(binding.destinations.map(\.directoryID)).count == binding.destinations.count,
            Set(binding.destinations.map(\.spaceID)).count == binding.destinations.count,
            Set(binding.destinations.map(\.storeID)).count == binding.destinations.count
        else { throw LedgerPersistenceError.invalidArchive }
        return binding
    }

    private func removeReservedDirectories(
        _ binding: NativeRestoreStagingBinding, bytes: Data, current: NativeLocalRegistryContents
    ) throws {
        guard
            binding.destinations.allSatisfy({ target in
                !current.read.books.contains(where: { book in
                    if case .restored(let directoryID) = book.location, directoryID == target.directoryID {
                        return true
                    }
                    return book.spaceID.rawValue == target.spaceID || book.storeID == target.storeID
                })
            })
        else { throw DomainValidationError.conflict }
        for destination in binding.destinations {
            let directory = root.appending(
                path: "books/\(destination.directoryID.uuidString)", directoryHint: .isDirectory)
            try cleanupObserver?(directory)
            try NativeRestoreStagingDisk.remove(directory: directory, binding: bytes)
        }
    }
}
