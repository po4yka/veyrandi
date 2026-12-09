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

    public static func remainingIfAvailable(
        of expense: LedgerEvent, earlier: [EntityID<LedgerEvent>], in book: LedgerBook
    ) -> Money? {
        do { return try remaining(of: expense, earlier: earlier, in: book) } catch { return nil }
    }

    public static func overRefundIfAvailable(
        of expense: LedgerEvent, earlier: [EntityID<LedgerEvent>], in book: LedgerBook
    ) -> Money? {
        do { return try overRefund(of: expense, earlier: earlier, in: book) } catch { return nil }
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

extension FinancialDateRange {
    public static func ifValid(start: FinancialDate, end: FinancialDate) -> FinancialDateRange? {
        do { return try FinancialDateRange(start: start, end: end) } catch { return nil }
    }
}
