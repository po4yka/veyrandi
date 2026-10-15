import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeGoalAnalysisTests {
    @Test func acceptedGoalUsesCurrentSharedTargetAndDoesNotInventFunding() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let owner = try LocalIdentity(displayName: "Synthetic goal owner")
        let store = UUID()
        func read(_ book: LedgerBook) throws -> FinancialEngineRead {
            try .init(
                ledger: book,
                basis: .init(
                    spaceID: book.spaceID, principal: owner.id, storeID: store, storeGeneration: book.generation,
                    accessRevision: .init(spaceID: book.spaceID, generation: .initial)))
        }
        var input = NativeGoalInput(spaceID: fixture.space)
        input.name = "Trip"; input.currency = .eur
        let prepared = try NativeGoalPreparation.prepare(
            input, amount: Money("300", currency: .eur), read: read(book), deviceID: fixture.device, at: fixture.instant
        )
        let saved = try book.applying(prepared.command, at: fixture.instant).book
        let evaluation = try NativeGoalAnalysis.evaluate(
            goalID: input.goalID, read: read(saved), cutoff: fixture.day, rates: [])
        let progress = try #require(evaluation.progress.value)
        let zero = ExactRational.zero
        let threeHundred = try ExactRational(ExactDecimal("300"))
        #expect(evaluation.progress.coverage == .complete)
        #expect(progress.funded.value == zero)
        #expect(progress.needed?.value == threeHundred)
        #expect(progress.ratio == zero)
        #expect(evaluation.source.goal.target.id == evaluation.source.target.id)
        var correction = try NativeGoalInput(editing: evaluation.source)
        correction.name = "Corrected trip"
        let edit = try NativeGoalPreparation.prepare(
            correction, amount: Money("400", currency: .eur), read: read(saved), deviceID: fixture.device,
            at: fixture.instant.addingTimeInterval(1))
        let corrected = try saved.applying(edit.command, at: fixture.instant.addingTimeInterval(1)).book
        let current = try NativeGoalAnalysis.evaluate(
            goalID: input.goalID, read: read(corrected), cutoff: fixture.day, rates: [])
        let fourHundred = try ExactRational(ExactDecimal("400"))
        #expect(current.progress.value?.needed?.value == fourHundred)
        let correctedRead = try read(corrected)
        #expect(current.progress.context.basis == correctedRead.basis)
        #expect(throws: DomainValidationError.conflict) {
            try evaluation.progress.requireCurrent(read(corrected).basis)
        }
        #expect(corrected.openings == book.openings)
        #expect(corrected.events == book.events)
    }
}
