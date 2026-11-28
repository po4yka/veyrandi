public import Foundation
public import VeyrandiCore

extension LedgerBook {
    public func anchoredBalanceIfAvailable(for unit: ScopedReference<AccountUnit>, asOf day: FinancialDate) -> Money? {
        do {
            if case .anchored(let money) = try balance(for: unit, asOf: day).basis { return money }
            return nil
        } catch { return nil }
    }

    public func reconcileIfAvailable(
        unit: ScopedReference<AccountUnit>, asOf cutoff: FinancialDate, statement: Money, at instant: Date
    ) -> Reconciliation? {
        do {
            return try reconcile(unit: unit, asOf: cutoff, statement: statement, at: instant)
        } catch { return nil }
    }
}

extension Reconciliation {
    public var differenceIfAvailable: Money? {
        do { return try difference } catch { return nil }
    }
}

extension Money {
    public func subtractingIfAvailable(_ other: Money) -> Money? {
        do { return try subtracting(other) } catch { return nil }
    }

    public var hasEntryPrecision: Bool {
        do {
            try requireEntryPrecision()
            return true
        } catch { return false }
    }
}

extension NativeBalanceHistory {
    public static func makeIfAvailable(
        book: LedgerBook, unit: ScopedReference<AccountUnit>, today: FinancialDate
    ) -> NativeBalanceHistory? {
        do { return try make(book: book, unit: unit, today: today) } catch { return nil }
    }
}

extension NativeDeposit {
    public static func stateIfAvailable(of deposit: LedgerEvent, in book: LedgerBook) -> NativeDepositState? {
        do { return try state(of: deposit, in: book) } catch { return nil }
    }
}

extension NativePurchaseRefund {
    public static func remainingIfAvailable(of expense: LedgerEvent, in book: LedgerBook) -> Money? {
        do { return try remaining(of: expense, in: book) } catch { return nil }
    }

    public static func rateDifferenceIfAvailable(
        of expense: LedgerEvent, amount: Money, credited: Money, in book: LedgerBook
    ) -> Money? {
        do {
            return try rateDifference(of: expense, amount: amount, credited: credited, in: book)
        } catch { return nil }
    }

    public static func sharesIfAvailable(
        of expense: LedgerEvent, amount: Money, in book: LedgerBook,
        categories: [EntityID<ClassificationSplit>: EntityID<VeyrandiCore.Category>?]
    ) -> [CategoryShare] {
        do {
            return try shares(of: expense, amount: amount, in: book, categories: categories)
        } catch { return [] }
    }
}

extension NativeWaitDecisions {
    public static func matchesIfAvailable(
        for event: EntityID<LedgerEvent>, book: NativePurchaseBook, ledger: LedgerBook
    ) -> [NativePurchaseWait] {
        do { return try matches(for: event, book: book, ledger: ledger) } catch { return [] }
    }

    public static func varianceIfAvailable(_ wait: NativePurchaseWait, actual: Money) -> Money? {
        do { return try variance(wait, actual: actual) } catch { return nil }
    }
}

extension NativePurchaseReviews {
    public static func eligiblePurchaseIfAvailable(
        _ event: EntityID<LedgerEvent>, ledger: LedgerBook, book: NativePurchaseBook,
        reportingCurrency: Currency?, rates: [ExchangeRateBasis], today: FinancialDate
    ) -> NativeReviewablePurchase? {
        do {
            return try eligible(
                ledger: ledger, book: book, reportingCurrency: reportingCurrency, rates: rates, today: today
            ).first(where: { $0.event == event })
        } catch { return nil }
    }
}

extension NativeRecordSplit {
    public static func remainderIfAvailable(of event: LedgerEvent, amounts: [Money]) -> Money? {
        do { return try remainder(of: event, amounts: amounts) } catch { return nil }
    }
}

extension NativeRecordActions {
    public static func restoreIfAvailable(
        _ selected: ScopedReference<TrashGroup>, book: LedgerBook, deviceID: UUID, operationID: UUID, at instant: Date
    ) -> LedgerCommand? {
        do {
            return try restore(selected, book: book, deviceID: deviceID, operationID: operationID, at: instant)
        } catch { return nil }
    }

    public static func revertIfAvailable(
        _ change: (edited: LedgerEvent, prior: LedgerEvent), book: LedgerBook, deviceID: UUID, operationID: UUID,
        at instant: Date
    ) -> LedgerCommand? {
        do {
            return try revert(change, book: book, deviceID: deviceID, operationID: operationID, at: instant)
        } catch { return nil }
    }
}

extension NativeTemplateSeed {
    public static func templateIfAvailable(
        from event: LedgerEvent, in book: LedgerBook, at instant: Date
    ) -> EntryTemplate? {
        do { return try template(from: event, in: book, at: instant) } catch { return nil }
    }
}

extension NativeMonthStep {
    public static func stepIfAvailable(_ range: FinancialDateRange, by months: Int) -> FinancialDateRange? {
        do { return try step(range, by: months) } catch { return nil }
    }
}

extension FinancialDateRange {
    public static func ifValid(start: FinancialDate, end: FinancialDate) -> FinancialDateRange? {
        do { return try FinancialDateRange(start: start, end: end) } catch { return nil }
    }
}

extension NativeOverviewScope {
    public func accepts(_ read: FinancialEngineRead) -> Bool {
        do {
            try require(read)
            return true
        } catch { return false }
    }
}
