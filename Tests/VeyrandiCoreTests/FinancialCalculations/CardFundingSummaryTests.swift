import Testing
import VeyrandiCore

@Suite struct CardFundingSummaryTests {
    private func read(_ fixture: CardFundingFixture, records: FundingRecords) throws -> CardFundingRead {
        CardFundingRead(
            funding: try .init(
                basis: fixture.base.basis, cutoff: fixture.base.day, reportingCurrency: .usd, records: records),
            bindings: fixture.read.bindings)
    }

    private func summary(
        _ fixture: CardFundingFixture, records: FundingRecords
    ) throws -> FinancialCalculationResult<CardReserveSummary> {
        try CardFundingEngine.summary(
            binding: fixture.request.binding, read: read(fixture, records: records),
            currentReadBasis: fixture.base.basis)
    }

    private func rate(_ source: Currency, _ destination: Currency, _ value: String, _ day: FinancialDate) throws
        -> ExchangeRateBasis
    {
        try ExchangeRateBasis(
            pair: .init(source: source, destination: destination), rate: ExactDecimal(value),
            provenance: .init(source: "Synthetic summary rate", date: day))
    }

    /// A 40 EUR reserve whose estimate rate converts to GEL, so the allocation rate cannot reach USD.
    private func estimatedEuroReserve(_ fixture: CardFundingFixture, reportingRate: String?) throws -> FundingRecords {
        let day = fixture.base.day
        let assignment = try FundingAssignment(
            money: Money("40", currency: .eur), source: .pool, targetEstimate: Money("34", currency: .gel),
            exchangeRate: rate(.eur, .gel, "0.85", day))
        let allocation = try FundingAllocation(
            metadata: fixture.base.metadata, target: fixture.read.bindings[0].target, assignment: assignment)
        var records = fixture.read.funding.records
        records.allocations = [allocation]
        if let reportingRate { records.rates = [try rate(.eur, .usd, reportingRate, day)] }
        return records
    }

    @Test func reserveUsesTheReportingRateNotTheAllocationEstimate() throws {
        let fixture = try CardFundingFixture()
        let result = try summary(fixture, records: estimatedEuroReserve(fixture, reportingRate: "1.25"))
        #expect(result.value?.reserve.value == (try ExactRational(ExactDecimal("50"))))
        // Debt 40 USD is fully covered by the 50 USD reserve.
        #expect(result.value?.unreservedDebt?.value.isZero == true)
        #expect(!result.gaps.contains("card-reserve-rate"))
    }

    @Test func unconvertibleReserveIsAGapAndHidesUnreservedDebt() throws {
        let fixture = try CardFundingFixture()
        let result = try summary(fixture, records: estimatedEuroReserve(fixture, reportingRate: nil))
        #expect(result.gaps.contains("card-reserve-rate"))
        #expect(result.value?.unreservedDebt == nil)
        #expect(result.value?.debt == (try Money("40", currency: .usd)))
    }

    @Test(arguments: ["0", "10"])
    func zeroDebtInAForeignCurrencyNeedsNoRate(_ balance: String) throws {
        let fixture = try CardFundingFixture()
        var records = fixture.read.funding.records
        records.allocations = []
        let card = ScopedReference(spaceID: fixture.base.metadata.spaceID, id: fixture.cardUnit.id)
        records.balances[card] = .anchored(try Money(balance, currency: .eur))
        let result = try summary(fixture, records: records)
        #expect(!result.gaps.contains("card-debt-rate"))
        #expect(result.value?.unreservedDebt == ExactQuantity(value: .zero, unit: .money(.usd)))
    }

    @Test func fundingGapsUseStableSortedCodes() throws {
        let fixture = try CardFundingFixture()
        var records = try estimatedEuroReserve(fixture, reportingRate: nil)
        records.balances[fixture.base.reference] = .unavailableOpening
        let envelope = try #require(fixture.read.funding.records.allocations.first)
        records.allocations.append(envelope)
        let result = try summary(fixture, records: records)
        let unit = fixture.base.unit.id.rawValue.uuidString
        let funding = result.gaps.filter { $0.hasPrefix("funding-") }
        #expect(funding == ["funding-balance \(unit)", "funding-conversion EUR/USD"])
        #expect(funding == funding.sorted())
    }

    @Test func fundingShortageIsTheShortageOfTheWholeRead() throws {
        let fixture = try CardFundingFixture()
        var records = fixture.read.funding.records
        let reserve = try FundingAllocation(
            metadata: fixture.base.metadata, target: fixture.read.bindings[0].target,
            assignment: .init(money: Money("40", currency: .usd), source: .pool))
        // Another target needs 5000 USD from 1000 USD of cash, so the read is short.
        let other = try FundingAllocation(
            metadata: fixture.base.metadata, target: fixture.read.funding.records.allocations[0].target,
            assignment: .init(money: Money("5000", currency: .usd), source: .pool))
        records.allocations = [reserve, other]
        let result = try summary(fixture, records: records)
        let value = try #require(result.value)
        #expect(value.unreservedDebt?.value.isZero == true)
        #expect(try value.readFundingShortage.value.compared(to: .zero) == .orderedDescending)
    }
}
