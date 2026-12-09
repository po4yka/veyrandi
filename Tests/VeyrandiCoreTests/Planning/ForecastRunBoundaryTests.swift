import Foundation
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
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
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
        let native = try #require(run.currencyPaths.first { $0.currency == .eur }?.points.last)
        #expect(native.balance == end.balance)
        #expect(native.floorShortage == native.deficit)
        let paymentDate = try executionDay(5)
        #expect(run.reportingPath.points.filter { $0.date == paymentDate }.count == 1)
    }

    @Test func inputPermutationDoesNotChangeFlowsOrPaths() throws {
        let read = try coveredForecastRead()
        var records = read.records
        let metadata = try RecordMetadata(spaceID: read.basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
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

    @Test func startingBasisNetsEveryFinancialUnitIncludingLiabilities() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        var records = ForecastRecords()
        for amount in ["500", "-200"] {
            let unit = try forecastUnit(&records, metadata: metadata, currency: .usd)
            records.startingBalances[ScopedReference(spaceID: basis.spaceID, id: unit.id)] = .anchored(
                try Money(amount, currency: .usd))
        }
        let read = try ForecastRead(
            basis: basis, cutoff: executionDay(),
            horizon: FinancialDateRange(start: executionDay(), end: executionDay(7)), reportingCurrency: .usd,
            records: records)
        let run = try ForecastRun.evaluate(read: read, currentReadBasis: basis)
        #expect(run.reportingPath.initial == MoneyCalculations.quantity(try Money("300", currency: .usd)))
        #expect(run.isComplete)
    }

    @Test func movementOnUnitWithoutFinancialEffectIsRejected() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let trashed = try RecordMetadata.fixture(
            spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 50),
            state: .trashed(removedAt: Date(timeIntervalSince1970: 100)))
        var records = ForecastRecords()
        let unit = try forecastUnit(&records, metadata: trashed, currency: .eur)
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: Money("100", currency: .eur))
        let movement = try AccountMovement(
            metadata: metadata, component: ScopedReference(spaceID: basis.spaceID, id: component.id), unit: unit,
            amount: Money("-100", currency: .eur))
        records.startingBalances[ScopedReference(spaceID: basis.spaceID, id: unit.id)] = .anchored(
            try Money("500", currency: .eur))
        let event = try LedgerEvent(
            metadata: metadata,
            dates: DateRoles(financialDate: executionDay(5), recordedAt: Date(timeIntervalSince1970: 0)),
            content: LedgerEventContent(components: [component], movements: [movement]))
        records.events = [event]
        let read = try ForecastRead(
            basis: basis, cutoff: executionDay(),
            horizon: FinancialDateRange(start: executionDay(), end: executionDay(7)), reportingCurrency: .eur,
            records: records)
        #expect(throws: DomainValidationError.missingReference("forecast movement unit")) {
            try ForecastRun.evaluate(read: read, currentReadBasis: basis)
        }
    }

    @Test func disputeBeyondRemainingAfterFutureCoverageDoesNotAbortForecast() throws {
        let read = try disputedForecastRead(disputed: Money("100", currency: .eur))
        let run = try ForecastRun.evaluate(read: read, currentReadBasis: read.basis)
        #expect(run.flows.count == 1)
        #expect(run.flows.allSatisfy { if case .movement = $0.source { true } else { false } })
        #expect(run.isComplete)
    }

    @Test func disputedAmountInAnotherCurrencyStillFailsForecast() throws {
        let read = try disputedForecastRead(disputed: Money("100", currency: .usd))
        #expect(throws: DomainValidationError.currencyMismatch) {
            try ForecastRun.evaluate(read: read, currentReadBasis: read.basis)
        }
    }

    @Test func absentReplacementMarksOnlyTheReplacedAssumptionCurrency() throws {
        let read = try forecastReadWithUSDUnit()
        var records = read.records
        let absent = ScopedReference<Obligation>(spaceID: read.basis.spaceID, id: EntityID())
        records.assumptions.append(
            try ForecastAssumption(
                metadata: RecordMetadata(spaceID: read.basis.spaceID, createdAt: Date(timeIntervalSince1970: 0)),
                money: Money("-900", currency: .usd),
                date: executionDay(5), replacedBy: absent))
        let run = try ForecastRun.evaluate(read: forecastRead(read, records: records), currentReadBasis: read.basis)
        #expect(run.gaps.contains(.replacement(absent)))
        if case .partial(let missing) = try coverage(of: .usd, in: run) {
            #expect(missing.count == 1 && missing[0].hasPrefix("missing replacement"))
        } else {
            Issue.record("USD path must be partial")
        }
        #expect(try coverage(of: .eur, in: run) == .complete)
    }

    @Test func absentReplacementWithoutAmountMarksEveryPath() throws {
        let read = try forecastReadWithUSDUnit()
        var records = read.records
        let absent = ScopedReference<Obligation>(spaceID: read.basis.spaceID, id: EntityID())
        records.assumptions.append(
            try ForecastAssumption(
                metadata: RecordMetadata(spaceID: read.basis.spaceID, createdAt: Date(timeIntervalSince1970: 0)),
                money: nil, date: nil, replacedBy: absent))
        let run = try ForecastRun.evaluate(read: forecastRead(read, records: records), currentReadBasis: read.basis)
        for currency in [Currency.eur, .usd] {
            if case .partial(let missing) = try coverage(of: currency, in: run) {
                #expect(missing.contains { $0.hasPrefix("missing replacement") })
            } else {
                Issue.record("\(currency.code) path must be partial")
            }
        }
    }

    @Test func coverageOutsideHorizonMarksObligationAndActualCurrencies() throws {
        let base = try forecastReadWithUSDUnit()
        var records = base.records
        let metadata = try RecordMetadata(spaceID: base.basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let usdUnit = try #require(records.units.first { $0.currency == .usd })
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: Money("100", currency: .usd))
        let actual = ScopedReference(spaceID: base.basis.spaceID, id: component.id)
        let movement = try AccountMovement(
            metadata: metadata, component: actual, unit: usdUnit, amount: Money("-100", currency: .usd))
        records.events.append(
            try LedgerEvent(
                metadata: metadata,
                dates: DateRoles(financialDate: executionDay(8), recordedAt: Date(timeIntervalSince1970: 0)),
                content: LedgerEventContent(components: [component], movements: [movement])))
        let obligation = try #require(records.obligations.first)
        let rate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .usd, destination: .eur), rate: ExactDecimal("0.9"),
            provenance: RateProvenance(source: "User", date: executionDay(3)))
        records.rates = [rate]
        records.coverage.append(
            try PaidCoverage(
                metadata: metadata, obligation: ScopedReference(spaceID: base.basis.spaceID, id: obligation.id),
                actualComponent: actual,
                amounts: CoverageAmounts(
                    obligationMoney: Money("90", currency: .eur), actualMoney: Money("100", currency: .usd),
                    exchangeRate: rate)))
        let run = try ForecastRun.evaluate(read: forecastRead(base, records: records), currentReadBasis: base.basis)
        for currency in [Currency.eur, .usd] {
            if case .partial(let missing) = try coverage(of: currency, in: run) {
                #expect(missing.contains { $0.hasPrefix("covered outside horizon") })
            } else {
                Issue.record("\(currency.code) path must be partial")
            }
        }
    }
}

