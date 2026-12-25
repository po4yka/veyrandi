public import Foundation
public import VeyrandiCore

extension NativeDebtRateInput {
    public static func value(_ text: String, localeIdentifier: String) -> ExactDecimal? {
        do {
            return try parse(text, localeIdentifier: localeIdentifier)
        } catch {
            return nil
        }
    }
}

public enum NativePercentFraction {
    public static func value(percent: ExactDecimal) -> ExactDecimal? {
        do {
            return try ExactDecimal("\(percent.decimalValue / 100)")
        } catch {
            return nil
        }
    }

    public static func roundedPercent(_ fraction: ExactRational) -> ExactDecimal? {
        do {
            return try fraction.multiplied(by: ExactRational(ExactDecimal("100")))
                .quantized(using: .init(scale: 1)).value
        } catch {
            return nil
        }
    }
}

extension NativeCapitalGrowthProjection {
    public static func result(
        _ input: NativeCapitalGrowthInput, read: FinancialEngineRead, today: FinancialDate
    ) -> NativeCapitalGrowthResult? {
        do {
            return try calculate(input, read: read, today: today)
        } catch {
            return nil
        }
    }
}

extension DebtPosition {
    public var remaining: ExactQuantity? {
        do {
            return try balance
        } catch {
            return nil
        }
    }

    var balance: ExactQuantity {
        get throws { try principal.adding(interest).adding(fees).subtracting(overpayment) }
    }
}

public enum NativeDebtPositionRead {
    public static func value(for source: DebtPlan, read: FinancialEngineRead, cutoff: FinancialDate) -> DebtPosition? {
        do {
            let context = try FinancialCalculationContext(
                basis: read.basis, cutoff: cutoff, reportingCurrency: source.debt.definition.principal.currency)
            let input = try source.calculation(events: read.ledger.events)
            return try DebtEngine.evaluate(input, context: context, currentBasis: read.basis).value
        } catch {
            return nil
        }
    }
}

extension NativeDebtPaymentTimeline {
    public static func value(_ source: DebtPlan, read: FinancialEngineRead, cutoff: FinancialDate) -> Self? {
        do {
            return try evaluate(source, read: read, cutoff: cutoff)
        } catch {
            return nil
        }
    }
}

extension NativeDebtCourse {
    public static func value(
        _ source: DebtPlan, position: DebtPosition, timeline: NativeDebtPaymentTimeline?, cutoff: FinancialDate
    ) -> Self? {
        do {
            return try evaluate(source, position: position, timeline: timeline, cutoff: cutoff)
        } catch {
            return nil
        }
    }
}

extension NativeDebtInput {
    public static func value(editing source: DebtPlan) -> Self? {
        do {
            return try Self(editing: source)
        } catch {
            return nil
        }
    }
}

extension NativeDebtPayoffDates {
    public static func firstMonthly(onDayOf anchor: FinancialDate, after cutoff: FinancialDate) -> FinancialDate? {
        do {
            return try monthly(onDayOf: anchor, after: cutoff, count: 1).first
        } catch {
            return nil
        }
    }
}

extension DebtSettlementAmounts {
    public var total: Money? {
        do {
            return try principal.adding(interest).adding(fees)
        } catch {
            return nil
        }
    }
}

extension RetainedDebtPayoff {
    public var totalPaid: Money? {
        do {
            return try rows.reduce(Money(.zero, currency: budget.currency)) { try $0.adding($1.total) }
        } catch {
            return nil
        }
    }
}

extension NativeInvestmentOpening {
    public static func value(
        quantity: ExactDecimal, ownershipPercent: ExactDecimal, cost: Money?, price: Money? = nil
    ) -> Self? {
        do {
            return try Self(quantity: quantity, ownershipPercent: ownershipPercent, cost: cost, price: price)
        } catch {
            return nil
        }
    }
}

extension NativeInvestmentPriceInput {
    public static func value(source: InvestmentAsset, cutoff: FinancialDate, editing: PriceObservation?) -> Self? {
        do {
            return try Self(source: source, cutoff: cutoff, editing: editing)
        } catch {
            return nil
        }
    }
}

