import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativePlanningCompositionBoundaryTests {
    @Test func namedCashOwnerCannotReplaceItsCategoryCreationWithAnotherTargetOperation() throws {
        let sample = try NativePlanningDraftBoundaryFixture.make("cashNamed")
        let target = try #require(
            sample.command.operations.first { if case .fundingTarget = $0 { true } else { false } })
        let budget = try #require(sample.command.operations.first { if case .budget = $0 { true } else { false } })
        let wrong = try LedgerCommand(
            identity: sample.command.identity, operations: [target, target, budget],
            authorDeviceID: sample.command.authorDeviceID)
        #expect(throws: DomainValidationError.conflict) { try sample.content.requireMatchingReview(wrong) }
    }
}
