public import Foundation
public import VeyrandiCore

extension ExactRational {
    public func quantizedValueIfRepresentable(using policy: DecimalQuantization) -> ExactDecimal? {
        do { return try quantized(using: policy).value } catch { return nil }
    }
}

extension ExactDecimal {
    public func scaledIfRepresentable(times factor: Int64, over divisor: Int64) -> ExactDecimal? {
        do {
            return try ExactRational(self).multiplied(by: ExactRational(ExactDecimal(integer: factor)))
                .divided(by: ExactRational(ExactDecimal(integer: divisor)))
                .quantized(using: .tenBillionths).value
        } catch { return nil }
    }
}

extension MoneyCalculations {
    public static func moneyIfRepresentable(
        _ quantity: ExactQuantity, using policy: DecimalQuantization
    ) -> Money? {
        do { return try quantize(quantity, using: policy).money } catch { return nil }
    }
}

extension PayAdjustments {
    public static func ifValid(overtimeMultiplier: ExactDecimal, userDeductionRate: ExactDecimal) -> PayAdjustments? {
        do {
            return try PayAdjustments(overtimeMultiplier: overtimeMultiplier, userDeductionRate: userDeductionRate)
        } catch { return nil }
    }
}

extension PayDefinition {
    public static func ifValid(basis: PayBasis, adjustments: PayAdjustments) -> PayDefinition? {
        do { return try PayDefinition(basis: basis, adjustments: adjustments) } catch { return nil }
    }
}

extension NativeShoppingEstimate {
    public static func ifAvailable(_ list: NativeShoppingList) -> NativeShoppingEstimate? {
        do { return try NativeShoppingEstimate(list) } catch { return nil }
    }

    public static func discountExceedsLineIfAvailable(_ item: NativeShoppingItem) -> Bool? {
        do { return try discountExceedsLine(item) } catch { return nil }
    }
}

extension NativeLifeBook {
    public static func acceptsJobs(_ jobs: [NativeJob]) -> Bool {
        do {
            try NativeLifeBook(jobs: jobs).validate()
            return true
        } catch { return false }
    }
}

extension NativeOwnedItems {
    public static func warrantySummaryIfAvailable(
        _ item: NativeOwnedItem, read: FinancialEngineRead, cutoff: FinancialDate
    ) -> WarrantyDateSummary? {
        do { return try warrantySummary(item, read: read, cutoff: cutoff) } catch { return nil }
    }

    public static func reminderRequestsIfAvailable(
        _ book: NativeLifeBook, today: FinancialDate
    ) -> [NativeWarrantyReminderRequest]? {
        do { return try reminderRequests(book, today: today) } catch { return nil }
    }
}

extension NativeOwnedItemTime {
    public static func makeIfAvailable(
        _ item: NativeOwnedItem, ledger: LedgerBook, today: FinancialDate, lifeTime: NativeLifeTime?
    ) -> NativeOwnedItemTime? {
        do { return try make(item, ledger: ledger, today: today, lifeTime: lifeTime) } catch { return nil }
    }
}

extension NativeHabitRecords {
    public static func summaryIfAvailable(
        _ habit: NativeHabit, read: FinancialEngineRead, cutoff: FinancialDate
    ) -> Summary? {
        do { return try summary(habit, read: read, cutoff: cutoff) } catch { return nil }
    }
}

extension NativeWorkRecords {
    public static func summaryIfAvailable(
        _ job: NativeJob, read: FinancialEngineRead, cutoff: FinancialDate
    ) -> Summary? {
        do { return try summary(job, read: read, cutoff: cutoff) } catch { return nil }
    }

    public static func purchaseHoursIfAvailable(
        for price: Money, job: NativeJob, on day: FinancialDate
    ) -> PurchaseHours? {
        do { return try purchaseHours(for: price, job: job, on: day) } catch { return nil }
    }
}

extension NativeWeekendSpending {
    public static func readIfAvailable(
        _ window: NativeWeekendWindow, read: FinancialEngineRead, today: FinancialDate, currency: Currency,
        rates: [ExchangeRateBasis]
    ) -> NativeWeekendSpending? {
        do {
            return try Self.read(window, read: read, today: today, currency: currency, rates: rates)
        } catch { return nil }
    }
}

extension NativeRecordActions {
    public static func trashEventsIfAvailable(
        _ selected: [ScopedReference<LedgerEvent>], book: LedgerBook, deviceID: UUID, operationID: UUID,
        at instant: Date
    ) -> LedgerCommand? {
        do {
            return try trash(selected, book: book, deviceID: deviceID, operationID: operationID, at: instant)
        } catch { return nil }
    }
}
