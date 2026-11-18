import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// The fixture has 600 EUR of received cash in two accounts.
struct NativeCashBudgetFundingTests {
    let fixture: NativeEntryFixture
    let timeZone = "UTC"

    init() throws { fixture = try NativeEntryFixture() }

    private func eur(_ text: String) throws -> Money { try Money(text, currency: .eur) }

    private func basis(_ book: LedgerBook) throws -> FinancialEngineRead { try fixture.read(book) }

    private func opened() throws -> LedgerBook {
        try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
    }

    private func budget(
        _ name: String, in book: LedgerBook, days: Int = 27,
        rule: (inout NativeCashBudgetRule) throws -> Void = { _ in }
    ) throws -> (LedgerBook, NativeCashBudgetSource) {
        var input = NativeCashBudgetInput(
            spaceID: fixture.space, anchor: fixture.day, horizonEnd: try fixture.day.adding(days: days))
        input.name = name; input.category = .named(name); input.currency = .eur; input.cycle = .weeks(1)
        try rule(&input.rule)
        let prepared = try NativeCashBudgetPreparation.prepare(
            input, read: basis(book), deviceID: fixture.device, at: fixture.instant)
        return (try book.applying(prepared.command, at: fixture.instant).book, prepared.source)
    }

    private func assign(
        _ source: NativeCashBudgetSource, period: Int = 0, amount: String, in book: LedgerBook
    ) throws -> (LedgerBook, FundingAllocation) {
        var input = NativeCashBudgetAssignmentInput(
            budget: source, period: source.plan.periods[period], cutoff: fixture.day, timeZoneIdentifier: timeZone)
        input.source = .pool
        let prepared = try NativeCashBudgetAssignmentPreparation.prepare(
            input, amount: eur(amount), read: basis(book), deviceID: fixture.device, at: fixture.instant)
        return (try book.applying(prepared.command, at: fixture.instant).book, prepared.review.allocation)
    }

    private func proposal(_ book: LedgerBook) throws -> NativeCashBudgetProposalInput {
        var input = try NativeCashBudgetProposalInput(
            currency: .eur, read: basis(book), cutoff: fixture.day, timeZoneIdentifier: timeZone)
        input.selected = Set(input.lines.map(\.id))
        return input
    }

    private func move(
        _ source: NativeCashBudgetSource, allocation: FundingAllocation, to destination: NativeCashBudgetSource,
        period: Int
    ) -> NativeCashBudgetMoveInput {
        var input = NativeCashBudgetMoveInput(
            budget: source, period: source.plan.periods[0], allocation: allocation, cutoff: fixture.day,
            timeZoneIdentifier: timeZone)
        input.destinationBudget = destination; input.destinationPeriod = destination.plan.periods[period]
        return input
    }

    // MARK: Target rules

    @Test func eachRuleKindKeepsItsOwnAmountsThroughEditing() throws {
        let due = try fixture.day.adding(days: 20)
        let rules: [(NativeCashBudgetRule.Kind, ContributionPolicy, (inout NativeCashBudgetRule) throws -> Void)] = [
            (.refill, .topUp, { $0.target = try eur("300") }),
            (.fixed, .fixed(try eur("25")), { $0.contribution = try eur("25") }),
            (
                .recurring, .recurringContribution(try eur("25"), everyCycles: 2),
                {
                    $0.contribution = try eur("25"); $0.everyCycles = 2
                }
            ),
            (
                .byDate, .amountByDate(due),
                {
                    $0.target = try eur("300"); $0.dueDate = due
                }
            ),
        ]
        for (kind, policy, fill) in rules {
            let (_, source) = try budget("Rent", in: opened()) { rule in
                rule.kind = kind; rule.priority = 7; rule.minimumReserve = try eur("50")
                try fill(&rule)
            }
            #expect(source.target.definition.policy == policy)
            #expect(source.target.definition.priority == 7)
            #expect(source.target.definition.minimumReserve == (try eur("50")))
            #expect(source.target.definition.purpose == .envelope)
            let editing = try NativeCashBudgetInput(editing: source)
            #expect(editing.rule.kind == kind)
            #expect(editing.rule.priority == 7)
        }
    }

