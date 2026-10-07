import Testing
import VeyrandiCore

struct ForecastRunBoundaryTests {
    @Test func futureMarketRateCannotEnterForecastRead() throws {
        let read = try coveredForecastRead()
        var records = read.records
        let futureRate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("2"),
            provenance: .init(source: "Market observation", date: read.cutoff.adding(days: 1)))
        records.rates = [futureRate]
        #expect(throws: DomainValidationError.outOfRange("future forecast rate")) {
            try ForecastRead(
                basis: read.basis, cutoff: read.cutoff, horizon: read.horizon,
                reportingCurrency: .usd, records: records)
        }
    }

    @Test func sameDayNetProducesOneEndOfDayDeficitAndFloor() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID)
        var records = ForecastRecords()
        let incoming = try ForecastAssumption(
            metadata: metadata, money: Money("100", currency: .eur), date: executionDay(5))
        let outgoing = try ForecastAssumption(
            metadata: metadata, money: Money("-150", currency: .eur), date: executionDay(5))
        records.assumptions = [outgoing, incoming]
        let read = try ForecastRead(
            basis: basis, cutoff: executionDay(),
            horizon: FinancialDateRange(start: executionDay(), end: executionDay(7)), reportingCurrency: .eur,
            records: records, balanceFloor: Money("25", currency: .eur))
        let run = try ForecastRun.evaluate(read: read, currentReadBasis: basis)
        let end = try #require(run.reportingPath.points.last)
        #expect(end.balance == MoneyCalculations.quantity(try Money("-50", currency: .eur)))
        #expect(end.deficit == MoneyCalculations.quantity(try Money("50", currency: .eur)))
        #expect(end.floorShortage == MoneyCalculations.quantity(try Money("75", currency: .eur)))
        let paymentDate = try executionDay(5)
        #expect(run.reportingPath.points.filter { $0.date == paymentDate }.count == 1)
    }

    @Test func inputPermutationDoesNotChangeFlowsOrPaths() throws {
        let read = try coveredForecastRead()
        var records = read.records
        let metadata = try RecordMetadata(spaceID: read.basis.spaceID)
        let income = try ForecastAssumption(
            metadata: metadata, money: Money("20", currency: .eur), date: executionDay(6))
        let cost = try ForecastAssumption(
            metadata: metadata, money: Money("-20", currency: .eur), date: executionDay(6))
        records.assumptions += [income, cost]
        let ordered = try ForecastRead(
            basis: read.basis, cutoff: read.cutoff, horizon: read.horizon,
            reportingCurrency: read.reportingCurrency, records: records)
        records.events.reverse()
        records.obligations.reverse()
        records.assumptions.reverse()
        let reversed = try ForecastRead(
            basis: read.basis, cutoff: read.cutoff, horizon: read.horizon,
            reportingCurrency: read.reportingCurrency, records: records)
        let first = try ForecastRun.evaluate(read: ordered, currentReadBasis: read.basis)
        let second = try ForecastRun.evaluate(read: reversed, currentReadBasis: read.basis)
        #expect(first.flows == second.flows)
        #expect(first.currencyPaths == second.currencyPaths)
        #expect(first.reportingPath == second.reportingPath)
    }

    @Test func missingConversionKeepsOriginalStreamAndExplicitGap() throws {
        let read = try coveredForecastRead()
        let converted = try ForecastRead(
            basis: read.basis, cutoff: read.cutoff, horizon: read.horizon,
            reportingCurrency: .usd, records: read.records)
        let run = try ForecastRun.evaluate(read: converted, currentReadBasis: read.basis)
        #expect(!run.isComplete)
        #expect(
            run.currencyPaths.first?.points.last?.balance
                == MoneyCalculations.quantity(try Money("100", currency: .eur)))
        #expect(run.gaps.contains(.conversion(CurrencyPair(source: .eur, destination: .usd))))
    }

    @Test func missingOpeningIsNotZeroAndMissingActualCoverageIsQualified() throws {
        let read = try coveredForecastRead()
        var records = read.records
        records.startingBalances = [:]
        records.events = []
        let missing = try ForecastRead(
            basis: read.basis, cutoff: read.cutoff, horizon: read.horizon,
            reportingCurrency: read.reportingCurrency, records: records)
        let run = try ForecastRun.evaluate(read: missing, currentReadBasis: read.basis)
        #expect(!run.isComplete)
        #expect(run.gaps.count == 2)
        if case .unavailable = run.reportingPath.coverage {
        } else {
            Issue.record("missing actual cannot produce a known path")
        }
    }

    @Test func beforeCutoffActualIsIncludedOnlyInStartingBalance() throws {
        let read = try coveredForecastRead(paymentDay: 3)
        let run = try ForecastRun.evaluate(read: read, currentReadBasis: read.basis)
        #expect(run.flows.count == 1)
        #expect(run.reportingPath.points.last?.balance == MoneyCalculations.quantity(try Money("400", currency: .eur)))
    }

    @Test func waivedAndCancelledResidualDoesNotEraseActual() throws {
        let read = try coveredForecastRead()
        var records = read.records
        let obligation = try #require(records.obligations.first)
        let reference = ScopedReference(spaceID: read.basis.spaceID, id: obligation.id)
        records.settlements[reference] = try ObligationSettlement(
            waived: Money("200", currency: .eur), cancelled: Money("400", currency: .eur))
        let settled = try ForecastRead(
            basis: read.basis, cutoff: read.cutoff, horizon: read.horizon,
            reportingCurrency: .eur, records: records)
        let run = try ForecastRun.evaluate(read: settled, currentReadBasis: read.basis)
        #expect(run.flows.count == 1)
        #expect(run.reportingPath.points.last?.balance == MoneyCalculations.quantity(try Money("700", currency: .eur)))
    }

    @Test func disputeIsBoundedByTheStandingClaimNotTheRemainder() throws {
        let read = try coveredForecastRead()
        let obligation = try #require(read.records.obligations.first)
        let reference = ScopedReference(spaceID: read.basis.spaceID, id: obligation.id)
        func evaluate(disputed: String) throws -> ForecastRun {
            var records = read.records
            records.settlements[reference] = try ObligationSettlement(disputed: Money(disputed, currency: .eur))
            let changed = try ForecastRead(
                basis: read.basis, cutoff: read.cutoff, horizon: read.horizon, reportingCurrency: .eur,
                records: records)
            return try ForecastRun.evaluate(read: changed, currentReadBasis: read.basis)
        }
        // The obligation is 900 with 300 paid, so 600 remains: a dispute of 900 covers the paid part too.
        let base = try ForecastRun.evaluate(read: read, currentReadBasis: read.basis)
        #expect(try evaluate(disputed: "900").flows == base.flows)
        #expect(throws: DomainValidationError.outOfRange("disputed obligation")) {
            try evaluate(disputed: "901")
        }
    }

    @Test func duplicateInputsScopeAndStaleReadFail() throws {
        let read = try coveredForecastRead()
        let run = try ForecastRun.evaluate(read: read, currentReadBasis: read.basis)
        #expect(throws: DomainValidationError.self) {
            try run.requireCurrent(executionBasis(spaceID: read.basis.spaceID))
        }
        var records = read.records
        let event = try #require(records.events.first)
        records.events.append(event)
        #expect(throws: DomainValidationError.self) {
            try ForecastRead(
                basis: read.basis, cutoff: read.cutoff, horizon: read.horizon, reportingCurrency: .eur, records: records
            )
        }
        #expect(throws: DomainValidationError.self) {
            try ForecastRead(
                basis: executionBasis(), cutoff: read.cutoff, horizon: read.horizon,
                reportingCurrency: .eur, records: read.records)
        }
    }
}
