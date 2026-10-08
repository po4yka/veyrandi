import Foundation
import Testing
import VeyrandiCore

struct GoalProgressBoundaryTests {
    @Test func progressForAPositiveTargetKeepsExactRatioAndOverfunding() throws {
        let partial = try progress(target: "500", allocations: [.init("300", .usd)])
        #expect(partial.gaps.isEmpty)
        #expect(try partial.value?.funded == usd("300"))
        #expect(try partial.value?.needed == usd("200"))
        #expect(try partial.value?.overfunded == usd("0"))
        #expect(partial.value?.ratio == ExactRational(try ExactDecimal("0.6")))

        let over = try progress(target: "200", allocations: [.init("300", .usd)])
        #expect(try over.value?.needed == usd("0"))
        #expect(try over.value?.overfunded == usd("100"))
        #expect(over.value?.ratio == ExactRational(try ExactDecimal("1.5")))
    }

    @Test func allocationsInTwoCurrenciesConvertWithContextRates() throws {
        // 100 USD plus 90 EUR at 1.2 USD per EUR is 208 USD of a 500 USD target.
        let rate = try exchange(.eur, .usd, "1.2")
        let result = try progress(
            target: "500", allocations: [.init("100", .usd), .init("90", .eur)], fundingRates: [rate],
            contextRates: [rate])
        #expect(result.gaps.isEmpty)
        #expect(try result.value?.funded == usd("208"))
        #expect(try result.value?.needed == usd("292"))
        #expect(result.value?.ratio == ExactRational(try ExactDecimal("0.416")))
    }

    @Test func inactiveGoalHasNoValueAndNamesTheGap() throws {
        let result = try progress(target: "500", allocations: [.init("300", .usd)], goalState: .archived)
        #expect(result.value != nil)
        let trashed = try progress(
            target: "500", allocations: [.init("300", .usd)],
            goalState: .trashed(removedAt: Date(timeIntervalSince1970: 10)))
        #expect(trashed.value == nil)
        #expect(trashed.gaps == ["inactive goal or target"])
    }

    @Test func incompleteFundingBackingIsAGapAndKeepsTheValue() throws {
        // The funding run has no EUR/USD rate, so the EUR allocation cannot be backed.
        let result = try progress(
            target: "500", allocations: [.init("100", .usd), .init("50", .eur)],
            contextRates: [exchange(.eur, .usd, "1.2")])
        #expect(result.gaps == ["incomplete funding backing"])
        #expect(try result.value?.funded == usd("160"))
    }

    @Test func goalWithoutATargetAmountHasNoNeedOrRatio() throws {
        let result = try progress(target: nil, allocations: [.init("300", .usd)])
        #expect(try result.value?.funded == usd("300"))
        #expect(result.value?.needed == nil)
        #expect(result.value?.overfunded == nil)
        #expect(result.value?.ratio == nil)
        #expect(result.gaps == ["goal target missing"])
    }
}

extension GoalProgressBoundaryTests {
    @Test func fundingShortageIsAGapAndKeepsTheAssignedValue() throws {
        // 300 USD is assigned but only 100 USD of cash backs it, so 200 USD of the assignment is unbacked.
        let short = try progress(target: "500", allocations: [.init("300", .usd)], cash: "100")
        #expect(short.gaps == ["funding shortage"])
        #expect(try short.value?.funded == usd("300"))

        let backed = try progress(target: "500", allocations: [.init("300", .usd)], cash: "300")
        #expect(backed.gaps.isEmpty)
    }
}

extension GoalProgressBoundaryTests {
    @Test func sameCurrencyGoalNeedsNoReportingRate() throws {
        // The funding run reports in EUR and has the USD/EUR rate. The caller passes no rate at all.
        let result = try progress(
            target: "500", allocations: [.init("300", .usd)], fundingReporting: .eur,
            fundingRates: [exchange(.usd, .eur, "0.9")])
        #expect(result.gaps.isEmpty)
        #expect(try result.value?.funded == usd("300"))
        #expect(try result.value?.needed == usd("200"))
        #expect(try result.value?.overfunded == usd("0"))
        #expect(result.value?.ratio == ExactRational(try ExactDecimal("0.6")))
    }

    @Test func missingAllocationRateNamesThePairAndHidesTheComparison() throws {
        let result = try progress(
            target: "500", allocations: [.init("300", .eur)], fundingReporting: .eur)
        #expect(result.gaps == ["goal assignment FX EUR/USD"])
        #expect(try result.value?.funded == usd("0"))
        #expect(result.value?.needed == nil)
        #expect(result.value?.overfunded == nil)
        #expect(result.value?.ratio == nil)
    }

    @Test func inverseOnlyContextRateConvertsAnAllocation() throws {
        // 100 EUR at the inverse of 0.8 EUR per USD is 125 USD.
        let result = try progress(
            target: "500", allocations: [.init("100", .eur)], fundingReporting: .eur,
            contextRates: [exchange(.usd, .eur, "0.8")])
        #expect(result.gaps.isEmpty)
        #expect(try result.value?.funded == usd("125"))
        #expect(try result.value?.needed == usd("375"))
    }

    @Test func directContextRateWinsOverANonReciprocalSameDayInverse() throws {
        // 100 EUR converts into USD at the direct 1.2, not at the inverse of the unrelated 0.8 (125 USD).
        let result = try progress(
            target: "500", allocations: [.init("100", .eur)], fundingReporting: .eur,
            contextRates: [exchange(.usd, .eur, "0.8"), exchange(.eur, .usd, "1.2")])
        #expect(result.gaps.isEmpty)
        #expect(try result.value?.funded == usd("120"))
    }