    @Test func aRuleWithoutItsAmountIsRefusedAndNothingIsGuessed() throws {
        let book = try opened()
        for kind in [NativeCashBudgetRule.Kind.refill, .fixed, .recurring, .byDate] {
            #expect(throws: DomainValidationError.self) {
                try budget("Rent", in: book) { $0.kind = kind }
            }
        }
    }

    @Test func protectedRuleProtectsEachAssignmentAndItsReleaseNeedsConfirmation() throws {
        let (book, source) = try budget("Reserve", in: opened()) { $0.protected = true }
        #expect(source.target.definition.purpose == .protectedReserve)
        let (assigned, allocation) = try assign(source, amount: "100", in: book)
        #expect(allocation.assignment.protected)
        var release = NativeCashBudgetUseInput(
            budget: source, period: source.plan.periods[0], allocation: allocation, cutoff: fixture.day,
            timeZoneIdentifier: timeZone)
        release.choice = .released(confirmedProtectedRelease: false)
        #expect(throws: DomainValidationError.self) {
            try NativeCashBudgetUsePreparation.prepare(
                release, amount: eur("10"), read: basis(assigned), deviceID: fixture.device, at: fixture.instant)
        }
    }

    // MARK: Funding proposals

    @Test func previewChangesNothingAndHigherPriorityIsFundedFirst() throws {
        var (book, food) = try budget("Food", in: opened()) {
            $0.kind = .refill; $0.target = try eur("400"); $0.priority = 1
        }
        let rent: NativeCashBudgetSource
        (book, rent) = try budget("Rent", in: book) {
            $0.kind = .refill; $0.target = try eur("300"); $0.priority = 9
        }
        var input = try proposal(book)
        input.allowPartial = true
        let rows = try NativeCashBudgetProposalPreparation.preview(input, read: basis(book))
        #expect(rows.map(\.line.source.target.id) == [rent.target.id, food.target.id])
        #expect(rows.map(\.suggested) == [try eur("300"), try eur("300")])
        #expect(rows.map(\.shortage) == [try eur("0"), try eur("100")])
        #expect(book.planning.allocations.isEmpty)
        input.allowPartial = false
        let whole = try NativeCashBudgetProposalPreparation.preview(input, read: basis(book))
        #expect(whole.map(\.suggested) == [try eur("300"), try eur("0")])
    }

    @Test func oneConfirmationWritesOnlySelectedAmountsAndReplayKeepsOneResult() throws {
        var (book, food) = try budget("Food", in: opened()) {
            $0.kind = .refill; $0.target = try eur("100")
        }
        let rent: NativeCashBudgetSource
        (book, rent) = try budget("Rent", in: book) {
            $0.kind = .refill; $0.target = try eur("200")
        }
        let holiday: NativeCashBudgetSource
        (book, holiday) = try budget("Holiday", in: book) {
            $0.kind = .refill; $0.target = try eur("50")
        }
        var input = try proposal(book)
        input.selected.remove(holiday.plan.budget.id)
        let prepared = try NativeCashBudgetProposalPreparation.prepare(
            input, read: basis(book), deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.command.identity.operationID == input.operationID)
        #expect(prepared.command.operations.count == 1)
        let accepted = try book.applying(prepared.command, at: fixture.instant)
        #expect(Set(accepted.book.planning.allocations.map(\.target.id)) == [food.target.id, rent.target.id])
        #expect(accepted.book.events == book.events)
        let replay = try accepted.book.applying(prepared.command, at: fixture.instant)
        #expect(replay.replayed)
        #expect(replay.book.planning.allocations == accepted.book.planning.allocations)
    }

    @Test func repeatedReviewOfAPaidSlotRequestsNothingForEachRuleKind() throws {
        let due = try fixture.day.adding(days: 20)
        let rules: [(inout NativeCashBudgetRule) throws -> Void] = [
            {
                $0.kind = .refill; $0.target = try eur("90")
            },
            {
                $0.kind = .fixed; $0.contribution = try eur("30")
            },
            {
                $0.kind = .recurring; $0.contribution = try eur("30"); $0.everyCycles = 2
            },
            {
                $0.kind = .byDate; $0.target = try eur("90"); $0.dueDate = due
            },
        ]
        for rule in rules {
            let (book, _) = try budget("Rent", in: opened(), rule: rule)
            let input = try proposal(book)
            #expect(input.lines.count == 1)
            let prepared = try NativeCashBudgetProposalPreparation.prepare(
                input, read: basis(book), deviceID: fixture.device, at: fixture.instant)
            let paid = try book.applying(prepared.command, at: fixture.instant).book
            #expect(try proposal(paid).lines.isEmpty)
            #expect(throws: DomainValidationError.conflict) {
                try NativeCashBudgetProposalPreparation.prepare(
                    input, read: basis(paid), deviceID: fixture.device, at: fixture.instant)
            }
        }
    }

    @Test func byDateRequestDividesTheNeedOverTheSlotsBeforeTheDueDate() throws {
        let due = try fixture.day.adding(days: 20)
        let (book, _) = try budget("Rent", in: opened()) {
            $0.kind = .byDate; $0.target = try eur("90"); $0.dueDate = due
        }
        #expect(try proposal(book).lines.map(\.requested) == [try eur("30")])
    }

    @Test func recurringRuleAsksOnlyInItsDueCycle() throws {
        let (book, source) = try budget("Rent", in: opened()) {
            $0.kind = .recurring; $0.contribution = try eur("30"); $0.everyCycles = 2
        }
        let run = try NativeCashBudgetFunding.run(currency: .eur, read: basis(book), cutoff: fixture.day)
        let requests = try source.plan.periods.map {
            try NativeCashBudgetFunding.request(source, period: $0, run: run)
        }
        #expect(requests == [try eur("30"), nil, try eur("30"), nil])
    }

    @Test func partlyPaidSlotAsksOnlyForTheRest() throws {
        var (book, source) = try budget("Rent", in: opened()) {
            $0.kind = .fixed; $0.contribution = try eur("30")
        }
        (book, _) = try assign(source, amount: "20", in: book)
        #expect(try proposal(book).lines.map(\.requested) == [try eur("10")])
    }

    @Test func fixedContributionKeepsItsAmountBelowTheTarget() throws {
        var (book, source) = try budget("Rent", in: opened()) {
            $0.kind = .fixed; $0.contribution = try eur("50"); $0.target = try eur("120")
        }
        (book, _) = try assign(source, amount: "100", in: book)
        let run = try NativeCashBudgetFunding.run(currency: .eur, read: basis(book), cutoff: fixture.day)
        #expect(try NativeCashBudgetFunding.request(source, period: source.plan.periods[1], run: run) == eur("50"))
    }

    @Test func refillAsksAgainAfterMoneyLeavesThePeriod() throws {
        var (book, source) = try budget("Rent", in: opened()) {
            $0.kind = .refill; $0.target = try eur("100")
        }
        let allocation: FundingAllocation
        (book, allocation) = try assign(source, amount: "100", in: book)
        #expect(try proposal(book).lines.isEmpty)
        let moved = try NativeCashBudgetMovePreparation.prepare(
            move(source, allocation: allocation, to: source, period: 1), amount: eur("40"), read: basis(book),
            deviceID: fixture.device, at: fixture.instant)
        book = try book.applying(moved.command, at: fixture.instant).book
        #expect(try proposal(book).lines.map(\.requested) == [try eur("40")])
    }

    @Test func aManualEnvelopeMakesNoRequest() throws {
        let (book, _) = try budget("Rent", in: opened())
        #expect(try proposal(book).lines.isEmpty)
    }

    private struct Shortage {
        let book: LedgerBook
        let food: NativeCashBudgetSource
        let allocation: FundingAllocation
        let rent: NativeCashBudgetSource
    }

    /// 600 is assigned, then a 50 expense leaves 550 of cash behind 600 of holds.
    private func shortage() throws -> Shortage {
        var (book, food) = try budget("Food", in: opened())
        let rent: NativeCashBudgetSource
        (book, rent) = try budget("Rent", in: book) {
            $0.kind = .refill; $0.target = try eur("10")
        }
        let allocation: FundingAllocation
        (book, allocation) = try assign(food, amount: "600", in: book)
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        draft.category = .init(spaceID: fixture.space, id: rent.category.id)
        let entry = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: eur("50")), read: basis(book), deviceID: fixture.device,
            instant: fixture.instant)
        return Shortage(
            book: try book.applying(entry.command, at: fixture.instant).book, food: food, allocation: allocation,
            rent: rent)
    }

    @Test func shortageSuggestsNoMoneyAndConfirmationIsRefused() throws {
        let book = try shortage().book
        let input = try proposal(book)
        let rows = try NativeCashBudgetProposalPreparation.preview(input, read: basis(book))
        #expect(rows.allSatisfy { $0.suggested.isZero })
        #expect(rows.map(\.shortage) == [try eur("10")])
        #expect(throws: DomainValidationError.outOfRange("funding shortage")) {
            try NativeCashBudgetProposalPreparation.prepare(
                input, read: basis(book), deviceID: fixture.device, at: fixture.instant)
        }
    }

    // MARK: Moves

    @Test func movingBetweenPeriodsShowsBothSidesAndKeepsCashAndSpending() throws {
        var (book, food) = try budget("Food", in: opened()) { $0.target = try eur("100") }
        let allocation: FundingAllocation
        (book, allocation) = try assign(food, amount: "100", in: book)
        let input = move(food, allocation: allocation, to: food, period: 1)
        let preview = try NativeCashBudgetMovePreparation.preview(input, amount: eur("40"), read: basis(book))
        #expect(preview.sourceBefore == (try eur("100")))
        #expect(preview.sourceAfter == (try eur("60")))
        #expect(preview.destinationBefore == (try eur("0")))
        #expect(preview.destinationAfter == (try eur("40")))
        #expect(preview.newShortfall == (try eur("40")))
        #expect(!preview.protectedSource)
        let prepared = try NativeCashBudgetMovePreparation.prepare(
            input, amount: eur("40"), read: basis(book), deviceID: fixture.device, at: fixture.instant)
        let accepted = try book.applying(prepared.command, at: fixture.instant)
        #expect(accepted.book.events == book.events)
        #expect(accepted.book.openings == book.openings)
        #expect(accepted.book.planning.reassignments.count == 1)
        let run = try NativeCashBudgetFunding.run(currency: .eur, read: basis(accepted.book), cutoff: fixture.day)
        #expect(try NativeCashBudgetFunding.held(food, period: food.plan.periods[0], run: run) == eur("60"))
        #expect(try NativeCashBudgetFunding.held(food, period: food.plan.periods[1], run: run) == eur("40"))
        #expect(run.assigned == (try eur("100")))
        _ = try NativeBudgetAnalysis.evaluate(food.plan, read: basis(accepted.book), cutoff: fixture.day)
        #expect(try accepted.book.applying(prepared.command, at: fixture.instant).replayed)
    }

    @Test func movingBetweenEnvelopesFundsTheDestination() throws {
        var (book, food) = try budget("Food", in: opened())
        let rent: NativeCashBudgetSource
        (book, rent) = try budget("Rent", in: book)
        let allocation: FundingAllocation
        (book, allocation) = try assign(food, amount: "100", in: book)
        let prepared = try NativeCashBudgetMovePreparation.prepare(
            move(food, allocation: allocation, to: rent, period: 0), amount: eur("40"), read: basis(book),
            deviceID: fixture.device, at: fixture.instant)
        let accepted = try book.applying(prepared.command, at: fixture.instant).book
        let run = try NativeCashBudgetFunding.run(currency: .eur, read: basis(accepted), cutoff: fixture.day)
        #expect(try NativeCashBudgetFunding.held(rent, period: rent.plan.periods[0], run: run) == eur("40"))
        #expect(prepared.review.destination.assignment.source == allocation.assignment.source)
    }

    @Test func movingToAnEarlierPeriodOpensNoShortfall() throws {
        var (book, source) = try budget("Food", in: opened()) { $0.target = try eur("100") }
        let allocation: FundingAllocation
        (book, allocation) = try assign(source, period: 1, amount: "100", in: book)
        var input = NativeCashBudgetMoveInput(
            budget: source, period: source.plan.periods[1], allocation: allocation, cutoff: fixture.day,
            timeZoneIdentifier: timeZone)
        input.destinationBudget = source; input.destinationPeriod = source.plan.periods[0]
        let preview = try NativeCashBudgetMovePreparation.preview(input, amount: eur("40"), read: basis(book))
        #expect(preview.newShortfall == nil)
    }

    @Test func anUnprotectedSourceCannotChooseAProtectedEnvelope() throws {
        var (book, food) = try budget("Food", in: opened())
        let reserve: NativeCashBudgetSource
        (book, reserve) = try budget("Reserve", in: book) { $0.protected = true }
        let allocation: FundingAllocation
        (book, allocation) = try assign(food, amount: "100", in: book)
        let input = move(food, allocation: allocation, to: food, period: 1)
        let choices = NativeCashBudgetMovePreparation.destinations(for: input, in: book).map(\.plan.budget.id)
        #expect(choices == [food.plan.budget.id])
        #expect(!choices.contains(reserve.plan.budget.id))
    }

    @Test func aFreshMoveReviewAsksForProtectedConfirmationAgain() throws {
        var (book, reserve) = try budget("Reserve", in: opened()) { $0.protected = true }
        let allocation: FundingAllocation
        (book, allocation) = try assign(reserve, amount: "100", in: book)
        var input = move(reserve, allocation: allocation, to: reserve, period: 1)
        input.confirmedProtectedRelease = true
        let later = try fixture.day.adding(days: 1)
        let fresh = try input.startingFreshReview(read: try basis(book), cutoff: later, timeZoneIdentifier: timeZone)
        #expect(!fresh.confirmedProtectedRelease)
        // The new review is for the current day and the current records, under a new operation.
        #expect(fresh.cutoff == later && fresh.operationID != input.operationID)
        #expect(fresh.allocation == allocation && fresh.destinationBudget?.plan.budget.id == reserve.plan.budget.id)
        #expect(fresh.useID == input.useID && fresh.destinationAllocationID == input.destinationAllocationID)
    }

    @Test func aFreshMoveReviewRefusesASourceThatIsGone() throws {
        var (book, food) = try budget("Food", in: opened())
        let allocation: FundingAllocation
        (book, allocation) = try assign(food, amount: "100", in: book)
        let input = move(food, allocation: allocation, to: food, period: 1)
        #expect(throws: DomainValidationError.conflict) {
            try input.startingFreshReview(
                read: try basis(try opened()), cutoff: fixture.day, timeZoneIdentifier: timeZone)
        }
    }

    @Test func restoreRebindsTheMoveLink() throws {
        var (book, food) = try budget("Food", in: opened())
        let allocation: FundingAllocation
        (book, allocation) = try assign(food, amount: "100", in: book)
        let moved = try NativeCashBudgetMovePreparation.prepare(
            move(food, allocation: allocation, to: food, period: 1), amount: eur("40"), read: basis(book),
            deviceID: fixture.device, at: fixture.instant)
        book = try book.applying(moved.command, at: fixture.instant).book
        let restored = try LedgerRestore.rebuild(book, destination: .init())
        let link = try #require(restored.book.planning.reassignments.first)
        #expect(restored.book.planning.uses.map(\.id) == [link.use])
        #expect(restored.book.planning.allocations.contains { $0.id == link.destination })
        #expect(link.use != moved.review.use.id)
    }

    @Test func protectedSourceMoveNeedsConfirmation() throws {
        var (book, reserve) = try budget("Reserve", in: opened()) { $0.protected = true }
        let allocation: FundingAllocation
        (book, allocation) = try assign(reserve, amount: "100", in: book)
        var input = move(reserve, allocation: allocation, to: reserve, period: 1)
        #expect(
            try NativeCashBudgetMovePreparation.preview(input, amount: eur("10"), read: basis(book)).protectedSource)
        #expect(throws: DomainValidationError.invalidState("protected release requires confirmation")) {
            try NativeCashBudgetMovePreparation.prepare(
                input, amount: eur("10"), read: basis(book), deviceID: fixture.device, at: fixture.instant)
        }
        input.confirmedProtectedRelease = true
        let prepared = try NativeCashBudgetMovePreparation.prepare(
            input, amount: eur("10"), read: basis(book), deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.review.destination.assignment.protected)
    }

    @Test func minimumReserveCannotBeBreachedByAMoveToAnotherEnvelope() throws {
        var (book, food) = try budget("Food", in: opened()) { $0.minimumReserve = try eur("80") }
        let rent: NativeCashBudgetSource
        (book, rent) = try budget("Rent", in: book)
        let allocation: FundingAllocation
        (book, allocation) = try assign(food, amount: "100", in: book)
        let input = move(food, allocation: allocation, to: rent, period: 0)
        #expect(
            try NativeCashBudgetMovePreparation.preview(input, amount: eur("30"), read: basis(book))
                .breachesMinimumReserve)
        #expect(throws: DomainValidationError.invalidState("minimum reserve release requires confirmation")) {
            try NativeCashBudgetMovePreparation.prepare(
                input, amount: eur("30"), read: basis(book), deviceID: fixture.device, at: fixture.instant)
        }
        #expect(
            !(try NativeCashBudgetMovePreparation.preview(input, amount: eur("20"), read: basis(book))
                .breachesMinimumReserve))
        _ = try NativeCashBudgetMovePreparation.prepare(
            input, amount: eur("20"), read: basis(book), deviceID: fixture.device, at: fixture.instant)
    }

}

