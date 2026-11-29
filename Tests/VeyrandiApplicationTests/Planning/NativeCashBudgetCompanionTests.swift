import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeCashBudgetCompanionTests {
    let fixture: NativeEntryFixture
    let timeZone = "UTC"

    init() throws { fixture = try NativeEntryFixture() }

    private func eur(_ text: String) throws -> Money { try Money(text, currency: .eur) }

    private func basis(_ book: LedgerBook) throws -> FinancialEngineRead { try fixture.read(book) }

    private func opened() throws -> LedgerBook {
        try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
    }

    private func budget(_ name: String, in book: LedgerBook) throws -> (LedgerBook, NativeCashBudgetSource) {
        var input = NativeCashBudgetInput(
            spaceID: fixture.space, anchor: fixture.day, horizonEnd: try fixture.day.adding(days: 27))
        input.name = name; input.category = .named(name); input.currency = .eur; input.cycle = .weeks(1)
        let prepared = try NativeCashBudgetPreparation.prepare(
            input, read: basis(book), deviceID: fixture.device, at: fixture.instant)
        return (try book.applying(prepared.command, at: fixture.instant).book, prepared.source)
    }

    private func assign(
        _ source: NativeCashBudgetSource, amount: String, in book: LedgerBook
    ) throws -> (LedgerBook, FundingAllocation) {
        var input = NativeCashBudgetAssignmentInput(
            budget: source, period: source.plan.periods[0], cutoff: fixture.day, timeZoneIdentifier: timeZone)
        input.source = .pool
        let prepared = try NativeCashBudgetAssignmentPreparation.prepare(
            input, amount: eur(amount), read: basis(book), deviceID: fixture.device, at: fixture.instant)
        return (try book.applying(prepared.command, at: fixture.instant).book, prepared.review.allocation)
    }

    private func move(_ source: NativeCashBudgetSource, allocation: FundingAllocation) -> NativeCashBudgetMoveInput {
        var input = NativeCashBudgetMoveInput(
            budget: source, period: source.plan.periods[0], allocation: allocation, cutoff: fixture.day,
            timeZoneIdentifier: timeZone)
        input.destinationBudget = source; input.destinationPeriod = source.plan.periods[1]
        return input
    }

    private func funded() throws -> (LedgerBook, NativeCashBudgetSource, FundingAllocation) {
        let (book, source) = try budget("Food", in: opened())
        let (assigned, allocation) = try assign(source, amount: "100", in: book)
        return (assigned, source, allocation)
    }

    private func archived(_ target: FundingTarget) throws -> FundingTarget {
        let metadata = try RecordMetadata(
            spaceID: target.metadata.spaceID, createdAt: target.metadata.createdAt, state: .archived)
        return try FundingTarget(id: target.id, metadata: metadata, name: target.name, definition: target.definition)
    }

    @Test func aValidSourceIsKeptAndAMismatchedTargetIsRefused() throws {
        let (_, source) = try budget("Food", in: opened())
        let kept = NativeCashBudgetSource.ifValid(plan: source.plan, target: source.target, category: source.category)
        #expect(kept == source)
        let other = try FundingTarget(
            metadata: source.target.metadata, name: source.target.name, definition: source.target.definition)
        #expect(
            NativeCashBudgetSource.ifValid(plan: source.plan, target: other, category: source.category) == nil)
    }

    @Test func editingAndFreshReviewKeepTheSourceAndRefuseAnArchivedTarget() throws {
        let (_, source) = try budget("Food", in: opened())
        let input = try #require(NativeCashBudgetInput.editingIfAvailable(source))
        #expect(input.original == source && input.budgetID == source.plan.budget.id)
        let fresh = try #require(input.startingFreshReviewIfAvailable())
        #expect(fresh.budgetID == input.budgetID && fresh.original == source)
        let gone = try NativeCashBudgetSource(
            plan: source.plan, target: archived(source.target), category: source.category)
        #expect(NativeCashBudgetInput.editingIfAvailable(gone) == nil)
    }

    @Test func aFreshMoveReviewMatchesTheThrowingCallAndRefusesAGoneSource() throws {
        let (book, source, allocation) = try funded()
        let input = move(source, allocation: allocation)
        let later = try fixture.day.adding(days: 1)
        let expected = try input.startingFreshReview(
            read: basis(book), cutoff: later, timeZoneIdentifier: timeZone)
        let fresh = try #require(
            input.startingFreshReviewIfAvailable(
                read: basis(book), cutoff: later, timeZoneIdentifier: timeZone))
        #expect(fresh.allocation == expected.allocation && fresh.cutoff == expected.cutoff)
        #expect(
            input.startingFreshReviewIfAvailable(
                read: try basis(opened()), cutoff: later, timeZoneIdentifier: timeZone) == nil)
    }

    @Test func aMovePreviewMatchesTheThrowingCallAndRefusesTooMuch() throws {
        let (book, source, allocation) = try funded()
        let input = move(source, allocation: allocation)
        let expected = try NativeCashBudgetMovePreparation.preview(input, amount: eur("40"), read: basis(book))
        let preview = NativeCashBudgetMovePreparation.previewIfAvailable(
            input, amount: try eur("40"), read: try basis(book))
        #expect(preview == expected)
        #expect(
            NativeCashBudgetMovePreparation.previewIfAvailable(input, amount: try eur("500"), read: try basis(book))
                == nil)
    }

    @Test func aProposalInputAndItsRowsMatchTheThrowingCalls() throws {
        let (book, _, _) = try funded()
        let read = try basis(book)
        let expected = try NativeCashBudgetProposalInput(
            currency: .eur, read: read, cutoff: fixture.day, timeZoneIdentifier: timeZone)
        let input = try #require(
            NativeCashBudgetProposalInput.ifAvailable(
                currency: .eur, read: read, cutoff: fixture.day, timeZoneIdentifier: timeZone))
        #expect(input.lines.map(\.id) == expected.lines.map(\.id))
        let rows = NativeCashBudgetProposalPreparation.previewIfAvailable(input, read: read)
        #expect(rows == (try NativeCashBudgetProposalPreparation.preview(input, read: read)))
    }

    @Test func theFundingRunPoolAndRemainingMatchTheThrowingCalls() throws {
        let (book, _, allocation) = try funded()
        let read = try basis(book)
        let run = try #require(NativeCashBudgetFunding.runIfAvailable(currency: .eur, read: read, cutoff: fixture.day))
        #expect(run == (try NativeCashBudgetFunding.run(currency: .eur, read: read, cutoff: fixture.day)))
        let pool = NativeCashBudgetPool.makeIfAvailable(run: run, book: book)
        #expect(pool == (try NativeCashBudgetPool.make(run: run, book: book)))
        #expect(allocation.remainingIfAvailable(after: []) == (try allocation.remaining(after: [])))
    }
}
