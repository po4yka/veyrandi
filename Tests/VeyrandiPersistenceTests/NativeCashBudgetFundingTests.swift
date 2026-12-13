import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeCashBudgetFundingTests {
    @Test func twoPeriodReservationsUseCurrentAcceptedFundingWithoutInventingLimits() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let writer = try SwiftDataLedgerRepository(
            storeURL: folder.appendingPathComponent("cash-budget.store"),
            spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let initialBasis = try await writer.read(spaceID: fixture.space).basis
        let cash = try await writer.commit(
            fixture.command(
                "cash", [.account(fixture.source), .unit(fixture.sourceUnit), .opening(fixture.sourceOpening)]),
            expectedBasis: initialBasis, at: fixture.instant)
        var input = NativeCashBudgetInput(
            spaceID: fixture.space, anchor: fixture.day, horizonEnd: try fixture.day.adding(days: 13))
        input.name = "Food envelope"
        input.category = .named("Groceries")
        input.currency = .eur
        input.cycle = .weeks(1)
        let owner = try NativeCashBudgetPreparation.prepare(
            input, read: cash.read, deviceID: fixture.device, at: fixture.instant)
        var accepted = try await writer.commit(
            owner.command, expectedBasis: owner.expectedBasis, at: fixture.instant
        ).read
        for period in owner.source.plan.periods {
            let allocation = try FundingAllocation(
                metadata: fixture.source.metadata,
                target: .init(spaceID: fixture.space, id: owner.source.target.id),
                assignment: .init(money: Money("100", currency: .eur), source: .pool), period: period.definition.dates)
            let review = try ReceivedCashAssignment(
                basis: accepted.basis, cutoff: fixture.day, currency: .eur,
                allocation: allocation, timeZoneIdentifier: "UTC")
            accepted = try await writer.commit(
                fixture.command(period.id.rawValue.uuidString, [.receivedCashAssignment(review)]),
                expectedBasis: accepted.basis, at: fixture.instant
            ).read
        }
        let result = try NativeBudgetAnalysis.evaluate(owner.source.plan, read: accepted, cutoff: fixture.day)
        let periods = try #require(result.calculation.value)
        #expect(result.calculation.coverage == .complete)
        #expect(periods.count == 2)
        let threeHundred = try Money("300", currency: .eur)
        #expect(result.funding?.unassigned == threeHundred)
        let hundred = try ExactRational(ExactDecimal("100"))
        #expect(periods.allSatisfy { $0.capacity?.value == hundred && $0.remaining?.value == hundred })
        #expect(periods.allSatisfy { $0.spending.value.isZero && $0.isComplete })
        #expect(accepted.ledger.events == cash.read.ledger.events)
        #expect(accepted.ledger.openings == cash.read.ledger.openings)
    }
}
