import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativePlanningFreshReviewBoundaryTests {
    @Test(arguments: ["budget", "cashNamed", "cashExisting", "goal"])
    func aFreshReviewKeepsTheOwnerAndConfigurationButCannotReuseItsOldReceipt(family: String) throws {
        let sample = try NativePlanningDraftBoundaryFixture.make(family)
        let fresh = try freshContent(sample.content)
        #expect(fresh.operationID != sample.content.operationID)
        #expect(fresh.spaceID == sample.content.spaceID)
        #expect(throws: DomainValidationError.conflict) { try fresh.requireMatchingReview(sample.command) }
        let newCommand = try prepare(fresh, sample: sample)
        try fresh.requireMatchingReview(newCommand)
        let priorResult = try sample.read.ledger.applying(sample.command, at: sample.fixture.instant)
        let freshResult = try sample.read.ledger.applying(newCommand, at: sample.fixture.instant)
        #expect(priorResult.book.planning.targets == freshResult.book.planning.targets)
        #expect(priorResult.book.planning.goals == freshResult.book.planning.goals)
        let oldPlans = priorResult.book.planning.budgets
        let newPlans = freshResult.book.planning.budgets
        #expect(oldPlans.map(\.budget) == newPlans.map(\.budget))
        #expect(oldPlans.map(\.schedule) == newPlans.map(\.schedule))
        #expect(oldPlans.map(\.rules) == newPlans.map(\.rules))
        #expect(oldPlans.map { $0.periods.map(\.definition) } == newPlans.map { $0.periods.map(\.definition) })
    }

    @Test(arguments: ["budget", "cashNamed", "goal"])
    func editingAnAcceptedOwnerKeepsItsOriginalSnapshotAcrossFreshReview(family: String) throws {
        let sample = try NativePlanningDraftBoundaryFixture.make(family)
        let accepted = try sample.read.ledger.applying(sample.command, at: sample.fixture.instant)
        let current = try sample.fixture.read(accepted.book)
        let editing = try editingContent(family, sample: sample, read: current)
        let fresh = try freshContent(editing)
        let originalCommand = try prepare(
            editing,
            sample: .init(
                content: editing, command: sample.command,
                read: current, fixture: sample.fixture))
        let freshCommand = try prepare(
            fresh,
            sample: .init(
                content: fresh, command: sample.command,
                read: current, fixture: sample.fixture))
        #expect(originalCommand.operations == freshCommand.operations)
        #expect(originalCommand.identity.operationID != freshCommand.identity.operationID)
        #expect(throws: DomainValidationError.conflict) { try fresh.requireMatchingReview(originalCommand) }
        _ = try current.ledger.applying(freshCommand, at: sample.fixture.instant)
    }

    private func freshContent(_ value: NativePlanningDraftContent) throws -> NativePlanningDraftContent {
        switch value {
        case .budget(let input, let limit, let cap, _):
            return .budget(try input.startingFreshReview(), limitText: limit, capText: cap)
        case .cashBudget(let input, let key, let name):
            return .cashBudget(try input.startingFreshReview(), categoryKey: key, categoryName: name)
        case .goal(let input, let amount, let enabled, let date, let extras):
            return .goal(
                try input.startingFreshReview(), amountText: amount, deadlineEnabled: enabled, deadlineDate: date,
                extras: extras)
        default: throw DomainValidationError.invalidState("test owner review")
        }
    }

    private func prepare(
        _ value: NativePlanningDraftContent, sample: NativePlanningDraftBoundaryFixture.Sample
    ) throws -> LedgerCommand {
        let read = sample.read; let fixture = sample.fixture
        switch value {
        case .budget(let input, _, _, _):
            return try NativeBudgetPreparation.prepare(
                input, amounts: .init(limit: Money("150", currency: .eur)),
                read: read, deviceID: fixture.device, at: fixture.instant
            ).command
        case .cashBudget(let input, _, _):
            return try NativeCashBudgetPreparation.prepare(
                input, read: read, deviceID: fixture.device, at: fixture.instant
            ).command
        case .goal(let input, _, _, _, _):
            return try NativeGoalPreparation.prepare(
                input, amount: Money("300", currency: .eur), read: read,
                deviceID: fixture.device, at: fixture.instant
            ).command
        default: throw DomainValidationError.invalidState("test owner preparation")
        }
    }

    private func editingContent(
        _ family: String, sample: NativePlanningDraftBoundaryFixture.Sample,
        read: FinancialEngineRead
    ) throws -> NativePlanningDraftContent {
        switch family {
        case "budget":
            return .budget(try .init(editing: read.ledger.planning.budgets[0]), limitText: "150", capText: "")
        case "cashNamed":
            let source = try NativeCashBudgetSource(
                plan: read.ledger.planning.budgets[0],
                target: read.ledger.planning.targets[0], category: read.ledger.catalog.categories[0])
            return .cashBudget(try .init(editing: source), categoryKey: "existing", categoryName: source.category.name)
        case "goal":
            let source = try NativeGoalSource(
                goal: read.ledger.planning.goals[0], target: read.ledger.planning.targets[0])
            let input = try NativeGoalInput(editing: source)
            return .goal(
                input, amountText: "300", deadlineEnabled: true, deadlineDate: try #require(input.deadline),
                extras: .init(reserveText: "", monthlyText: "", monthlyEnabled: false))
        default: throw DomainValidationError.invalidState("test owner editing")
        }
    }
}
