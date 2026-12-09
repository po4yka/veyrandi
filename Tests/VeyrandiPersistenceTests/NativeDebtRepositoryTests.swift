import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@Suite("Durable native debt ledger")
struct NativeDebtRepositoryTests {
    @Test("A noncash debt retains its exact owner and receipt across restart and private restore")
    func ownerRestartAndRestore() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let fixture = try NativeLedgerFixture()
        let url = folder.appendingPathComponent("debt-ledger.sqlite")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        _ = try await repository.commit(
            fixture.setup(), expectedBasis: try await repository.read(spaceID: fixture.space).basis, at: fixture.instant
        )
        let source = try await repository.read(spaceID: fixture.space)
        let debt = try Debt(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant),
            definition: .init(name: "Personal loan", direction: .owed, principal: Money("100", currency: .eur)))
        let plan = try DebtPlan(debt: debt, opened: fixture.day, policy: .init(accrual: .interestFree))
        let command = try fixture.command("synthetic debt100", [.debt(plan)])
        let accepted = try await repository.commit(command, expectedBasis: source.basis, at: fixture.instant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let retained = try await reopened.read(spaceID: fixture.space)
        #expect(retained == accepted.read)
        #expect(retained.ledger.capital.debts.count == 1)
        #expect(
            try retained.ledger.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("500", currency: .eur)))
        let replay = try await reopened.commit(command, expectedBasis: source.basis, at: fixture.instant)
        #expect(replay.application.replayed)
        #expect(replay.application.result == accepted.application.result)
        #expect(replay.read == retained)
        let archive = try LedgerArchive.encode(retained.ledger)
        #expect(try LedgerArchive.decode(archive, spaceID: fixture.space) == retained.ledger)
        let destination = SpaceID()
        let restored = try LedgerRestore.rebuild(retained.ledger, destination: destination)
        let restoredDebt = try #require(restored.book.capital.debts.first)
        #expect(restoredDebt.debt.id != debt.id)
        #expect(restoredDebt.debt.metadata.spaceID == destination)
        #expect(restoredDebt.debt.definition == debt.definition)
        #expect(restored.book.journal.isEmpty)
        #expect(restored.book.execution.importedReceipts.count == retained.ledger.journal.count)
        #expect(try LedgerArchive.decode(LedgerArchive.encode(restored.book), spaceID: destination) == restored.book)
    }
}

