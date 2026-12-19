public import Foundation
public import VeyrandiCore

public struct NativePurchaseCheckContext {
    public let read: FinancialEngineRead
    public let rates: [ExchangeRateBasis]?
    public let book: NativePurchaseBook
    public let today: FinancialDate
    public let now: Date

    public init(
        read: FinancialEngineRead, rates: [ExchangeRateBasis]?, book: NativePurchaseBook, today: FinancialDate,
        now: Date
    ) {
        self.read = read
        self.rates = rates
        self.book = book
        self.today = today
        self.now = now
    }
}

extension NativeChallenges {
    public static func expensesIfAvailable(
        _ challenge: NativeSpendingChallenge, ledger: LedgerBook, through cutoff: FinancialDate
    ) -> [NativeChallengeExpense] {
        do { return try expenses(challenge, ledger: ledger, through: cutoff) } catch { return [] }
    }

    public static func daysIfAvailable(
        _ challenge: NativeSpendingChallenge, ledger: LedgerBook, captures: [NativeWalletCapture], today: FinancialDate
    ) -> [(day: FinancialDate, state: NativeChallengeDay)]? {
        do { return try days(challenge, ledger: ledger, captures: captures, today: today) } catch { return nil }
    }

    public static func statusIfAvailable(
        _ challenge: NativeSpendingChallenge, read: FinancialEngineRead, rates: [ExchangeRateBasis]?,
        captures: [NativeWalletCapture], today: FinancialDate
    ) -> NativeChallengeStatus? {
        do {
            return try status(challenge, read: read, rates: rates, captures: captures, today: today)
        } catch { return nil }
    }
}

extension NativeCommitments {
    public static func capStatusIfAvailable(
        _ commitment: NativeSpendingCommitment, at now: Date, read: FinancialEngineRead,
        rates: [ExchangeRateBasis]?, today: FinancialDate
    ) -> NativeCapStatus? {
        guard case .cap(let category, let period, let limit)? = commitment.effectiveRule(at: now) else { return nil }
        do {
            return try status(category, period: period, limit: limit, read: read, rates: rates, today: today)
        } catch { return nil }
    }

    public static func waitDaysIfAvailable(
        for price: Money, commitments: [NativeSpendingCommitment], tiers: NativeWaitTiers, rates: NativeRatesToday,
        at now: Date
    ) -> NativeCheckLine<Int>? {
        do {
            return try waitDays(for: price, commitments: commitments, tiers: tiers, rates: rates, at: now)
        } catch { return nil }
    }
}

extension NativePurchaseChecks {
    public static func similarRecordsIfAvailable(
        _ input: NativePurchaseCheckInput, ledger: LedgerBook, today: FinancialDate
    ) -> [EntityID<LedgerEvent>] {
        do { return try similarRecords(input, ledger: ledger, today: today) } catch { return [] }
    }

    public static func evaluateIfAvailable(
        _ input: NativePurchaseCheckInput, context: NativePurchaseCheckContext
    ) -> NativePurchaseCheck? {
        do {
            return try evaluate(
                input, read: context.read, rates: context.rates, book: context.book, today: context.today,
                commitments: context.now)
        } catch { return nil }
    }

    public static func envelopeLineIfAvailable(
        _ input: NativePurchaseCheckInput, read: FinancialEngineRead, rates: NativeRatesToday, today: FinancialDate
    ) -> NativeCheckLine<NativeEnvelopeAfter>? {
        do { return try envelopeLine(input, read: read, rates: rates, today: today) } catch { return nil }
    }

    public static func allowanceLineIfAvailable(
        _ envelope: NativeCheckLine<NativeEnvelopeAfter>, today: FinancialDate
    ) -> NativeCheckLine<NativeAllowanceAfter>? {
        do { return try allowanceLine(envelope, today: today) } catch { return nil }
    }
}

extension NativeRatesToday {
    public static func forPurchaseIfAvailable(
        price: Money, read: FinancialEngineRead, rates: [ExchangeRateBasis]?, reportingCurrency: Currency?,
        today: FinancialDate
    ) -> NativeRatesToday? {
        do {
            return try forPurchase(
                price: price, read: read, rates: rates, reportingCurrency: reportingCurrency, today: today)
        } catch { return nil }
    }
}

