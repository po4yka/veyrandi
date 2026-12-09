import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeFundingUseTests {
    @Test func consumedActualSurvivesRestartAndReplaysOnceWithoutMovingCash() async throws {
        let fixture = try await NativeFundingUseFixture()
        defer { try? FileManager.default.removeItem(at: fixture.folder) }
        let spent = try await fixture.expense("30", category: fixture.owner.category, from: fixture.read)
        let actual = try #require(spent.ledger.events.last?.components.first)
        let use = try FundingUse(
            metadata: fixture.metadata, allocation: fixture.reference(fixture.allocations[0]),
            money: Money("30", currency: .eur), kind: .consumed(.init(spaceID: fixture.base.space, id: actual.id)))
        let command = try fixture.command(use, read: spent)
        let receipt = try await fixture.store.commit(
            command, expectedBasis: spent.basis, at: fixture.base.instant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: fixture.url, spaceID: fixture.base.space, localOwner: fixture.base.owner, clock: Date.init)
        let current = try await reopened.read(spaceID: fixture.base.space)
        #expect(current == receipt.read)
        #expect(current.ledger.planning.uses == [use])
        #expect(current.ledger.events == spent.ledger.events)
        let result = try NativeBudgetAnalysis.evaluate(fixture.owner.plan, read: current, cutoff: fixture.base.day)
        let periods = try #require(result.calculation.value)
        let thirty = try ExactRational(ExactDecimal("30"))
        let seventy = try ExactRational(ExactDecimal("70"))
        let hundred = try ExactRational(ExactDecimal("100"))
        let pool = try Money("300", currency: .eur)
        #expect(periods[0].spending.value == thirty)
        #expect(periods[0].remaining?.value == seventy)
        #expect(periods[1].remaining?.value == hundred)
        #expect(result.funding?.unassigned == pool)
        let replay = try await reopened.commit(
            command, expectedBasis: spent.basis, at: fixture.base.instant.addingTimeInterval(86_400))
        #expect(replay.application.replayed)
        #expect(replay.read == current)
        let restored = try LedgerRestore.rebuild(current.ledger, destination: .init())
        let restoredAllocation = try restored.reference(for: use.allocation)
        let restoredActual = try restored.reference(for: ScopedReference(spaceID: fixture.base.space, id: actual.id))
        #expect(restored.book.planning.uses[0].allocation == restoredAllocation)
        #expect(restored.book.planning.uses[0].kind == .consumed(restoredActual))
        #expect(restored.book.planning.uses[0].money == use.money)
    }
    @Test func shortageAcrossPeriodsIsRecoveredThroughExplicitPartialReleases() async throws {
        let fixture = try await NativeFundingUseFixture()
        defer { try? FileManager.default.removeItem(at: fixture.folder) }
        let spent = try await fixture.expense("30", category: fixture.owner.category, from: fixture.read)
        let actual = try #require(spent.ledger.events.last?.components.first)
        let consumed = try fixture.use(
            "30", allocation: 0, kind: .consumed(.init(spaceID: fixture.base.space, id: actual.id)))
        let linked = try await fixture.accept(consumed, from: spent)
        let shortage = try await fixture.expense("400", category: nil, from: linked)
        let before = try NativeBudgetAnalysis.evaluate(fixture.owner.plan, read: shortage, cutoff: fixture.base.day)
        let hundred = try Money("100", currency: .eur)
        #expect(before.funding?.shortage == hundred)
        let first = try fixture.use("70", allocation: 0, kind: .released(confirmedProtectedRelease: true))
        let partial = try await fixture.accept(first, from: shortage)
        let middle = try NativeBudgetAnalysis.evaluate(fixture.owner.plan, read: partial, cutoff: fixture.base.day)
        let thirty = try Money("30", currency: .eur)
        #expect(middle.funding?.shortage == thirty)
        let second = try fixture.use("30", allocation: 1, kind: .released(confirmedProtectedRelease: true))
        let recovered = try await fixture.accept(second, from: partial)
        let after = try NativeBudgetAnalysis.evaluate(fixture.owner.plan, read: recovered, cutoff: fixture.base.day)
        let zero = Money(.zero, currency: .eur)
        let seventy = try Money("70", currency: .eur)
        #expect(after.funding?.shortage == zero)
        #expect(after.funding?.unassigned == zero)
        #expect(after.funding?.outstanding[fixture.allocations[1].id] == seventy)
        #expect(recovered.ledger.events == shortage.ledger.events)
        #expect(recovered.ledger.planning.allocations == fixture.allocations)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: fixture.url, spaceID: fixture.base.space, localOwner: fixture.base.owner, clock: Date.init)
        let retained = try await reopened.read(spaceID: fixture.base.space)
        #expect(retained == recovered)
        #expect(retained.ledger.planning.uses == [consumed, first, second])
    }

    @Test func wrongCategoryPeriodDuplicateCoverageAndStaleAuthorityAreRejected() async throws {
        let fixture = try await NativeFundingUseFixture()
        defer { try? FileManager.default.removeItem(at: fixture.folder) }
        let unclassified = try await fixture.expense("30", category: nil, from: fixture.read)
        let absentCategoryActual = try #require(unclassified.ledger.events.last?.components.first)
        let wrongCategory = try fixture.use(
            "30", allocation: 0, kind: .consumed(.init(spaceID: fixture.base.space, id: absentCategoryActual.id)))
        let categoryCommand = try fixture.command(wrongCategory, read: unclassified)
        await #expect(throws: DomainValidationError.outOfRange("budget funding category coverage")) {
            try await fixture.store.commit(
                categoryCommand, expectedBasis: unclassified.basis, at: fixture.base.instant)
        }
        let spent = try await fixture.expense("30", category: fixture.owner.category, from: unclassified)
        let actual = try #require(spent.ledger.events.last?.components.first)
        let actualReference = ScopedReference<EventComponent>(spaceID: fixture.base.space, id: actual.id)
        let outside = try fixture.use("30", allocation: 1, kind: .consumed(actualReference))
        let outsideCommand = try fixture.command(outside, read: spent)
        await #expect(throws: DomainValidationError.invalidState("budget funding actual outside period")) {
            try await fixture.store.commit(
                outsideCommand, expectedBasis: spent.basis, at: fixture.base.instant)
        }
        let consumed = try fixture.use("30", allocation: 0, kind: .consumed(actualReference))
        let linked = try await fixture.accept(consumed, from: spent)
        let duplicate = try fixture.use("30", allocation: 0, kind: .consumed(actualReference))
        let duplicateCommand = try fixture.command(duplicate, read: linked)
        await #expect(throws: DomainValidationError.self) {
            try await fixture.store.commit(
                duplicateCommand, expectedBasis: linked.basis, at: fixture.base.instant)
        }
        let release = try fixture.use("10", allocation: 0, kind: .released(confirmedProtectedRelease: true))
        let staleCommand = try fixture.command(release, read: spent)
        await #expect(throws: DomainValidationError.conflict) {
            try await fixture.store.commit(
                staleCommand, expectedBasis: linked.basis, at: fixture.base.instant)
        }
        let retained = try await fixture.store.read(spaceID: fixture.base.space)
        #expect(retained == linked)
        #expect(retained.ledger.planning.uses == [consumed])
    }
}

