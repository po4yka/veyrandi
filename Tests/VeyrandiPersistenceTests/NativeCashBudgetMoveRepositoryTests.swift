import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeCashBudgetMoveRepositoryTests {
    @Test func ruleProposalAndMoveRemainOneAcceptedResultAfterReopen() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("cash-move.store")
        let writer = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let setup = try fixture.command(
            "cash", [.account(fixture.source), .unit(fixture.sourceUnit), .opening(fixture.sourceOpening)])
        let initial = try await writer.read(spaceID: fixture.space).basis
        let cash = try await writer.commit(setup, expectedBasis: initial, at: fixture.instant)
        var input = NativeCashBudgetInput(
            spaceID: fixture.space, anchor: fixture.day, horizonEnd: try fixture.day.adding(days: 13))
        input.name = "Food"; input.category = .named("Groceries"); input.currency = .eur; input.cycle = .weeks(1)
        input.rule.kind = .refill; input.rule.target = try Money("100", currency: .eur); input.rule.priority = 3
        let owner = try NativeCashBudgetPreparation.prepare(
            input, read: cash.read, deviceID: fixture.device, at: fixture.instant)
        let saved = try await writer.commit(owner.command, expectedBasis: owner.expectedBasis, at: fixture.instant)

        var proposal = try NativeCashBudgetProposalInput(
            currency: .eur, read: saved.read, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        proposal.selected = Set(proposal.lines.map(\.id))
        let funding = try NativeCashBudgetProposalPreparation.prepare(
            proposal, read: saved.read, deviceID: fixture.device, at: fixture.instant)
        let funded = try await writer.commit(
            funding.command, expectedBasis: funding.expectedBasis, at: fixture.instant)
        let allocation = try #require(funded.read.ledger.planning.allocations.first)

        var move = NativeCashBudgetMoveInput(
            budget: owner.source, period: owner.source.plan.periods[0], allocation: allocation, cutoff: fixture.day,
            timeZoneIdentifier: "UTC")
        move.destinationBudget = owner.source; move.destinationPeriod = owner.source.plan.periods[1]
        let moved = try NativeCashBudgetMovePreparation.prepare(
            move, amount: Money("40", currency: .eur), read: funded.read, deviceID: fixture.device, at: fixture.instant)
        let accepted = try await writer.commit(moved.command, expectedBasis: moved.expectedBasis, at: fixture.instant)

        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let retained = try await reopened.read(spaceID: fixture.space)
        #expect(retained == accepted.read)
        #expect(retained.ledger.planning.targets.first?.definition.policy == .topUp)
        #expect(retained.ledger.planning.reassignments.count == 1)
        #expect(retained.ledger.planning.allocations.count == 2)
        let run = try NativeCashBudgetFunding.run(currency: .eur, read: retained, cutoff: fixture.day)
        let source = owner.source
        #expect(
            try NativeCashBudgetFunding.held(source, period: source.plan.periods[1], run: run)
                == Money("40", currency: .eur))
        let replay = try await reopened.commit(moved.command, expectedBasis: moved.expectedBasis, at: fixture.instant)
        #expect(replay.read == retained)
    }
}