extension ForecastRunBoundaryTests {
    @Test func inverseOnlyRateConvertsTheReportingPathAndCountsAsConversionPath() throws {
        let basis = try executionBasis()
        let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        var records = ForecastRecords()
        for currency in [Currency.usd, .eur] {
            let unit = try forecastUnit(&records, metadata: metadata, currency: currency)
            if currency == .usd {
                records.startingBalances[ScopedReference(spaceID: basis.spaceID, id: unit.id)] = .anchored(
                    try Money("120", currency: .usd))
            }
        }
        let inverseRate = try ExchangeRateBasis(
            pair: CurrencyPair(source: .eur, destination: .usd), rate: ExactDecimal("1.2"),
            provenance: RateProvenance(source: "Synthetic", date: executionDay()))
        records.rates = [inverseRate]
        let read = try ForecastRead(
            basis: basis, cutoff: executionDay(),
            horizon: FinancialDateRange(start: executionDay(), end: executionDay(7)), reportingCurrency: .eur,
            records: records)
        let run = try ForecastRun.evaluate(read: read, currentReadBasis: basis)
        #expect(run.reportingPath.initial == MoneyCalculations.quantity(try Money("100", currency: .eur)))
        #expect(!run.gaps.contains(.conversion(CurrencyPair(source: .usd, destination: .eur))))
        guard case .partial = run.reportingPath.coverage else {
            Issue.record("the missing EUR balance must leave a known but partial path")
            return
        }
    }
}

