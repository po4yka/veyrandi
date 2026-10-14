import Foundation
import VeyrandiApplication
import VeyrandiCore

actor ExportPresentationRegistry: NativeLocalDataRegistry {
    private var value: NativeLocalRegistryRead
    init(book: NativeLocalBook, owner: EntityID<LocalIdentity>) throws {
        value = try .init(
            basis: .init(storeID: UUID(), principal: owner, revision: .initial), books: [book],
            selectedSpaceID: book.spaceID)
    }
    func read() -> NativeLocalRegistryRead { value }
    func publish(_ read: NativeLocalRegistryRead) { value = read }
    func advanceRevision() throws {
        value = try .init(
            basis: .init(
                storeID: value.basis.storeID, principal: value.basis.principal,
                revision: value.basis.revision.advanced()),
            books: value.books, selectedSpaceID: value.selectedSpaceID)
    }
    func restore(_ review: NativeReviewedLocalRestore, at instant: Date) throws -> NativeLocalRestoreAcceptance {
        throw ExportPresentationFailure.unavailable
    }
    func lookup(operationID: UUID) -> NativeLocalRestoreLookup? { nil }
    func importedSources(spaceID: SpaceID) -> [NativeDataOriginalSource] { [] }
    func prepareSelection(spaceID: SpaceID, source: CalculationReadBasis) throws -> NativeReviewedLocalBookSelection {
        throw ExportPresentationFailure.unavailable
    }
    func select(
        _ review: NativeReviewedLocalBookSelection, at instant: Date
    ) throws -> NativeLocalBookSelectionAcceptance { throw ExportPresentationFailure.unavailable }
    func selectionReceipt(operationID: UUID) -> NativeLocalBookSelectionReceipt? { nil }
    func prepareDeletion(
        source: CalculationReadBasis, replacementSpaceID: SpaceID?
    ) throws -> NativeReviewedLocalBookDeletion { throw ExportPresentationFailure.unavailable }
    func delete(
        _ review: NativeReviewedLocalBookDeletion, at instant: Date
    ) throws -> NativeLocalBookDeletionAcceptance { throw ExportPresentationFailure.unavailable }
    func deletionReceipt(operationID: UUID) -> NativeLocalBookDeletionReceipt? { nil }
    func prepareCreation(name: String) throws -> NativeReviewedLocalBookCreation {
        throw ExportPresentationFailure.unavailable
    }
    func create(
        _ review: NativeReviewedLocalBookCreation, at instant: Date
    ) throws -> NativeLocalBookCreationAcceptance { throw ExportPresentationFailure.unavailable }
    func creationReceipt(operationID: UUID) -> NativeLocalBookCreationLookup? { nil }
}

actor ExportEmptyInputs {}
extension ExportEmptyInputs: NativeEntryDraftStore, NativePlanningDraftStore, NativeAnalysisHistoryStore {
    func read(spaceID: SpaceID) -> [NativeEntryDraft] { [] }
    func read(spaceID: SpaceID) -> [NativePlanningDraft] { [] }
    func read(spaceID: SpaceID) -> [NativeReviewedLedgerCommand] { [] }
    func save(_ draft: NativeEntryDraft) throws { throw ExportPresentationFailure.unavailable }
    func remove(id: UUID, spaceID: SpaceID) throws { throw ExportPresentationFailure.unavailable }
    func save(_ draft: NativePlanningDraft, expectedRevision: Revision) throws -> NativePlanningDraft {
        throw ExportPresentationFailure.unavailable
    }
    func discard(_ draft: NativePlanningDraft, expectedRevision: Revision) throws {
        throw ExportPresentationFailure.unavailable
    }
    func records(spaceID: SpaceID, principal: EntityID<LocalIdentity>, storeID: UUID) -> [NativeAnalysisRecord] { [] }
    func save(_ record: NativeAnalysisRecord, expectedRevision: Revision?) throws -> NativeAnalysisRecord {
        throw ExportPresentationFailure.unavailable
    }
    func lookup(operationID: UUID, spaceID: SpaceID) -> NativeReviewedLedgerCommand? { nil }
    func retain(_ review: NativeReviewedLedgerCommand) throws { throw ExportPresentationFailure.unavailable }
    func acknowledge(_ review: NativeReviewedLedgerCommand, accepted: FinancialEngineRead) throws {
        throw ExportPresentationFailure.unavailable
    }
    func cancelledCommands(spaceID: SpaceID) -> [NativeCancelledLedgerCommand] { [] }
}

extension ExportEmptyInputs: NativeLedgerCommandReviewStore, NativeCancelledLedgerCommandReading {}