extension NativeCashBudgetFundingTests {
    @Test func aMoveIsRefusedDuringShortage() throws {
        let shortage = try shortage()
        let book = shortage.book, food = shortage.food, allocation = shortage.allocation, rent = shortage.rent
        let input = move(food, allocation: allocation, to: rent, period: 0)
        #expect(
            try NativeCashBudgetMovePreparation.preview(input, amount: eur("10"), read: basis(book)).backingShortage
                == eur("50"))
        #expect(throws: DomainValidationError.outOfRange("funding shortage")) {
            try NativeCashBudgetMovePreparation.prepare(
                input, amount: eur("10"), read: basis(book), deviceID: fixture.device, at: fixture.instant)
        }
    }

    @Test func aStaleMoveReviewIsRefusedAfterTheSourceChanges() throws {
        var (book, food) = try budget("Food", in: opened())
        let allocation: FundingAllocation
        (book, allocation) = try assign(food, amount: "100", in: book)
        let prepared = try NativeCashBudgetMovePreparation.prepare(
            move(food, allocation: allocation, to: food, period: 1), amount: eur("40"), read: basis(book),
            deviceID: fixture.device, at: fixture.instant)
        (book, _) = try assign(food, amount: "5", in: book)
        #expect(throws: DomainValidationError.conflict) { try book.applying(prepared.command, at: fixture.instant) }
    }
}

extension NativeCashBudgetFundingTests {
    /// The fixture has 600 EUR in two included accounts; 100 EUR assigned to an envelope stays out of the pool.
    @Test func thePoolBreakdownNamesTheAccountsAndWhatBudgetsHold() throws {
        let (book, source) = try budget("Food", in: opened())
        let (assigned, _) = try assign(source, amount: "100", in: book)
        let run = try NativeCashBudgetFunding.run(currency: .eur, read: basis(assigned), cutoff: fixture.day)
        let pool = try NativeCashBudgetPool.make(run: run, book: assigned)
        #expect(Set(pool.included.map(\.name)) == ["Source", "Destination"])
        let included = try pool.included.compactMap(\.balance).reduce(try eur("0")) { try $0.adding($1) }
        #expect(included == (try eur("600")))
        #expect(pool.excluded.isEmpty && pool.unknownRates.isEmpty)
        #expect(pool.deficit == (try eur("0")))
        #expect(pool.heldByBudgets == (try eur("100")))
        #expect(pool.heldByGoals == (try eur("0")))
        #expect(pool.heldByPlans == (try eur("0")))
        #expect(pool.unassigned == (try eur("500")))
    }
}
