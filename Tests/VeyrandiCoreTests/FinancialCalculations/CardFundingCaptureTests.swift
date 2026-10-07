import Testing
import VeyrandiCore

@Suite struct CardFundingCaptureTests {
    private typealias Input = CalculationInputRevision
    private static let useID = EntityID<FundingUse>()

    private func summaryInputs(_ read: CardFundingRead, _ fixture: CardFundingFixture) throws -> [Input] {
        try CardFundingEngine.summary(
            binding: fixture.request.binding, read: read, currentReadBasis: fixture.base.basis
        ).context.inputs
    }

    private func read(_ fixture: CardFundingFixture, records: FundingRecords) throws -> CardFundingRead {
        CardFundingRead(
            funding: try .init(
                basis: fixture.base.basis, cutoff: fixture.base.day, reportingCurrency: .usd, records: records),
            bindings: fixture.read.bindings)
    }

    private func readWithUse(
        _ fixture: CardFundingFixture, kind: FundingUseKind, rate: ExchangeRateBasis? = nil
    ) throws -> CardFundingRead {
        var records = fixture.read.funding.records
        let use = try FundingUse(
            id: Self.useID, metadata: fixture.base.metadata, allocation: fixture.request.allocation,
            money: Money("10", currency: .usd), kind: kind)
        records.uses = [use]
        if let rate { records.consumptionRates[use.id] = rate }
        return try read(fixture, records: records)
    }

    @Test func useKindChangesCapturedInputs() throws {
        let fixture = try CardFundingFixture()
        let released = try readWithUse(fixture, kind: .released(confirmedProtectedRelease: false))
        let confirmed = try readWithUse(fixture, kind: .released(confirmedProtectedRelease: true))
        let consumed = try readWithUse(fixture, kind: .consumed(fixture.request.actual))
        let inputs = try [released, confirmed, consumed].map { try summaryInputs($0, fixture) }
        #expect(Set(inputs).count == 3)
    }

    @Test func consumptionRateChangesCapturedInputs() throws {
        let fixture = try CardFundingFixture()
        let day = fixture.base.day
        func rate(_ source: String) throws -> ExchangeRateBasis {
            try ExchangeRateBasis(
                pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.25"),
                provenance: .init(source: source, date: day))
        }
        let first = try readWithUse(fixture, kind: .consumed(fixture.request.actual), rate: rate("First quote"))
        let second = try readWithUse(fixture, kind: .consumed(fixture.request.actual), rate: rate("Second quote"))
        #expect(try summaryInputs(first, fixture) != summaryInputs(second, fixture))
    }

    @Test func allocationTargetAndPeriodChangeCapturedInputs() throws {
        let fixture = try CardFundingFixture()
        let source = try #require(fixture.read.funding.records.allocations.first)
        func variant(target: ScopedReference<FundingTarget>, period: FinancialDateRange?) throws -> CardFundingRead {
            var records = fixture.read.funding.records
            let allocation = try FundingAllocation(
                id: source.id, metadata: source.metadata, target: target, assignment: source.assignment,
                period: period)
            records.allocations = [allocation]
            return try read(fixture, records: records)
        }
        let day = fixture.base.day
        let period = try FinancialDateRange(start: day, end: day.adding(days: 30))
        let base = try variant(target: source.target, period: nil)
        let periodic = try variant(target: source.target, period: period)
        let retargeted = try variant(target: fixture.read.bindings[0].target, period: nil)
        let inputs = try [base, periodic, retargeted].map { try summaryInputs($0, fixture) }
        #expect(Set(inputs).count == 3)
    }

    @Test func manyEventsAreCapturedOnceEach() throws {
        let fixture = try CardFundingFixture()
        let count = 3000
        var records = fixture.read.funding.records
        records.events = try (0..<count).map { _ in try fixture.base.expense("1") }
        let inputs = try summaryInputs(try read(fixture, records: records), fixture)
        // 2 accounts, 2 units, 2 targets, 1 allocation and 1 binding, then an event, a component and a movement each.
        #expect(inputs.count == 8 + 3 * count)
        let sample = try #require(records.events.last)
        let captured = try #require(inputs.first { $0.reference.rawValue == sample.id.rawValue })
        #expect(
            captured.values == [.date(name: "financialDate", value: sample.dates.financialDate)])
        let component = try #require(sample.components.first)
        let capturedComponent = try #require(inputs.first { $0.reference.rawValue == component.id.rawValue })
        #expect(capturedComponent.values == [.money(name: "amount", value: component.amount)])
    }
}