@Suite("Durable interest-bearing debt")
struct NativeInterestDebtRepositoryTests {
    @Test("Rate, fees, repayment terms and dated records stay exact after relaunch")
    func termsSurviveRelaunch() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let fixture = try NativeLedgerFixture()
        let url = folder.appendingPathComponent("debt-ledger.sqlite")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: { fixture.instant })
        _ = try await repository.commit(
            fixture.setup(), expectedBasis: try await repository.read(spaceID: fixture.space).basis, at: fixture.instant
        )
        let source = try await repository.read(spaceID: fixture.space)
        var input = NativeDebtInput(spaceID: fixture.space, opened: fixture.day)
        input.name = "Bank loan"; input.currency = .eur; input.direction = .owed
        input.policy = .init(
            dayCount: .thirtyE360, accrual: .datedTerms, initialFees: try Money("5", currency: .eur))
        input.annualRate = try ExactDecimal("0.125")
        input.repayment = try .init(
            minimum: Money("100", currency: .eur), priority: 7,
            pause: .init(start: fixture.day.adding(days: 40), end: fixture.day.adding(days: 70)))
        let prepared = try NativeDebtPreparation.prepare(
            input, principal: Money("1000", currency: .eur), read: source, deviceID: fixture.device, at: fixture.instant
        )
        let accepted = try await repository.commit(prepared.command, expectedBasis: source.basis, at: fixture.instant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: { fixture.instant })
        let retained = try await reopened.read(spaceID: fixture.space)
        #expect(retained == accepted.read)
        let plan = try #require(retained.ledger.capital.debts.first)
        #expect(plan.repayment == input.repayment)
        #expect(plan.policy == input.policy)
        #expect(plan.terms.map(\.annualRate) == [try ExactDecimal("0.125")])
        #expect(
            try LedgerArchive.decode(LedgerArchive.encode(retained.ledger), spaceID: fixture.space) == retained.ledger)
        let restored = try LedgerRestore.rebuild(retained.ledger, destination: SpaceID())
        #expect(try #require(restored.book.capital.debts.first).repayment == input.repayment)

        var current = retained
        func commit(_ command: LedgerCommand) async throws {
            current = try await reopened.commit(command, expectedBasis: current.basis, at: fixture.instant).read
        }
        func debt() throws -> DebtPlan { try #require(current.ledger.capital.debts.first) }
        try await commit(
            NativeDebtAdjustmentPreparation.fee(
                Money("7.50", currency: .eur), date: fixture.day.adding(days: 1), source: debt(),
                operationID: UUID(), read: current, deviceID: fixture.device, at: fixture.instant
            ).command)
        try await commit(
            NativeDebtAdjustmentPreparation.rate(
                ExactDecimal("0.10"), effective: fixture.day.adding(days: 1), termID: .init(), source: debt(),
                operationID: UUID(), read: current, deviceID: fixture.device, at: fixture.instant
            ).command)
        func context() -> NativeDebtSettlementChangePreparation.Context {
            .init(
                read: current, deviceID: fixture.device, operationID: UUID(), instant: fixture.instant,
                cutoff: fixture.day, timeZoneIdentifier: "UTC")
        }
        let zero = try Money("0", currency: .eur)
        try await commit(
            NativeDebtSettlementChangePreparation.waiver(
                debt: input.debtID, settlementID: .init(), principal: Money("40", currency: .eur), interest: zero,
                fees: zero, date: fixture.day, reason: "Agreed", context: context()
            ).command)
        var repayment = NativeDebtRepaymentInput(source: try debt(), cutoff: fixture.day, timeZoneIdentifier: "UTC")
        repayment.unit = .init(spaceID: fixture.space, id: fixture.sourceOpening.accountUnit.id)
        try await commit(
            NativeDebtRepaymentPreparation.prepare(
                repayment, amounts: .init(principal: Money("70", currency: .eur), interest: zero, fees: zero),
                read: current, deviceID: fixture.device, at: fixture.instant
            ).command)
        try await commit(
            NativeDebtSettlementChangePreparation.reversal(
                debt: input.debtID, settlement: repayment.settlementID, reason: "Wrong account", context: context()
            ).command)
        let payoff = try NativeDebtPayoffPreparation.prepare(
            .init(
                debt: input.debtID, budget: Money("400", currency: .eur), start: fixture.day.adding(days: 30),
                horizonMonths: 24, strategy: .avalanche),
            read: current, cutoff: fixture.day, deviceID: fixture.device, at: fixture.instant)
        try await commit(payoff.command)
        let again = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: { fixture.instant })
        let final = try await again.read(spaceID: fixture.space)
        #expect(final == current)
        let saved = try #require(final.ledger.capital.debts.first)
        #expect(saved.fees.map(\.amount) == [try Money("7.50", currency: .eur)])
        #expect(saved.terms.count == 2)
        #expect(saved.settlements.map(\.reason) == ["Agreed", nil])
        #expect(saved.settlements.map(\.reversalReason) == [nil, "Wrong account"])
        #expect(saved.payoff == payoff.payoff)
        #expect(try LedgerArchive.decode(LedgerArchive.encode(final.ledger), spaceID: fixture.space) == final.ledger)
        let rebuilt = try LedgerRestore.rebuild(final.ledger, destination: SpaceID())
        let rebuiltDebt = try #require(rebuilt.book.capital.debts.first)
        #expect(rebuiltDebt.payoff?.rows.allSatisfy { $0.debt.id == rebuiltDebt.debt.id } == true)
        #expect(rebuiltDebt.settlements.map(\.reversalReason) == [nil, "Wrong account"])
    }
}
