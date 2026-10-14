import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativePlanningDraftReviewBoundaryTests {
    @Test(arguments: NativePlanningDraftBoundaryFixture.families)
    func allClosedIntentsMatchTheirRealPreparedCommandAndAcceptedEffect(family: String) throws {
        let sample = try NativePlanningDraftBoundaryFixture.make(family)
        let draft = try sample.draft()
        try draft.content.requireMatchingReview(sample.command)
        let accepted = try sample.read.ledger.applying(sample.command, at: sample.fixture.instant)
        #expect(!accepted.replayed)
        #expect(accepted.book.journal.last?.command == sample.command)
        #expect(accepted.book.generation > sample.read.ledger.generation)
    }
    @Test(arguments: NativePlanningDraftBoundaryFixture.families)
    func anotherOperationAnotherOwnerFamilyAndExtraOperationsCannotReplaceRawIntent(family: String) throws {
        let sample = try NativePlanningDraftBoundaryFixture.make(family)
        let command = sample.command
        let otherOperation = try LedgerCommand(
            identity: .init(payloadDigest: command.identity.payloadDigest), operations: command.operations,
            authorDeviceID: command.authorDeviceID)
        #expect(throws: DomainValidationError.conflict) { try sample.content.requireMatchingReview(otherOperation) }
        let compound = try LedgerCommand(
            identity: command.identity, operations: command.operations + [.unit(sample.fixture.sourceUnit)],
            authorDeviceID: command.authorDeviceID)
        #expect(throws: DomainValidationError.conflict) { try sample.content.requireMatchingReview(compound) }
        let other = try NativePlanningDraftBoundaryFixture.make(family == "goal" ? "budget" : "goal")
        let wrongFamily = try LedgerCommand(
            identity: command.identity, operations: other.command.operations, authorDeviceID: command.authorDeviceID)
        #expect(throws: DomainValidationError.conflict) { try sample.content.requireMatchingReview(wrongFamily) }
    }
    @Test(arguments: ["goalAssignment", "cashAssignment", "consumed", "released"])
    func validCanonicalClockAliasesKeepAnAcceptedIntentReviewable(family: String) throws {
        let sample = try NativePlanningDraftBoundaryFixture.make(family, zone: "UTC")
        _ = try sample.read.ledger.applying(sample.command, at: sample.fixture.instant)
        try sample.content.requireMatchingReview(sample.command)
    }
    @Test(arguments: ["goalAssignment", "cashAssignment", "consumed", "released"])
    func anInvalidOrDifferentClockCannotSubstituteTheReviewedCutoff(family: String) throws {
        let sample = try NativePlanningDraftBoundaryFixture.make(family)
        for zone in ["not/a/timezone", "Asia/Tbilisi"] {
            let changed = try changedClock(sample.content, to: zone)
            #expect(throws: DomainValidationError.conflict) { try changed.requireMatchingReview(sample.command) }
        }
    }

    private func changedClock(
        _ content: NativePlanningDraftContent, to zone: String
    ) throws -> NativePlanningDraftContent {
        switch content {
        case .goalAssignment(let input, let amount):
            return .goalAssignment(
                try .init(
                    restoringAllocationID: input.allocationID, operationID: input.operationID,
                    goal: input.goal, cutoff: input.cutoff, timeZoneIdentifier: zone, source: input.source),
                amountText: amount)
        case .cashAssignment(let input, let amount):
            return .cashAssignment(
                try .init(
                    restoringAllocationID: input.allocationID, operationID: input.operationID,
                    budget: input.budget, period: input.period, cutoff: input.cutoff,
                    timeZoneIdentifier: zone, source: input.source), amountText: amount)
        case .cashUse(let input, let amount):
            return .cashUse(
                try .init(
                    restoringUseID: input.useID, operationID: input.operationID, budget: input.budget,
                    period: input.period, allocation: input.allocation, cutoff: input.cutoff,
                    timeZoneIdentifier: zone, choice: input.choice), amountText: amount)
        default: throw DomainValidationError.invalidState("test clock intent")
        }
    }
}
