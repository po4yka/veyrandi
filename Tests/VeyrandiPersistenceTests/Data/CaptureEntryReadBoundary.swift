import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

/// Controlled scheduling only; reads and changes use the fixture's real disk stores.
actor CaptureEntryReadBoundary: NativeEntryDraftStore {
    enum Mode: Sendable { case changedInput, failedRead, changedLedger }
    let fixture: NativeCaptureFixture
    let mode: Mode
    let review: NativeReviewedLedgerCommand
    private var reads = 0
    init(fixture: NativeCaptureFixture, mode: Mode, review: NativeReviewedLedgerCommand) {
        self.fixture = fixture; self.mode = mode; self.review = review
    }
    func read(spaceID: SpaceID) async throws -> [NativeEntryDraft] {
        reads += 1
        if reads == 2 {
            switch mode {
            case .failedRead: throw CaptureReadFailure.interrupted
            case .changedInput:
                guard var draft = try await fixture.inputStores.entry.read(spaceID: spaceID).first else {
                    throw DomainValidationError.invalidState("missing actual draft")
                }
                draft.amountText = "15,"
                try await fixture.inputStores.entry.save(draft)
            case .changedLedger:
                let source = try await fixture.disk.repository.read(spaceID: spaceID)
                _ = try await fixture.disk.repository.commit(
                    review.command, expectedBasis: source.basis, at: fixture.instant.addingTimeInterval(1))
            }
        }
        return try await fixture.inputStores.entry.read(spaceID: spaceID)
    }
    func save(_ draft: NativeEntryDraft) async throws { try await fixture.inputStores.entry.save(draft) }
    func remove(id: UUID, spaceID: SpaceID) async throws {
        try await fixture.inputStores.entry.remove(id: id, spaceID: spaceID)
    }
}

enum CaptureReadFailure: Error { case interrupted }
