import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativePlanningDraftBoundaryFixture {
    struct Sample {
        let content: NativePlanningDraftContent
        let command: LedgerCommand
        let read: FinancialEngineRead
        let fixture: NativeEntryFixture
        func draft() throws -> NativePlanningDraft {
            try .init(content: content, source: read, inputLocaleIdentifier: "en_US")
        }
    }
    static let families = [
        "budget", "cashNamed", "cashExisting", "goal", "goalAssignment", "cashAssignment", "consumed", "released",
    ]
    static func make(_ family: String, zone: String = "GMT") throws -> Sample {
        let fixture = try NativeEntryFixture()
        let cash = try fixture.read(
            LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book)
        switch family {
        case "budget": return try budget(fixture, read: cash)
        case "cashNamed": return try cashBudget(fixture, read: cash, existing: false)
        case "cashExisting": return try cashBudget(fixture, read: cash, existing: true)
        case "goal": return try goal(fixture, read: cash)
        case "goalAssignment": return try goalAssignment(fixture, read: cash, zone: zone)
        case "cashAssignment": return try cashAssignment(fixture, read: cash, zone: zone)
        case "consumed": return try use(fixture, read: cash, released: false, zone: zone)
        case "released": return try use(fixture, read: cash, released: true, zone: zone)
        default: throw DomainValidationError.invalidValue("test planning family")
        }
    }
    private static func budget(_ fixture: NativeEntryFixture, read: FinancialEngineRead) throws -> Sample {
        var input = NativeBudgetInput(
            spaceID: fixture.space, anchor: fixture.day, horizonEnd: try fixture.day.adding(days: 13))
        input.name = "Fortnight"; input.currency = .eur; input.cycle = .weeks(2); input.rollover = .signed
        let prepared = try NativeBudgetPreparation.prepare(
            input, amounts: .init(limit: Money("150", currency: .eur)), read: read, deviceID: fixture.device,
            at: fixture.instant)
        return .init(
            content: .budget(input, limitText: "150", capText: ""), command: prepared.command, read: read,
            fixture: fixture)
    }
    private static func cashInput(_ fixture: NativeEntryFixture) throws -> NativeCashBudgetInput {
        var input = NativeCashBudgetInput(
            spaceID: fixture.space, anchor: fixture.day, horizonEnd: try fixture.day.adding(days: 13))
        input.name = "Food"; input.category = .named("Groceries"); input.currency = .eur; input.cycle = .weeks(1)
        return input
    }
    private static func cashBudget(
        _ fixture: NativeEntryFixture, read: FinancialEngineRead, existing: Bool
    ) throws -> Sample {
        var input = try cashInput(fixture)
        var source = read
        if existing {
            let owner = try NativeCashBudgetPreparation.prepare(
                input, read: source, deviceID: fixture.device, at: fixture.instant)
            source = try fixture.read(source.ledger.applying(owner.command, at: fixture.instant).book)
            input = try cashInput(fixture); input.category = .existing(owner.source.category)
        }
        let prepared = try NativeCashBudgetPreparation.prepare(
            input, read: source, deviceID: fixture.device, at: fixture.instant)
        return .init(
            content: .cashBudget(input, categoryKey: existing ? "existing" : nil, categoryName: "Groceries"),
            command: prepared.command, read: source, fixture: fixture)
    }
    private static func goal(_ fixture: NativeEntryFixture, read: FinancialEngineRead) throws -> Sample {
        var input = NativeGoalInput(spaceID: fixture.space)
        input.name = "Trip"; input.currency = .eur; input.deadline = try fixture.day.adding(days: 30)
        let prepared = try NativeGoalPreparation.prepare(
            input, amount: Money("300", currency: .eur), read: read, deviceID: fixture.device, at: fixture.instant)
        return .init(
            content: .goal(
                input, amountText: "300", deadlineEnabled: true, deadlineDate: try #require(input.deadline),
                extras: .init(reserveText: "", monthlyText: "", monthlyEnabled: false)),
            command: prepared.command, read: read, fixture: fixture)
    }
    private static func goalAssignment(
        _ fixture: NativeEntryFixture, read: FinancialEngineRead, zone: String
    ) throws -> Sample {
        let owner = try goal(fixture, read: read)
        let current = try fixture.read(read.ledger.applying(owner.command, at: fixture.instant).book)
        let source = try NativeGoalSource(
            goal: current.ledger.planning.goals[0], target: current.ledger.planning.targets[0])
        var input = NativeGoalAssignmentInput(goal: source, cutoff: fixture.day, timeZoneIdentifier: zone)
        input.source = .accountUnit(.init(spaceID: fixture.space, id: fixture.sourceUnit.id))
        let prepared = try NativeGoalAssignmentPreparation.prepare(
            input, amount: Money("100", currency: .eur), read: current, deviceID: fixture.device, at: fixture.instant)
        return .init(
            content: .goalAssignment(input, amountText: "100"), command: prepared.command, read: current,
            fixture: fixture)
    }
    private static func cashOwner(_ fixture: NativeEntryFixture, read: FinancialEngineRead) throws -> (
        NativeCashBudgetSource, FinancialEngineRead
    ) {
        let owner = try NativeCashBudgetPreparation.prepare(
            cashInput(fixture), read: read, deviceID: fixture.device, at: fixture.instant)
        return (owner.source, try fixture.read(read.ledger.applying(owner.command, at: fixture.instant).book))
    }
    private static func cashAssignment(
        _ fixture: NativeEntryFixture, read: FinancialEngineRead, zone: String
    ) throws -> Sample {
        let (owner, current) = try cashOwner(fixture, read: read)
        var input = NativeCashBudgetAssignmentInput(
            budget: owner, period: owner.plan.periods[1], cutoff: fixture.day, timeZoneIdentifier: zone)
        input.source = .pool
        let prepared = try NativeCashBudgetAssignmentPreparation.prepare(
            input, amount: Money("100", currency: .eur), read: current, deviceID: fixture.device, at: fixture.instant)
        return .init(
            content: .cashAssignment(input, amountText: "100"), command: prepared.command, read: current,
            fixture: fixture)
    }
    private static func use(
        _ fixture: NativeEntryFixture, read: FinancialEngineRead, released: Bool, zone: String
    ) throws -> Sample {
        let (owner, installed) = try cashOwner(fixture, read: read)
        let period = owner.plan.periods[released ? 1 : 0]
        var assignment = NativeCashBudgetAssignmentInput(
            budget: owner, period: period, cutoff: fixture.day, timeZoneIdentifier: zone)
        assignment.source = .pool
        let preparedAssignment = try NativeCashBudgetAssignmentPreparation.prepare(
            assignment, amount: Money("100", currency: .eur), read: installed, deviceID: fixture.device,
            at: fixture.instant)
        var current = try fixture.read(installed.ledger.applying(preparedAssignment.command, at: fixture.instant).book)
        var input = NativeCashBudgetUseInput(
            budget: owner, period: period, allocation: preparedAssignment.review.allocation, cutoff: fixture.day,
            timeZoneIdentifier: zone)
        if released {
            input.choice = .released(confirmedProtectedRelease: false)
        } else {
            var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
            draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
            draft.category = .init(spaceID: fixture.space, id: owner.category.id)
            let actual = try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: Money("30", currency: .eur)), read: current, deviceID: fixture.device,
                instant: fixture.instant)
            current = try fixture.read(current.ledger.applying(actual.command, at: fixture.instant).book)
            let event = try #require(current.ledger.events.last)
            input.choice = .consumed(event: event, component: try #require(event.components.first).id)
        }
        let prepared = try NativeCashBudgetUsePreparation.prepare(
            input, amount: Money("30", currency: .eur), read: current, deviceID: fixture.device, at: fixture.instant)
        return .init(
            content: .cashUse(input, amountText: "30"), command: prepared.command, read: current, fixture: fixture)
    }
}
