import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativePlanningContinuationBoundaryTests {
    @Test(arguments: NativePlanningDraftBoundaryFixture.families)
    func unpreparedInputCanBeCorrectedButCannotChangeItsOwner(family: String) throws {
        let sample = try NativePlanningDraftBoundaryFixture.make(family)
        let original = try sample.draft()
        var corrected = original
        corrected.content = NativePlanningDraftBoundaryFixture.changedRaw(original.content)
        try corrected.requireContinuation(of: original)
        #expect(corrected.content != original.content)
        var retargeted = original
        retargeted.content = try NativePlanningDraftBoundaryFixture.changedOwner(original.content)
        #expect(retargeted.content.operationID == original.content.operationID)
        #expect(throws: DomainValidationError.conflict) { try retargeted.requireContinuation(of: original) }
        #expect(throws: DomainValidationError.conflict) { try retargeted.content.requireMatchingReview(sample.command) }
    }

    @Test(arguments: NativePlanningDraftBoundaryFixture.families)
    func attachingTheOriginalReviewFreezesInputsAndTheReceiptPointer(family: String) throws {
        let sample = try NativePlanningDraftBoundaryFixture.make(family)
        let original = try sample.draft()
        var prepared = original
        prepared.preparedReference = try .init(
            operationID: sample.command.identity.operationID,
            payloadDigest: sample.command.identity.payloadDigest)
        try prepared.requireContinuation(of: original)
        try prepared.requireContinuation(of: prepared)
        var changed = prepared
        changed.content = NativePlanningDraftBoundaryFixture.changedRaw(prepared.content)
        #expect(throws: DomainValidationError.conflict) { try changed.requireContinuation(of: prepared) }
        changed = prepared; changed.preparedReference = nil
        #expect(throws: DomainValidationError.conflict) { try changed.requireContinuation(of: prepared) }
        changed.preparedReference = try .init(
            operationID: sample.command.identity.operationID, payloadDigest: "different-payload")
        #expect(throws: DomainValidationError.conflict) { try changed.requireContinuation(of: prepared) }
    }

    @Test func restoringOneDraftCannotReplaceItsStoredProvenanceOrRevision() throws {
        let sample = try NativePlanningDraftBoundaryFixture.make("budget")
        let original = try sample.draft()
        let changes = [
            try NativePlanningDraftBoundaryFixture.copy(original, id: UUID()),
            try NativePlanningDraft(
                id: original.id, sourceBasis: original.sourceBasis,
                units: Array(original.units.prefix(1)), content: original.content,
                inputLocaleIdentifier: original.inputLocaleIdentifier, revision: original.revision,
                preparedReference: nil),
            try NativePlanningDraftBoundaryFixture.copy(original, locale: "ru_RU"),
            try NativePlanningDraftBoundaryFixture.copy(original, revision: original.revision.advanced()),
        ]
        for changed in changes {
            #expect(throws: DomainValidationError.conflict) { try changed.requireContinuation(of: original) }
        }
        for field in ["store", "principal", "access", "generation"] {
            let basis = try NativePlanningDraftBoundaryFixture.changedBasis(original.sourceBasis, field: field)
            let changed = try NativePlanningDraftBoundaryFixture.copy(original, basis: basis)
            #expect(throws: DomainValidationError.conflict) { try changed.requireContinuation(of: original) }
        }
    }

    @Test(arguments: NativePlanningDraftBoundaryFixture.families)
    func newerAcceptedGenerationAllowsRawRecoveryButNotAStoredOriginChange(family: String) throws {
        let sample = try NativePlanningDraftBoundaryFixture.make(family)
        let draft = try sample.draft()
        let accepted = try sample.read.ledger.applying(sample.command, at: sample.fixture.instant)
        let newer = try sample.fixture.read(accepted.book)
        #expect(newer.basis.storeGeneration > draft.sourceBasis.storeGeneration)
        try draft.requireSameOrigin(newer)
        for field in ["store", "principal", "access"] {
            let changed = try NativePlanningDraftBoundaryFixture.changedBasis(newer.basis, field: field)
            let otherRead = try FinancialEngineRead(ledger: newer.ledger, basis: changed)
            #expect(throws: DomainValidationError.conflict) { try draft.requireSameOrigin(otherRead) }
        }
        let other = try NativeEntryFixture()
        #expect(throws: DomainValidationError.conflict) {
            try draft.requireSameOrigin(other.read(LedgerBook(spaceID: other.space)))
        }
    }

    @Test func anotherClosedFamilyCannotKeepTheSameRawOperationIdentity() throws {
        let sample = try NativePlanningDraftBoundaryFixture.make("budget")
        let original = try sample.draft()
        let goal = try NativeGoalInput(
            restoringGoalID: .init(), targetID: .init(),
            operationID: original.content.operationID, spaceID: sample.fixture.space,
            original: nil, name: "Trip", currency: .eur, deadline: nil)
        var changed = original
        changed.content = .goal(
            goal, amountText: "300", deadlineEnabled: false, deadlineDate: sample.fixture.day,
            extras: .init(reserveText: "", monthlyText: "", monthlyEnabled: false))
        #expect(throws: DomainValidationError.conflict) { try changed.requireContinuation(of: original) }
    }
}