private struct NativeFundingUseFixture {
    let base: NativeLedgerFixture
    let folder: URL
    let url: URL
    let store: SwiftDataLedgerRepository
    let owner: NativeCashBudgetSource
    let read: FinancialEngineRead
    let allocations: [FundingAllocation]
    var metadata: RecordMetadata { base.source.metadata }

    init() async throws {
        base = try NativeLedgerFixture()
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        url = folder.appendingPathComponent("funding-use.store")
        store = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: base.space, localOwner: base.owner, clock: Date.init)
        let initialBasis = try await store.read(spaceID: base.space).basis
        let cash = try await store.commit(
            base.command("cash", [.account(base.source), .unit(base.sourceUnit), .opening(base.sourceOpening)]),
            expectedBasis: initialBasis, at: base.instant)
        var input = NativeCashBudgetInput(
            spaceID: base.space, anchor: base.day, horizonEnd: try base.day.adding(days: 13))
        input.name = "Food"; input.category = .named("Groceries"); input.currency = .eur; input.cycle = .weeks(1)
        let prepared = try NativeCashBudgetPreparation.prepare(
            input, read: cash.read, deviceID: base.device, at: base.instant)
        owner = prepared.source
        var current = try await store.commit(
            prepared.command, expectedBasis: prepared.expectedBasis, at: base.instant
        ).read
        var saved: [FundingAllocation] = []
        for period in owner.plan.periods {
            var assignment = NativeCashBudgetAssignmentInput(
                budget: owner, period: period, cutoff: base.day, timeZoneIdentifier: "UTC")
            assignment.source = .pool
            let command = try NativeCashBudgetAssignmentPreparation.prepare(
                assignment, amount: Money("100", currency: .eur), read: current, deviceID: base.device, at: base.instant
            )
            current = try await store.commit(
                command.command, expectedBasis: command.expectedBasis, at: base.instant
            ).read
            saved.append(command.review.allocation)
        }
        read = current; allocations = saved
    }
    func reference(_ allocation: FundingAllocation) -> ScopedReference<FundingAllocation> {
        .init(spaceID: base.space, id: allocation.id)
    }
    func expense(
        _ amount: String, category: VeyrandiCore.Category?, from current: FinancialEngineRead
    ) async throws -> FinancialEngineRead {
        var draft = NativeEntryDraft(spaceID: base.space, date: base.day)
        draft.source = .init(spaceID: base.space, id: base.sourceUnit.id); draft.amountText = amount
        draft.category = category.map { .init(spaceID: base.space, id: $0.id) }
        let prepared = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money(amount, currency: .eur)), read: current,
            deviceID: base.device, instant: base.instant)
        return try await store.commit(
            prepared.command, expectedBasis: prepared.basis, at: base.instant
        ).read
    }
    private func allocationIndex(_ use: FundingUse) throws -> Int {
        guard let index = allocations.firstIndex(where: { $0.id == use.allocation.id }) else {
            throw DomainValidationError.missingReference("test allocation")
        }
        return index
    }
    func use(_ amount: String, allocation: Int, kind: FundingUseKind) throws -> FundingUse {
        try .init(
            metadata: metadata, allocation: reference(allocations[allocation]),
            money: Money(amount, currency: .eur), kind: kind)
    }
    func accept(_ use: FundingUse, from current: FinancialEngineRead) async throws -> FinancialEngineRead {
        let command = try command(use, read: current)
        return try await store.commit(
            command, expectedBasis: current.basis, at: base.instant
        ).read
    }
    func command(_ use: FundingUse, read: FinancialEngineRead) throws -> LedgerCommand {
        let review = try ReviewedFundingUse(
            basis: read.basis, cutoff: base.day, currency: .eur,
            budget: .init(spaceID: base.space, id: owner.plan.budget.id),
            period: .init(spaceID: base.space, id: owner.plan.periods[try allocationIndex(use)].id),
            use: use, timeZoneIdentifier: "UTC")
        return try base.command(use.id.rawValue.uuidString, [.reviewedFundingUse(review)])
    }
}

