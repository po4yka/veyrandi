public import Foundation
public import VeyrandiCore

extension ExactRational {
    public func quantizedIfRepresentable(scale: Int) -> QuantizedDecimal? {
        do { return try quantized(using: DecimalQuantization(scale: scale)) } catch { return nil }
    }

    public func percentIfRepresentable(scale: Int) -> QuantizedDecimal? {
        do {
            return try multiplied(by: ExactRational(ExactDecimal("100")))
                .quantized(using: DecimalQuantization(scale: scale))
        } catch { return nil }
    }

    public func dividedIfAvailable(by other: ExactRational) -> ExactRational? {
        do { return try divided(by: other) } catch { return nil }
    }

    public func comparedIfAvailable(to other: ExactRational) -> ComparisonResult? {
        do { return try compared(to: other) } catch { return nil }
    }
}

extension ExactDecimal {
    public func shareIfAvailable(of whole: ExactDecimal, scale: Int) -> ExactDecimal? {
        do {
            return try ExactRational(self).divided(by: ExactRational(whole))
                .quantized(using: DecimalQuantization(scale: scale)).value
        } catch { return nil }
    }
}

extension NativeOverviewTrip {
    public func togglingClosedIfAvailable() -> NativeOverviewTrip? {
        do { return try with(isClosed: !isClosed) } catch { return nil }
    }

    public func replacingExtrasIfAvailable(_ extras: NativeTripExtras) -> NativeOverviewTrip? {
        do { return try with(extras: extras) } catch { return nil }
    }
}

extension NativeTripSharing {
    public static func ifValid(
        members: [String], payers: [UUID: Int], settlements: [NativeTripSettlement]
    ) -> NativeTripSharing? {
        do { return try NativeTripSharing(members: members, payers: payers, settlements: settlements) } catch {
            return nil
        }
    }

    public func removingMembersIfAvailable(at offsets: IndexSet) -> NativeTripSharing? {
        do { return try removingMembers(at: offsets) } catch { return nil }
    }
}

extension NativeTripCategoryBudget {
    public static func ifValid(category: EntityID<VeyrandiCore.Category>, planned: Money) -> NativeTripCategoryBudget? {
        do { return try NativeTripCategoryBudget(category: category, planned: planned) } catch { return nil }
    }
}

extension NativeTripBalance {
    public static func balancesIfAvailable(
        _ trip: NativeOverviewTrip, ledger: LedgerBook, today: FinancialDate
    ) -> [NativeTripCurrencyBalance]? {
        do { return try balances(trip, ledger: ledger, today: today) } catch { return nil }
    }
}

extension NativeTripCategorySpending {
    public static func readIfAvailable(
        trip: NativeOverviewTrip, read: FinancialEngineRead, today: FinancialDate, rates: [ExchangeRateBasis]
    ) -> NativeTripCategorySpending? {
        do { return try Self.read(trip: trip, read: read, today: today, rates: rates) } catch { return nil }
    }
}

extension NativeOverviewTripProjection {
    public static func calculateIfAvailable(
        trip: NativeOverviewTrip, read: FinancialEngineRead, today: FinancialDate, rates: [ExchangeRateBasis]
    ) -> NativeOverviewTripProjection? {
        do { return try calculate(trip: trip, read: read, today: today, rates: rates) } catch { return nil }
    }
}

extension NativeWorkResolved {
    public func calculateIfAvailable(
        read: FinancialEngineRead, cutoff: FinancialDate, rates: [ExchangeRateBasis]
    ) -> NativeWorkResult? {
        do { return try calculate(read: read, cutoff: cutoff, rates: rates) } catch { return nil }
    }
}

extension NativeWorkComparison {
    public static func resolveIfAvailable(
        _ inputs: NativeOverviewWorkInsight, jobs: [NativeJob], plans: [NativePlan], book: LedgerBook?,
        read: FinancialEngineRead
    ) -> Result<NativeWorkResolved, NativeWorkGap>? {
        do { return try resolve(inputs, jobs: jobs, plans: plans, book: book, read: read) } catch {
            NativeFailureLog.record("work comparison", error)
            return nil
        }
    }
}
