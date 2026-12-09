import Foundation
import Testing
import VeyrandiCore

struct FundingTests {
    @Test func goalAndPlanReuseOneAssignment() throws {
        let basis = try executionBasis()
        let records = try fundedRecords(basis: basis, cash: "500", assigned: "300")
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let reference = ScopedReference(spaceID: basis.spaceID, id: try #require(records.targets.first).id)
        let goal = try SavingsGoal(metadata: metadata, target: reference)
        let plan = try PlannedSpending(
            metadata: metadata, definition: PlanDefinition(name: "Trip", kind: .event, fundingTarget: reference))
        #expect(goal.target == plan.definition.fundingTarget)
        let run = try fundingRun(basis: basis, records: records)
        #expect(run.assigned == (try Money("300", currency: .eur)))
        #expect(run.unassigned == (try Money("200", currency: .eur)))
        var duplicated = records
        duplicated.allocations.append(try #require(records.allocations.first))
        #expect(throws: DomainValidationError.self) { try fundingRun(basis: basis, records: duplicated) }
    }

    @Test func netNegativeCashShowsDeficitAndBlocksFunding() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let pool = try FundingAvailability(spaceID: metadata.spaceID, netEligibleCash: Money("-30", currency: .eur))
        #expect(pool.available.amount == .zero)
        #expect(pool.deficit == (try Money("30", currency: .eur)))
        let basis = try executionBasis()
        let run = try fundingRun(basis: basis, records: fundedRecords(basis: basis, cash: "-30", assigned: "1"))
        #expect(run.available.isZero)
        #expect(run.deficit == (try Money("30", currency: .eur)))
        #expect(run.unassigned.isZero)
        #expect(run.shortage == (try Money("1", currency: .eur)))
    }

    @Test func protectedReleaseRequiresConfirmation() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let allocation = try FundingAllocation(
            metadata: metadata, target: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            assignment: FundingAssignment(money: Money("300", currency: .eur), protected: true))
        let release = try FundingUse(
            metadata: metadata, allocation: ScopedReference(spaceID: metadata.spaceID, id: allocation.id),
            money: Money("100", currency: .eur), kind: .released(confirmedProtectedRelease: false))
        #expect(throws: DomainValidationError.self) { try allocation.remaining(after: [release]) }
    }

    @Test func overuseIsRejected() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let allocation = try FundingAllocation(
            metadata: metadata, target: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            assignment: FundingAssignment(money: Money("300", currency: .eur)))
        let use = try FundingUse(
            metadata: metadata, allocation: ScopedReference(spaceID: metadata.spaceID, id: allocation.id),
            money: Money("301", currency: .eur), kind: .released(confirmedProtectedRelease: true))
        #expect(throws: DomainValidationError.self) { try allocation.remaining(after: [use]) }
    }

    @Test func protectedReassignmentRequiresConfirmation() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let allocation = try FundingAllocation(
            metadata: metadata, target: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            assignment: FundingAssignment(money: Money("300", currency: .eur), protected: true))
        let destination = ScopedReference<FundingTarget>(spaceID: metadata.spaceID, id: EntityID())
        let reassignment = try FundingUse(
            metadata: metadata, allocation: ScopedReference(spaceID: metadata.spaceID, id: allocation.id),
            money: Money("100", currency: .eur),
            kind: .reassigned(destination, confirmedProtectedRelease: false))
        #expect(throws: DomainValidationError.self) { try allocation.remaining(after: [reassignment]) }
        let confirmed = try FundingUse(
            metadata: metadata, allocation: ScopedReference(spaceID: metadata.spaceID, id: allocation.id),
            money: Money("100", currency: .eur),
            kind: .reassigned(destination, confirmedProtectedRelease: true))
        #expect(try allocation.remaining(after: [confirmed]) == Money("200", currency: .eur))
    }
}