    @Test func unequalSameDayContextRatesOfOneOrientationConflict() throws {
        #expect(throws: DomainValidationError.conflict) {
            try progress(
                target: "500", allocations: [.init("100", .eur)], fundingReporting: .eur,
                contextRates: [exchange(.usd, .eur, "0.8"), exchange(.usd, .eur, "0.85")])
        }
    }

    @Test func coverageUsesLiveContextRatesNotTheRetainedEstimate() throws {
        // The assignment retained 135 USD at 1.5, and the live rate is 1.2: coverage is 108 USD.
        var held = Allocation("90", .eur)
        held.targetEstimate = try Money("135", currency: .usd)
        held.retainedRate = try exchange(.eur, .usd, "1.5")
        let result = try progress(
            target: "500", allocations: [held], fundingReporting: .eur,
            contextRates: [exchange(.eur, .usd, "1.2")])
        #expect(result.gaps.isEmpty)
        #expect(try result.value?.funded == usd("108"))
        #expect(try result.value?.needed == usd("392"))
    }

    @Test func fullyUsedAllocationInAnotherCurrencyNeedsNoRate() throws {
        let result = try progress(
            target: "500", allocations: [.init("100", .eur, released: true), .init("300", .usd)])
        #expect(result.gaps.isEmpty)
        #expect(try result.value?.funded == usd("300"))
        #expect(try result.value?.needed == usd("200"))
    }

    @Test func contextAndFundingReportingCurrenciesMustMatch() throws {
        #expect(throws: DomainValidationError.invalidValue("goal funding basis")) {
            try progress(
                target: "500", allocations: [.init("300", .usd)], fundingReporting: .usd,
                contextReporting: .eur)
        }
    }

    @Test func goalWithoutATargetAmountSumsInTheReportingCurrency() throws {
        let rate = try exchange(.usd, .eur, "0.9")
        let result = try progress(
            target: nil, allocations: [.init("100", .usd), .init("50", .eur)], fundingReporting: .eur,
            fundingRates: [rate], contextRates: [rate])
        #expect(result.gaps == ["goal target missing"])
        let funded = try ExactQuantity(value: ExactRational(ExactDecimal("140")), unit: .money(.eur))
        #expect(result.value?.funded == funded)
        #expect(result.value?.needed == nil)
    }
}

// MARK: - Fixture

private struct AllocationSpec {
    var amount: String
    var currency: Currency
    var released = false
    var targetEstimate: Money?
    var retainedRate: ExchangeRateBasis?

    init(_ amount: String, _ currency: Currency, released: Bool = false) {
        self.amount = amount
        self.currency = currency
        self.released = released
    }
}

extension GoalProgressBoundaryTests {
    fileprivate typealias Allocation = AllocationSpec

    fileprivate func usd(_ value: String) throws -> ExactQuantity {
        ExactQuantity(value: ExactRational(try ExactDecimal(value)), unit: .money(.usd))
    }

    fileprivate func exchange(_ from: Currency, _ into: Currency, _ value: String) throws -> ExchangeRateBasis {
        try ExchangeRateBasis(
            pair: CurrencyPair(source: from, destination: into), rate: ExactDecimal(value),
            provenance: RateProvenance(source: "Synthetic", date: executionDay()))
    }

    fileprivate func progress(
        target amount: String?, allocations: [AllocationSpec],
        fundingReporting: Currency = .usd, contextReporting: Currency? = nil,
        cash: String = "1000", fundingRates: [ExchangeRateBasis] = [],
        contextRates: [ExchangeRateBasis] = [], goalState: LifecycleState = .active
    ) throws -> GoalProgress.Result {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID)
        let account = try Account(metadata: metadata, name: "Bank", type: .bank)
        let unit = try AccountUnit(
            metadata: metadata, account: ScopedReference(spaceID: basis.spaceID, id: account.id),
            currency: fundingReporting)
        let target = try FundingTarget(
            metadata: metadata, name: "Goal",
            definition: FundingDefinition(
                purpose: .goal, target: amount.map { try Money($0, currency: .usd) }))
        let reference = ScopedReference(spaceID: basis.spaceID, id: target.id)
        var records = FundingRecords()
        records.accounts = [account]
        records.units = [unit]
        records.balances[ScopedReference(spaceID: basis.spaceID, id: unit.id)] = .anchored(
            try Money(cash, currency: fundingReporting))
        records.targets = [target]
        records.rates = fundingRates
        for spec in allocations {
            let money = try Money(spec.amount, currency: spec.currency)
            let allocation = try FundingAllocation(
                metadata: metadata, target: reference,
                assignment: FundingAssignment(
                    money: money, targetEstimate: spec.targetEstimate, exchangeRate: spec.retainedRate))
            records.allocations.append(allocation)
            if spec.released {
                records.uses.append(
                    try FundingUse(
                        metadata: metadata, allocation: ScopedReference(spaceID: basis.spaceID, id: allocation.id),
                        money: money, kind: .released(confirmedProtectedRelease: false)))
            }
        }
        let read = try FundingRead(
            basis: basis, cutoff: executionDay(), reportingCurrency: fundingReporting, records: records)
        let funding = try FundingEngine.evaluate(read: read, currentReadBasis: basis)
        let goalMetadata = try RecordMetadata.fixture(
            spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0), state: goalState)
        let goal = try SavingsGoal(metadata: goalMetadata, target: reference)
        let context = try FinancialCalculationContext(
            basis: basis, cutoff: executionDay(), reportingCurrency: contextReporting ?? fundingReporting,
            rates: contextRates)
        return try GoalProgress.evaluate(
            goal: goal, target: target, funding: funding, context: context, current: basis)
    }
}