extension NativeFundingUseTests {
    @Test func fundingDraftFamiliesRetainExactAcceptedReferencesAndRawTextAfterReopen() async throws {
        let fixture = try await NativeFundingUseFixture()
        defer { try? FileManager.default.removeItem(at: fixture.folder) }
        let spent = try await fixture.expense("30", category: fixture.owner.category, from: fixture.read)
        var goal = NativeGoalInput(spaceID: fixture.base.space)
        goal.name = "Saved target"; goal.currency = .eur
        let goalReview = try NativeGoalPreparation.prepare(
            goal, amount: Money("300", currency: .eur), read: spent,
            deviceID: fixture.base.device, at: fixture.base.instant)
        let source = try await fixture.store.commit(
            goalReview.command, expectedBasis: spent.basis, at: fixture.base.instant
        ).read
        var goalInput = NativeGoalAssignmentInput(
            goal: goalReview.source, cutoff: fixture.base.day, timeZoneIdentifier: "UTC")
        goalInput.source = .accountUnit(.init(spaceID: fixture.base.space, id: fixture.base.sourceUnit.id))
        var assignment = NativeCashBudgetAssignmentInput(
            budget: fixture.owner, period: fixture.owner.plan.periods[1], cutoff: fixture.base.day,
            timeZoneIdentifier: "UTC")
        assignment.source = .pool
        var consumed = NativeCashBudgetUseInput(
            budget: fixture.owner, period: fixture.owner.plan.periods[0], allocation: fixture.allocations[0],
            cutoff: fixture.base.day, timeZoneIdentifier: "UTC")
        let event = try #require(source.ledger.events.last)
        consumed.choice = .consumed(event: event, component: try #require(event.components.first).id)
        var released = NativeCashBudgetUseInput(
            budget: fixture.owner, period: fixture.owner.plan.periods[1], allocation: fixture.allocations[1],
            cutoff: fixture.base.day, timeZoneIdentifier: "UTC")
        released.choice = .released(confirmedProtectedRelease: false)
        var ruled = try NativeCashBudgetInput(editing: fixture.owner)
        ruled.rule.kind = .byDate; ruled.rule.target = try Money("90", currency: .eur)
        ruled.rule.dueDate = fixture.base.day; ruled.rule.priority = 4; ruled.rule.protected = true
        ruled.rule.targetText = "90,"; ruled.rule.minimumText = "1x"
        var proposal = try NativeCashBudgetProposalInput(
            restoringOperationID: UUID(), spaceID: fixture.base.space, currency: .eur, cutoff: fixture.base.day,
            timeZoneIdentifier: "UTC",
            lines: [
                .init(
                    source: fixture.owner, period: fixture.owner.plan.periods[0], allocationID: .init(),
                    requested: try Money("30", currency: .eur))
            ], selected: [], allowPartial: true)
        proposal.selected = [fixture.owner.plan.budget.id]
        var move = NativeCashBudgetMoveInput(
            budget: fixture.owner, period: fixture.owner.plan.periods[0], allocation: fixture.allocations[0],
            cutoff: fixture.base.day, timeZoneIdentifier: "UTC")
        move.destinationBudget = fixture.owner; move.destinationPeriod = fixture.owner.plan.periods[1]
        let contents: [NativePlanningDraftContent] = [
            .cashBudget(try .init(editing: fixture.owner), categoryKey: "existing", categoryName: "Unfinished name"),
            .cashBudget(ruled, categoryKey: "existing", categoryName: ""),
            .cashProposal(proposal), .cashMove(move, amountText: "7,"),
            .goalAssignment(goalInput, amountText: "9,"), .cashAssignment(assignment, amountText: "12,"),
            .cashUse(consumed, amountText: "3,"), .cashUse(released, amountText: "2,"),
        ]
        let url = fixture.folder.appending(path: "raw-planning.store")
        let store = try SwiftDataPlanningDraftStore(storeURL: url, spaceID: fixture.base.space)
        var accepted: Set<NativePlanningDraft> = []
        for content in contents {
            let raw = try NativePlanningDraft(content: content, source: source, inputLocaleIdentifier: "ru_RU")
            accepted.insert(try await store.save(raw, expectedRevision: .initial))
        }
        let reopened = try SwiftDataPlanningDraftStore(storeURL: url, spaceID: fixture.base.space)
        #expect(Set(try await reopened.read(spaceID: fixture.base.space)) == accepted)
        #expect(try await fixture.store.read(spaceID: fixture.base.space) == source)
        #expect(source.ledger.planning.uses.isEmpty)
    }
}