extension NativePurchasePatterns {
    public static func smallIfAvailable(
        ledger: LedgerBook, threshold: Money, today: FinancialDate
    ) -> NativeSmallPurchases? {
        do { return try small(ledger: ledger, threshold: threshold, today: today) } catch { return nil }
    }
}

extension NativePurchaseReminders {
    public static func requestsIfAvailable(
        ledger: LedgerBook, book: NativePurchaseBook, reportingCurrency: Currency?, rates: [ExchangeRateBasis],
        today: FinancialDate
    ) -> [NativePurchaseReminderRequest]? {
        do {
            return try requests(
                ledger: ledger, book: book, reportingCurrency: reportingCurrency, rates: rates, today: today)
        } catch { return nil }
    }

    public static func movedIfAvailable(_ waits: [NativePurchaseWait], ledger: LedgerBook) -> [Money] {
        do { return try moved(waits, ledger: ledger) } catch { return [] }
    }
}

extension NativePurchaseReviews {
    public static func eligibleIfAvailable(
        ledger: LedgerBook, book: NativePurchaseBook, reportingCurrency: Currency?, rates: [ExchangeRateBasis],
        today: FinancialDate
    ) -> [NativeReviewablePurchase]? {
        do {
            return try eligible(
                ledger: ledger, book: book, reportingCurrency: reportingCurrency, rates: rates, today: today)
        } catch { return nil }
    }

    public static func dueIfAvailable(
        ledger: LedgerBook, book: NativePurchaseBook, reportingCurrency: Currency?, rates: [ExchangeRateBasis],
        today: FinancialDate
    ) -> [NativeReviewablePurchase]? {
        do {
            return try due(
                ledger: ledger, book: book, reportingCurrency: reportingCurrency, rates: rates, today: today)
        } catch { return nil }
    }

    public static func upcomingIfAvailable(
        ledger: LedgerBook, book: NativePurchaseBook, reportingCurrency: Currency?, rates: [ExchangeRateBasis],
        today: FinancialDate
    ) -> [NativeReviewablePurchase] {
        do {
            return try upcoming(
                ledger: ledger, book: book, reportingCurrency: reportingCurrency, rates: rates, today: today)
        } catch { return [] }
    }

    public static func returnRemindersIfAvailable(
        ledger: LedgerBook, book: NativePurchaseBook, today: FinancialDate
    ) -> [NativeReturnReminder] {
        do { return try returnReminders(ledger: ledger, book: book, today: today) } catch { return [] }
    }
}

extension NativeWaitDecisions {
    public static func candidatesIfAvailable(
        for wait: NativePurchaseWait, ledger: LedgerBook, taken: Set<EntityID<LedgerEvent>>
    ) -> [NativeWaitCandidate] {
        do { return try candidates(for: wait, ledger: ledger, taken: taken) } catch { return [] }
    }

    public static func notSpentIfAvailable(_ waits: [NativePurchaseWait]) -> [Money] {
        do { return try notSpent(waits) } catch { return [] }
    }
}

extension NativePurchaseWait {
    public var canReopen: Bool {
        var copy = self
        do {
            try copy.reopen()
            return true
        } catch { return false }
    }
}

extension NativePayInParts {
    public static func ifValid(
        count: Int, firstPayment: FinancialDate, fees: Money?, interest: Money?, every: NativePartsInterval
    ) -> NativePayInParts? {
        do {
            return try NativePayInParts(
                count: count, firstPayment: firstPayment, fees: fees, interest: interest, every: every)
        } catch { return nil }
    }
}

extension NativeWaitTiers {
    public static func ifValid(rows: [Row]) -> NativeWaitTiers? {
        do { return try NativeWaitTiers(rows: rows) } catch { return nil }
    }
}

extension NativeGoalSource {
    public static func ifValid(goal: SavingsGoal, target: FundingTarget) -> NativeGoalSource? {
        do { return try NativeGoalSource(goal: goal, target: target) } catch { return nil }
    }
}

extension NativeWalletConfirmation {
    public static func prepareIfAvailable(
        _ capture: NativeWalletCapture, unit: ScopedReference<AccountUnit>,
        category: ScopedReference<VeyrandiCore.Category>?, read: FinancialEngineRead,
        stamp: (deviceID: UUID, instant: Date)
    ) -> NativeEntryPrepared? {
        do {
            return try prepare(capture, unit: unit, category: category, read: read, stamp: stamp)
        } catch { return nil }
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
