import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativePlanningDraftMoveReviewTests {
    let fixture: NativeEntryFixture
    let timeZone = "UTC"

    init() throws { fixture = try NativeEntryFixture() }

    private func eur(_ text: String) throws -> Money { try Money(text, currency: .eur) }

    private func read(_ book: LedgerBook) throws -> FinancialEngineRead { try fixture.read(book) }

    private func budget(
        _ name: String, in book: LedgerBook
    ) throws -> (LedgerBook, NativeCashBudgetSource) {
        var input = NativeCashBudgetInput(
            spaceID: fixture.space, anchor: fixture.day, horizonEnd: try fixture.day.adding(days: 27))
        input.name = name; input.category = .named(name); input.currency = .eur; input.cycle = .weeks(1)
        input.rule.kind = .refill; input.rule.target = try eur("100")
        let prepared = try NativeCashBudgetPreparation.prepare(
            input, read: read(book), deviceID: fixture.device, at: fixture.instant)
        return (try book.applying(prepared.command, at: fixture.instant).book, prepared.source)
    }

    private func opened() throws -> LedgerBook {
        try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
    }

    private func proposal() throws -> (book: LedgerBook, input: NativeCashBudgetProposalInput) {
        let (book, _) = try budget("Food", in: opened())
        var input = try NativeCashBudgetProposalInput(
            currency: .eur, read: read(book), cutoff: fixture.day, timeZoneIdentifier: timeZone)
        input.selected = Set(input.lines.map(\.id))
        return (book, input)
    }

    private func moving() throws -> (book: LedgerBook, input: NativeCashBudgetMoveInput) {
        var (book, food) = try budget("Food", in: opened())
        var assignment = NativeCashBudgetAssignmentInput(
            budget: food, period: food.plan.periods[0], cutoff: fixture.day, timeZoneIdentifier: timeZone)
        assignment.source = .pool
        let assigned = try NativeCashBudgetAssignmentPreparation.prepare(
            assignment, amount: eur("100"), read: read(book), deviceID: fixture.device, at: fixture.instant)
        book = try book.applying(assigned.command, at: fixture.instant).book
        var input = NativeCashBudgetMoveInput(
            budget: food, period: food.plan.periods[0], allocation: assigned.review.allocation,
            cutoff: fixture.day, timeZoneIdentifier: timeZone)
        input.destinationBudget = food; input.destinationPeriod = food.plan.periods[1]
        return (book, input)
    }

    private func draft(_ content: NativePlanningDraftContent, book: LedgerBook) throws -> NativePlanningDraft {
        try NativePlanningDraft(content: content, source: read(book), inputLocaleIdentifier: "en_US")
    }

    @Test func aProposalReviewMatchesOnlyItsSelectedLinesCutoffAndClock() throws {
        let (book, input) = try proposal()
        let prepared = try NativeCashBudgetProposalPreparation.prepare(
            input, read: read(book), deviceID: fixture.device, at: fixture.instant)
        try NativePlanningDraftContent.cashProposal(input).requireMatchingReview(prepared.command)

        var unselected = input
        unselected.selected = []
        #expect(throws: DomainValidationError.conflict) {
            try NativePlanningDraftContent.cashProposal(unselected).requireMatchingReview(prepared.command)
        }
        let later = try NativeCashBudgetProposalInput(
            restoringOperationID: input.operationID, spaceID: input.spaceID, currency: input.currency,
            cutoff: fixture.day.adding(days: 1), timeZoneIdentifier: timeZone, lines: input.lines,
            selected: input.selected, allowPartial: false)
        #expect(throws: DomainValidationError.conflict) {
            try NativePlanningDraftContent.cashProposal(later).requireMatchingReview(prepared.command)
        }
        let otherClock = try NativeCashBudgetProposalInput(
            restoringOperationID: input.operationID, spaceID: input.spaceID, currency: input.currency,
            cutoff: input.cutoff, timeZoneIdentifier: "Europe/Berlin", lines: input.lines,
            selected: input.selected, allowPartial: false)
        #expect(throws: DomainValidationError.conflict) {
            try NativePlanningDraftContent.cashProposal(otherClock).requireMatchingReview(prepared.command)
        }
    }

    @Test func aProposalDraftKeepsItsLinesAndCutoffButAcceptsANewSelection() throws {
        let (book, input) = try proposal()
        let original = try draft(.cashProposal(input), book: book)
        var edited = original
        var narrowed = input
        narrowed.allowPartial = true
        narrowed.selected = []
        edited.content = .cashProposal(narrowed)
        try edited.requireContinuation(of: original)
        let later = try NativeCashBudgetProposalInput(
            restoringOperationID: input.operationID, spaceID: input.spaceID, currency: input.currency,
            cutoff: fixture.day.adding(days: 1), timeZoneIdentifier: timeZone, lines: input.lines,
            selected: input.selected, allowPartial: false)
        var moved = original
        moved.content = .cashProposal(later)
        #expect(throws: DomainValidationError.conflict) { try moved.requireContinuation(of: original) }
        let emptied = try NativeCashBudgetProposalInput(
            restoringOperationID: input.operationID, spaceID: input.spaceID, currency: input.currency,
            cutoff: input.cutoff, timeZoneIdentifier: timeZone, lines: [], selected: [], allowPartial: false)
        var dropped = original
        dropped.content = .cashProposal(emptied)
        #expect(throws: DomainValidationError.conflict) { try dropped.requireContinuation(of: original) }
    }

    @Test func aMoveReviewMatchesItsAllocationDestinationAndClock() throws {
        let (book, input) = try moving()
        let prepared = try NativeCashBudgetMovePreparation.prepare(
            input, amount: eur("40"), read: read(book), deviceID: fixture.device, at: fixture.instant)
        try NativePlanningDraftContent.cashMove(input, amountText: "40").requireMatchingReview(prepared.command)

        var elsewhere = input
        elsewhere.destinationPeriod = input.budget.plan.periods[2]
        #expect(throws: DomainValidationError.conflict) {
            try NativePlanningDraftContent.cashMove(elsewhere, amountText: "40").requireMatchingReview(prepared.command)
        }
        var confirmed = input
        confirmed.confirmedProtectedRelease = true
        #expect(throws: DomainValidationError.conflict) {
            try NativePlanningDraftContent.cashMove(confirmed, amountText: "40").requireMatchingReview(prepared.command)
        }
        let otherClock = try NativeCashBudgetMoveInput(
            restoringUseID: input.useID, destinationAllocationID: input.destinationAllocationID,
            operationID: input.operationID, budget: input.budget, period: input.period, allocation: input.allocation,
            cutoff: input.cutoff, timeZoneIdentifier: "Europe/Berlin", destinationBudget: input.destinationBudget,
            destinationPeriod: input.destinationPeriod, confirmedProtectedRelease: false)
        #expect(throws: DomainValidationError.conflict) {
            try NativePlanningDraftContent.cashMove(otherClock, amountText: "40")
                .requireMatchingReview(prepared.command)
        }
        let sample = try proposal()
        let command = try NativeCashBudgetProposalPreparation.prepare(
            sample.input, read: read(sample.book), deviceID: fixture.device, at: fixture.instant
        ).command
        #expect(throws: DomainValidationError.conflict) {
            try NativePlanningDraftContent.cashMove(input, amountText: "40").requireMatchingReview(command)
        }
    }

    @Test func aMoveDraftKeepsItsSourceAndCutoffButAcceptsANewDestinationAndAmount() throws {
        let (book, input) = try moving()
        let original = try draft(.cashMove(input, amountText: "40"), book: book)
        var edited = original
        var redirected = input
        redirected.destinationPeriod = input.budget.plan.periods[2]
        edited.content = .cashMove(redirected, amountText: "25")
        try edited.requireContinuation(of: original)
        let later = try NativeCashBudgetMoveInput(
            restoringUseID: input.useID, destinationAllocationID: input.destinationAllocationID,
            operationID: input.operationID, budget: input.budget, period: input.period, allocation: input.allocation,
            cutoff: fixture.day.adding(days: 1), timeZoneIdentifier: timeZone,
            destinationBudget: input.destinationBudget, destinationPeriod: input.destinationPeriod,
            confirmedProtectedRelease: false)
        var moved = original
        moved.content = .cashMove(later, amountText: "40")
        #expect(throws: DomainValidationError.conflict) { try moved.requireContinuation(of: original) }
        let reallocated = try NativeCashBudgetMoveInput(
            restoringUseID: input.useID, destinationAllocationID: .init(), operationID: input.operationID,
            budget: input.budget, period: input.period, allocation: input.allocation, cutoff: input.cutoff,
            timeZoneIdentifier: timeZone, destinationBudget: input.destinationBudget,
            destinationPeriod: input.destinationPeriod, confirmedProtectedRelease: false)
        var changed = original
        changed.content = .cashMove(reallocated, amountText: "40")
        #expect(throws: DomainValidationError.conflict) { try changed.requireContinuation(of: original) }
    }
}
