import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeBudgetAnalysisTests {
    @Test func acceptedPlanCalculatesAndCapturedOldPlanCannotBeMixedWithCorrection() throws {
        let space = SpaceID()
        let instant = Date(timeIntervalSince1970: 1_790_208_000)
        let day = try FinancialDate(year: 2026, month: 9, day: 24)
        var input = NativeBudgetInput(spaceID: space, anchor: day, horizonEnd: try day.adding(days: 27))
        input.name = "Fortnight"; input.currency = .eur; input.cycle = .weeks(2)
        let prepared = try NativeBudgetPreparation.prepare(
            input, amounts: .init(limit: Money("150", currency: .eur)),
            read: read(LedgerBook(spaceID: space)), deviceID: UUID(), at: instant)
        let accepted = try LedgerBook(spaceID: space).applying(prepared.command, at: instant).book
        let original = try #require(accepted.planning.budgets.first)
        let result = try NativeBudgetAnalysis.evaluate(original, read: read(accepted), cutoff: day)
        let first = try #require(result.calculation.value?.first)
        let expected = try ExactRational(ExactDecimal("150"))
        #expect(first.spending.value == .zero)
        #expect(first.remaining?.value == expected)
        var edit = try NativeBudgetInput(editing: original)
        edit.name = "Corrected"
        let correction = try NativeBudgetPreparation.prepare(
            edit, amounts: .init(limit: Money("200", currency: .eur)),
            read: read(accepted), deviceID: UUID(), at: instant.addingTimeInterval(1))
        let changed = try accepted.applying(correction.command, at: instant.addingTimeInterval(1)).book
        #expect(throws: DomainValidationError.conflict) {
            try NativeBudgetAnalysis.evaluate(original, read: read(changed), cutoff: day)
        }
    }

    private func read(_ book: LedgerBook) throws -> FinancialEngineRead {
        let owner = try LocalIdentity(displayName: "Synthetic budget analysis owner")
        return try .init(
            ledger: book,
            basis: .init(
                spaceID: book.spaceID, principal: owner.id, storeID: UUID(),
                storeGeneration: book.generation, accessRevision: .init(spaceID: book.spaceID, generation: .initial)))
    }
}