extension FundingTests {
    @Test func fundingPoolCannotCombineAssignmentsAcrossSpaces() throws {
        let basis = try executionBasis()
        var records = try fundedRecords(basis: basis)
        let foreign = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        records.allocations.append(
            try FundingAllocation(
                metadata: foreign, target: ScopedReference(spaceID: foreign.spaceID, id: EntityID()),
                assignment: FundingAssignment(money: Money("10", currency: .eur))))
        #expect(throws: DomainValidationError.self) { try fundingRun(basis: basis, records: records) }
    }
}

extension FundingTests {
    @Test func entryPrecisionRejectsSubMinorUnitInput() throws {
        let precise = try Money("1000.005", currency: .usd)
        let whole = try Money("1000.00", currency: .usd)
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let allocation = ScopedReference<FundingAllocation>(spaceID: metadata.spaceID, id: EntityID())
        let released = FundingUseKind.released(confirmedProtectedRelease: true)
        let failures: [@Sendable () throws -> Void] = [
            { _ = try FundingDefinition(purpose: .goal, target: precise) },
            { _ = try FundingDefinition(purpose: .goal, minimumReserve: precise) },
            { _ = try FundingDefinition(purpose: .goal, policy: .fixed(precise)) },
            { _ = try FundingAssignment(money: precise) },
            { _ = try FundingUse(metadata: metadata, allocation: allocation, money: precise, kind: released) },
            { _ = try ForecastAssumption(metadata: metadata, money: precise, date: nil) },
            {
                _ = try ForecastRead(
                    basis: executionBasis(), cutoff: executionDay(),
                    horizon: FinancialDateRange(start: executionDay(), end: executionDay(7)),
                    reportingCurrency: .usd, balanceFloor: precise)
            },
        ]
        for failure in failures {
            #expect(throws: DomainValidationError.precisionLoss) { try failure() }
        }
        _ = try FundingDefinition(purpose: .goal, target: whole, policy: .fixed(whole), minimumReserve: whole)
        _ = try FundingAssignment(money: whole)
        _ = try FundingUse(metadata: metadata, allocation: allocation, money: whole, kind: released)
        _ = try ForecastAssumption(metadata: metadata, money: whole, date: nil)
        _ = try ForecastRead(
            basis: executionBasis(), cutoff: executionDay(),
            horizon: FinancialDateRange(start: executionDay(), end: executionDay(7)), reportingCurrency: .usd,
            balanceFloor: whole)
    }
}

extension FundingTests {
    @Test func fixedContributionMustUseTheTargetCurrency() throws {
        let eur = try Money("500", currency: .eur)
        let fixedUSD = ContributionPolicy.fixed(try Money("50", currency: .usd))
        #expect(throws: DomainValidationError.currencyMismatch) {
            try FundingDefinition(purpose: .goal, target: eur, policy: fixedUSD)
        }
        #expect(throws: DomainValidationError.currencyMismatch) {
            try FundingDefinition(
                purpose: .goal, target: eur, policy: fixedUSD, minimumReserve: Money("100", currency: .eur))
        }
        #expect(throws: DomainValidationError.currencyMismatch) {
            try FundingDefinition(purpose: .goal, policy: fixedUSD, minimumReserve: Money("100", currency: .eur))
        }
        let accepted = try FundingDefinition(
            purpose: .goal, policy: fixedUSD, minimumReserve: Money("100", currency: .usd))
        #expect(accepted.policy == fixedUSD)
        _ = try FundingDefinition(purpose: .goal, policy: fixedUSD)
    }

    @Test func topUpWithoutTargetStaysValidAndReportsMissingTarget() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let target = try FundingTarget(
            metadata: metadata, name: "Open", definition: FundingDefinition(purpose: .goal, policy: .topUp))
        let input = try FundingContributionInput(asOf: executionDay(), slots: [executionDay(5)])
        let plan = try FundingEngine.contributions(target: target, funded: Money(.zero, currency: .eur), input: input)
        #expect(plan.unavailable == "missing target amount")
        #expect(plan.suggestions.isEmpty)
    }
}
