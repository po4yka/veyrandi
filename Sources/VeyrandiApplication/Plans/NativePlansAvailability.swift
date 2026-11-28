public import Foundation
public import VeyrandiCore

extension NativePlanComparison {
    public static func result(
        _ plan: NativePlan, read: FinancialEngineRead, cutoff: FinancialDate, rates: [ExchangeRateBasis],
        reporting: Currency
    ) -> Self? {
        do {
            return try compare(plan, read: read, cutoff: cutoff, rates: rates, reporting: reporting)
        } catch {
            return nil
        }
    }
}

extension NativePlanAnalysis {
    public static func portfolioResult(
        _ plans: [NativePlan], read: FinancialEngineRead, cutoff: FinancialDate, rates: [ExchangeRateBasis],
        reporting: Currency
    ) -> NativePlanPortfolio? {
        do {
            return try portfolio(plans, read: read, cutoff: cutoff, rates: rates, reporting: reporting)
        } catch {
            return nil
        }
    }

    public static func figures(
        _ plan: NativePlan, read: FinancialEngineRead, cutoff: FinancialDate, rates: [ExchangeRateBasis],
        reporting: Currency
    ) -> NativePlanFigures? {
        do {
            return try evaluate(plan, read: read, cutoff: cutoff, rates: rates, reporting: reporting)
        } catch {
            return nil
        }
    }
}

extension NativePlanFundingPreparation {
    public static func heldAmount(_ plan: NativePlan, currency: Currency, read: FinancialEngineRead) -> Money? {
        do {
            return try held(plan, currency: currency, read: read)
        } catch {
            return nil
        }
    }

    public static func heldPositive(_ plan: NativePlan, currency: Currency, read: FinancialEngineRead) -> Money? {
        guard let amount = heldAmount(plan, currency: currency, read: read), !amount.amount.isZero else { return nil }
        return amount
    }

    public static func releasePrepared(
        _ plan: NativePlan, amount: Money, read: FinancialEngineRead, context: NativePlanFundingContext
    ) -> NativePlanFundingPrepared? {
        do {
            return try release(plan, amount: amount, read: read, context: context)
        } catch {
            return nil
        }
    }

    public static func unassigned(read: FinancialEngineRead, cutoff: FinancialDate, currency: Currency) -> Money? {
        var records = FundingRecords()
        records.targets = read.ledger.planning.targets
        records.allocations = read.ledger.planning.allocations
        records.uses = read.ledger.planning.uses
        do {
            let captured = try read.fundingRead(cutoff: cutoff, reportingCurrency: currency, records: records)
            return try FundingEngine.evaluate(read: captured, currentReadBasis: read.basis).unassigned
        } catch {
            return nil
        }
    }
}

extension NativePlanLifecycle {
    public static func completionResult(
        _ plan: NativePlan, read: FinancialEngineRead, cutoff: FinancialDate
    ) -> NativePlanCompletion? {
        do {
            return try completion(plan, read: read, cutoff: cutoff)
        } catch {
            return nil
        }
    }
}

extension NativePlanRecords {
    public static func firstUnpaidStage(_ plan: NativePlan, paidByStage: [EntityID<PaymentStage>: Money])
        -> UnpaidStage?
    {
        do {
            return try firstUnpaid(plan, paidByStage: paidByStage)
        } catch {
            return nil
        }
    }

    public static func newRecordLink(
        _ event: EntityID<LedgerEvent>, payment: NativeEntryPlanPayment, plans: [NativePlan],
        read: FinancialEngineRead, context: NativePlanFundingContext
    ) -> Link? {
        do {
            return try linkNewRecord(event, payment: payment, plans: plans, read: read, context: context)
        } catch {
            return nil
        }
    }
}

extension NativePlanScenarioRun {
    public static func result(
        _ scenario: NativePlanScenario, plan: NativePlan, plans: [NativePlan], read: FinancialEngineRead,
        market: NativePlanScenarioMarket
    ) -> NativePlanScenarioResult? {
        do {
            return try evaluate(scenario, plan: plan, plans: plans, read: read, market: market)
        } catch {
            return nil
        }
    }
}

extension NativeWaitDecisions {
    public static func varianceAmount(_ wait: NativePurchaseWait, actual: Money) -> Money? {
        do {
            return try variance(wait, actual: actual)
        } catch {
            return nil
        }
    }
}

extension NativePlanTemplates {
    public static func duplicated(_ plan: NativePlan, name: String, at instant: Date) -> NativePlan? {
        do {
            return try duplicate(plan, name: name, at: instant)
        } catch {
            return nil
        }
    }

    public static func created(from template: NativePlanTemplate, at instant: Date) -> NativePlan? {
        do {
            return try plan(from: template, at: instant)
        } catch {
            return nil
        }
    }
}

extension NativePlanDiscovery.Filters {
    public var isValid: Bool {
        do {
            try validate()
            return true
        } catch {
            return false
        }
    }
}

extension NativePlanPurchase {
    public func availableTotal() -> Money? {
        do {
            return try total()
        } catch {
            return nil
        }
    }
}

extension NativePlan {
    public var stagesTotal: Money? {
        guard var total = stages.first?.amount else { return nil }
        do {
            for stage in stages.dropFirst() { total = try total.adding(stage.amount) }
            return total
        } catch {
            return nil
        }
    }
}