extension ForecastRunBoundaryTests {
    @Test func idleCurrencyWithoutRateAddsNoConversionGap() throws {
        let read = try coveredForecastRead()
        var records = read.records
        let metadata = try RecordMetadata(spaceID: read.basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
        let unit = try forecastUnit(&records, metadata: metadata, currency: .usd)
        let reference = ScopedReference(spaceID: read.basis.spaceID, id: unit.id)
        records.startingBalances[reference] = .anchored(try Money("0", currency: .usd))
        let idle = try ForecastRun.evaluate(read: forecastRead(read, records: records), currentReadBasis: read.basis)
        #expect(idle.isComplete)

        records.startingBalances[reference] = .anchored(try Money("1", currency: .usd))
        let funded = try ForecastRun.evaluate(read: forecastRead(read, records: records), currentReadBasis: read.basis)
        #expect(funded.gaps == [.conversion(CurrencyPair(source: .usd, destination: .eur))])
    }
}

private func forecastUnit(
    _ records: inout ForecastRecords, metadata: RecordMetadata, currency: Currency
) throws -> AccountUnit {
    let account = try Account(
        metadata: RecordMetadata(spaceID: metadata.spaceID, createdAt: Date(timeIntervalSince1970: 0)), name: "Cash",
        type: .cash)
    records.accounts.append(account)
    let unit = try AccountUnit(
        metadata: metadata, account: ScopedReference(spaceID: metadata.spaceID, id: account.id), currency: currency)
    records.units.append(unit)
    return unit
}

private func forecastRead(_ read: ForecastRead, records: ForecastRecords) throws -> ForecastRead {
    try ForecastRead(
        basis: read.basis, cutoff: read.cutoff, horizon: read.horizon,
        reportingCurrency: read.reportingCurrency, records: records)
}

private func forecastReadWithUSDUnit() throws -> ForecastRead {
    let read = try coveredForecastRead()
    var records = read.records
    let metadata = try RecordMetadata(spaceID: read.basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
    let unit = try forecastUnit(&records, metadata: metadata, currency: .usd)
    records.startingBalances[ScopedReference(spaceID: read.basis.spaceID, id: unit.id)] = .anchored(
        try Money("100", currency: .usd))
    return try forecastRead(read, records: records)
}

private func coverage(of currency: Currency, in run: ForecastRun) throws -> CalculationCoverage {
    try #require(run.currencyPaths.first { $0.currency == currency }).coverage
}

private func disputedForecastRead(disputed: Money) throws -> ForecastRead {
    let basis = try executionBasis()
    let metadata = try RecordMetadata(spaceID: basis.spaceID, createdAt: Date(timeIntervalSince1970: 0))
    var records = ForecastRecords()
    let unit = try forecastUnit(&records, metadata: metadata, currency: .eur)
    let component = try EventComponent(metadata: metadata, purpose: .expense, amount: Money("100", currency: .eur))
    let actual = ScopedReference(spaceID: basis.spaceID, id: component.id)
    let movement = try AccountMovement(
        metadata: metadata, component: actual, unit: unit, amount: Money("-100", currency: .eur))
    let obligation = try Obligation(
        metadata: metadata,
        terms: ObligationTerms(direction: .payable, due: Money("100", currency: .eur), dueDate: executionDay(6)))
    let reference = ScopedReference(spaceID: basis.spaceID, id: obligation.id)
    records.startingBalances[ScopedReference(spaceID: basis.spaceID, id: unit.id)] = .anchored(
        try Money("500", currency: .eur))
    let event = try LedgerEvent(
        metadata: metadata,
        dates: DateRoles(financialDate: executionDay(9), recordedAt: Date(timeIntervalSince1970: 0)),
        content: LedgerEventContent(components: [component], movements: [movement]))
    records.events = [event]
    records.obligations = [obligation]
    let amounts = try CoverageAmounts(
        obligationMoney: Money("100", currency: .eur), actualMoney: Money("100", currency: .eur))
    let coverage = try PaidCoverage(
        metadata: metadata, obligation: reference, actualComponent: actual, amounts: amounts)
    records.coverage = [coverage]
    records.settlements[reference] = ObligationSettlement(disputed: disputed)
    return try ForecastRead(
        basis: basis, cutoff: executionDay(),
        horizon: FinancialDateRange(start: executionDay(), end: executionDay(10)), reportingCurrency: .eur,
        records: records)
}
