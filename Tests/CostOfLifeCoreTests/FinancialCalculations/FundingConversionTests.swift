import CostOfLifeCore
import Testing

@Suite struct FundingConversionTests {
    @Test func aggregatePostingCapCannotRoundEverySmallUseToZero() throws {
        let fixture = try LifeCalculationFixture()
        let base = fixture.base
        let event = try base.expense("0.01")
        let component = try #require(event.components.first)
        let target = try FundingTarget(
            metadata: base.metadata, name: "Synthetic reserve", definition: .init(purpose: .envelope))
        let allocation = try FundingAllocation(
            metadata: base.metadata, target: .init(spaceID: base.metadata.spaceID, id: target.id),
            assignment: .init(money: Money("1", currency: .eur), source: .pool))
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("0.4"),
            provenance: .init(source: "Accepted synthetic conversion", date: base.day))
        var records = FundingRecords()
        records.accounts = [base.account]; records.units = [base.unit]; records.events = [event]
        records.balances = [base.reference: .anchored(try Money("1000", currency: .usd))]
        records.targets = [target]; records.allocations = [allocation]; records.rates = [rate]
        let read = try FundingRead(basis: base.basis, cutoff: base.day, reportingCurrency: .usd, records: records)
        let run = try FundingEngine.evaluate(read: read, currentReadBasis: base.basis)
        var orphan = FundingMutation()
        orphan.consumptionRates[.init()] = rate
        #expect(throws: DomainValidationError.invalidValue("funding conversion mutation")) {
            try FundingEngine.accept(run: run, mutation: orphan, currentReadBasis: base.basis)
        }
        var mutation = FundingMutation()
        for _ in 0..<4 {
            let use = try FundingUse(
                metadata: base.metadata, allocation: .init(spaceID: base.metadata.spaceID, id: allocation.id),
                money: Money("0.01", currency: .eur),
                kind: .consumed(.init(spaceID: base.metadata.spaceID, id: component.id)))
            mutation.uses.append(use); mutation.consumptionRates[use.id] = rate
            mutation.consumptionQuantization[use.id] = try .init(scale: 2)
        }
        #expect(throws: DomainValidationError.outOfRange("funding actual consumption")) {
            try FundingEngine.accept(run: run, mutation: mutation, currentReadBasis: base.basis)
        }
        mutation.uses.removeLast()
        let accepted = Set(mutation.uses.map(\.id))
        mutation.consumptionRates = mutation.consumptionRates.filter { accepted.contains($0.key) }
        mutation.consumptionQuantization = mutation.consumptionQuantization.filter { accepted.contains($0.key) }
        let next = try FundingEngine.accept(run: run, mutation: mutation, currentReadBasis: base.basis)
        let nextRun = try FundingEngine.evaluate(read: next, currentReadBasis: next.basis)
        let coverage = try #require(nextRun.actualCoverage.first)
        #expect(coverage.exactNative.value == (try ExactRational(ExactDecimal("0.012"))))
        #expect(coverage.postedNative.value == (try ExactRational(ExactDecimal("0.01"))))
        #expect(coverage.roundingResidual.value == (try ExactRational(ExactDecimal("0.002"))))
        #expect(coverage.quantization?.wasRounded == true)
    }
}

extension FundingConversionTests {
    @Test func futureReportingRateCannotValueCurrentCash() throws {
        let base = try FinancialEngineFixture()
        let unit = try AccountUnit(
            metadata: base.metadata, account: .init(spaceID: base.metadata.spaceID, id: base.account.id), currency: .eur
        )
        var records = FundingRecords()
        records.accounts = [base.account]; records.units = [unit]
        records.balances = [
            .init(spaceID: base.metadata.spaceID, id: unit.id): .anchored(try Money("100", currency: .eur))
        ]
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("2"),
            provenance: .init(source: "Synthetic future observation", date: base.day.adding(days: 1)))
        records.rates = [rate]
        #expect(throws: DomainValidationError.outOfRange("future funding rate")) {
            try FundingRead(basis: base.basis, cutoff: base.day, reportingCurrency: .usd, records: records)
        }
    }
}
