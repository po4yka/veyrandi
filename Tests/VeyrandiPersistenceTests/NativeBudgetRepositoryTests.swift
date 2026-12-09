import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@Suite("Durable native budgets")
struct NativeBudgetRepositoryTests {
    @Test("An anchored two-week budget survives edit and reopen on the accepted ledger generation")
    func savedBudgetUsesAcceptedLedger() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let fixture = try NativeLedgerFixture()
        let url = folder.appendingPathComponent("ledger.store")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let initialBasis = try await repository.read(spaceID: fixture.space).basis
        let setup = try await repository.commit(fixture.setup(), expectedBasis: initialBasis, at: fixture.instant)
        let activity = try fixture.command(
            "spending",
            [
                .event(event(fixture, .expense, "100", outgoing: true)),
                .event(event(fixture, .refund, "20", outgoing: false)),
            ])
        let accepted = try await repository.commit(
            activity, expectedBasis: setup.read.basis,
            at: fixture.instant)
        let budget = try Budget(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant),
            definition: .init(name: "Fortnight", mode: .expenseLimit, currency: .eur))
        let schedule = try BudgetSchedule(
            anchor: fixture.day, cycle: .weeks(2),
            horizon: .init(start: fixture.day, end: fixture.day.adding(days: 27)),
            limit: Money("150", currency: .eur), rollover: .init(mode: .signed))
        let plan = try BudgetPlan.make(budget: budget, schedule: schedule)
        let command = try fixture.command("budget-create", [.budget(plan)], detailed: true)
        let saved = try await repository.commit(
            command, expectedBasis: accepted.read.basis,
            at: fixture.instant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let read = try await reopened.read(spaceID: fixture.space)
        #expect(read == saved.read)
        #expect(read.ledger.planning.budgets == [plan])
        #expect(read.ledger.events == accepted.read.ledger.events)
        #expect(read.ledger.openings == accepted.read.ledger.openings)
        let context = try FinancialCalculationContext(
            basis: read.basis, cutoff: fixture.day,
            reportingCurrency: .eur)
        let result = try BudgetEngine.evaluate(
            .init(
                budget: plan.budget, periods: plan.periods,
                ledger: read.ledger), context: context, current: read.basis)
        let first = try #require(result.value?.first)
        let eighty = try ExactRational(ExactDecimal("80"))
        let seventy = try ExactRational(ExactDecimal("70"))
        #expect(first.spending.value == eighty)
        #expect(first.remaining?.value == seventy)
        let editedSchedule = try BudgetSchedule(
            anchor: fixture.day, cycle: .weeks(2),
            horizon: schedule.horizon, limit: Money("200", currency: .eur), rollover: .init(mode: .signed))
        let editedPlan = try BudgetPlan.make(budget: plan.budget, schedule: editedSchedule, retaining: plan)
        let target = LedgerEntityReference.budget(.init(spaceID: fixture.space, id: budget.id))
        let edit = try fixture.command(
            "budget-edit", [.budget(editedPlan)],
            identity: .init(
                payloadDigest: "budget-edit",
                expectedRevisions: [.init(target: target, revision: .initial)]), detailed: true)
        let edited = try await reopened.commit(
            edit, expectedBasis: read.basis,
            at: fixture.instant.addingTimeInterval(1))
        let final = try await repository.read(spaceID: fixture.space)
        let actual = try #require(final.ledger.planning.budgets.first)
        #expect(actual.schedule == editedSchedule)
        #expect(actual.periods.map(\.id) == plan.periods.map(\.id))
        #expect(actual.budget.metadata.revision == Revision(1))
        #expect(actual.periods.allSatisfy { $0.metadata.revision == Revision(1) })
        #expect(final == edited.read)
        let replay = try await reopened.commit(
            edit, expectedBasis: read.basis,
            at: fixture.instant.addingTimeInterval(2))
        #expect(replay.application.replayed)
        #expect(replay.read == edited.read)
    }

    private func event(
        _ fixture: NativeLedgerFixture, _ purpose: ComponentPurpose, _ amount: String,
        outgoing: Bool
    ) throws -> LedgerEvent {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let money = try Money(amount, currency: .eur)
        let component = try EventComponent(metadata: metadata, purpose: purpose, amount: money)
        let movement = try AccountMovement(
            metadata: metadata,
            component: .init(spaceID: fixture.space, id: component.id), unit: fixture.sourceUnit,
            amount: outgoing ? money.negated() : money)
        return try LedgerEvent(
            metadata: metadata,
            dates: .init(financialDate: fixture.day, recordedAt: fixture.instant),
            content: .init(components: [component], movements: [movement]))
    }
}
