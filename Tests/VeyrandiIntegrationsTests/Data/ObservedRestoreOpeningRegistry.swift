import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

/// Records the public selection request; actual SwiftData adapters perform every read and write.
actor ObservedRestoreOpeningRegistry: NativeLocalDataRegistry {
    let current: SwiftDataLocalDataRegistry
    let firstSelection: SwiftDataLocalDataRegistry
    private(set) var selections: [NativeReviewedLocalBookSelection] = []
    init(current: SwiftDataLocalDataRegistry, firstSelection: SwiftDataLocalDataRegistry) {
        self.current = current; self.firstSelection = firstSelection
    }
    func read() async throws -> NativeLocalRegistryRead { try await current.read() }
    func restore(_ review: NativeReviewedLocalRestore, at instant: Date) async throws -> NativeLocalRestoreAcceptance {
        try await current.restore(review, at: instant)
    }
    func lookup(operationID: UUID) async throws -> NativeLocalRestoreLookup? {
        try await current.lookup(operationID: operationID)
    }
    func importedSources(spaceID: SpaceID) async throws -> [NativeDataOriginalSource] {
        try await current.importedSources(spaceID: spaceID)
    }
    func prepareSelection(
        spaceID: SpaceID, source: CalculationReadBasis
    ) async throws -> NativeReviewedLocalBookSelection {
        try await current.prepareSelection(spaceID: spaceID, source: source)
    }
    func select(
        _ review: NativeReviewedLocalBookSelection, at instant: Date
    ) async throws -> NativeLocalBookSelectionAcceptance {
        selections.append(review)
        return try await (selections.count == 1 ? firstSelection : current).select(review, at: instant)
    }
    func selectionReceipt(operationID: UUID) async throws -> NativeLocalBookSelectionReceipt? {
        try await current.selectionReceipt(operationID: operationID)
    }
    func prepareDeletion(
        source: CalculationReadBasis, replacementSpaceID: SpaceID?
    ) async throws -> NativeReviewedLocalBookDeletion {
        try await current.prepareDeletion(source: source, replacementSpaceID: replacementSpaceID)
    }
    func delete(
        _ review: NativeReviewedLocalBookDeletion, at instant: Date
    ) async throws -> NativeLocalBookDeletionAcceptance { try await current.delete(review, at: instant) }
    func deletionReceipt(operationID: UUID) async throws -> NativeLocalBookDeletionReceipt? {
        try await current.deletionReceipt(operationID: operationID)
    }
    func prepareCreation(name: String) async throws -> NativeReviewedLocalBookCreation {
        try await current.prepareCreation(name: name)
    }
    func create(
        _ review: NativeReviewedLocalBookCreation, at instant: Date
    ) async throws -> NativeLocalBookCreationAcceptance { try await current.create(review, at: instant) }
    func creationReceipt(operationID: UUID) async throws -> NativeLocalBookCreationLookup? {
        try await current.creationReceipt(operationID: operationID)
    }
}