extension NativeInvestmentActionInput {
    public var earliestDate: FinancialDate? {
        do {
            return try source.position.basis.asOf.adding(days: 1)
        } catch {
            return nil
        }
    }
}

public enum NativeInvestmentCalculation {
    public static func value(
        _ source: InvestmentHoldingPlan, read: FinancialEngineRead, cutoff: FinancialDate, at instant: Date
    ) -> InvestmentEvaluation? {
        do {
            return try InvestmentEngine.evaluate(source, read: read.investments, cutoff: cutoff, at: instant)
        } catch {
            return nil
        }
    }

    public static func gain(_ evaluation: InvestmentEvaluation?) -> ExactQuantity? {
        do {
            return try evaluation?.gain()
        } catch {
            return nil
        }
    }

    public static func lotQuantity(lot: ScopedReference<CostLot>, quantity: ExactDecimal) -> SpecificLotQuantity? {
        do {
            return try SpecificLotQuantity(lot: lot, quantity: quantity)
        } catch {
            return nil
        }
    }
}

extension NoncashPosition {
    public func ownedValueIfKnown(asOf day: FinancialDate) -> ExactQuantity? {
        do {
            return try ownedValue(asOf: day)
        } catch {
            return nil
        }
    }

    public func isStaleIfKnown(asOf day: FinancialDate) -> Bool {
        do {
            return try isStale(asOf: day)
        } catch {
            return false
        }
    }
}

extension NativePortfolioReview {
    public static func value(_ read: FinancialEngineRead, query: NativeOverviewQuery) -> Self? {
        do {
            return try Self.read(read, query: query)
        } catch {
            return nil
        }
    }
}

public struct NativeOverviewValuation: Sendable {
    public let rates: [ExchangeRateBasis]
    public let instant: Date
    public let timeZone: TimeZone

    public init(rates: [ExchangeRateBasis], instant: Date, timeZone: TimeZone) {
        self.rates = rates
        self.instant = instant
        self.timeZone = timeZone
    }
}

extension NativeOverviewQuery {
    public static func value(
        period: FinancialDateRange, today: FinancialDate, firstWeekday: Int, reportingCurrency: Currency,
        valuation: NativeOverviewValuation
    ) -> Self? {
        do {
            return try Self(
                period: period, today: today, firstWeekday: firstWeekday, reportingCurrency: reportingCurrency,
                rates: valuation.rates, valuationInstant: valuation.instant, timeZone: valuation.timeZone)
        } catch {
            return nil
        }
    }
}

extension NativeCapitalSnapshotPreparation {
    public static func monthEndsIfPreparable(
        query: NativeOverviewQuery, read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) -> NativeCapitalSnapshotPrepared? {
        do { return try monthEnds(query: query, read: read, deviceID: deviceID, at: instant) } catch { return nil }
    }
}

extension NativeInvestmentRetainedPreparation {
    public static func openingIfAvailable(
        _ retained: NativeReviewedLedgerCommand, read: FinancialEngineRead
    ) -> NativeInvestmentOpeningPrepared? {
        do { return try opening(retained, read: read) } catch { return nil }
    }

    public static func tradeIfAvailable(
        _ retained: NativeReviewedLedgerCommand, read: FinancialEngineRead
    ) -> NativeInvestmentTradePrepared? {
        do { return try trade(retained, read: read) } catch { return nil }
    }
}

extension NativeInvestmentReversalPreparation {
    public static func retainedIfAvailable(
        _ command: NativeReviewedLedgerCommand, read: FinancialEngineRead
    ) -> NativeInvestmentReversalPrepared? {
        do { return try retained(command, read: read) } catch { return nil }
    }
}

extension NativeInvestmentActionPreparation {
    public static func retainedIfAvailable(
        _ command: NativeReviewedLedgerCommand, read: FinancialEngineRead
    ) -> NativeInvestmentActionPrepared? {
        do { return try retained(command, read: read) } catch { return nil }
    }
}

extension NativeActionReversalPreparation {
    public static func retainedIfAvailable(
        _ command: NativeReviewedLedgerCommand, read: FinancialEngineRead
    ) -> NativeActionReversalPrepared? {
        do { return try retained(command, read: read) } catch { return nil }
    }
}
