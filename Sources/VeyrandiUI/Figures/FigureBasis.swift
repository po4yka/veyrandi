import VeyrandiApplication
import VeyrandiCore

struct FigureBasis {
    private let time: NativeLifeTime

    init(_ time: NativeLifeTime) { self.time = time }

    func expense(_ report: NativeLifeTimeReportParts) -> NativeLifeTimeFlow? { time.expense(report) }

    func flow(_ parts: [NativeLifeTimePart]) -> NativeLifeTimeFlow { time.flow(parts) }

    func baseline(_ history: NativeCategoryHistory) -> ExactRational? { history.baselineHours(in: time) }

    func hours(_ money: Money, on day: FinancialDate) -> ExactRational? { time.value(of: money, on: day)?.hours }

    func total(_ amounts: [(amount: Money, date: FinancialDate)]) -> ExactRational? { time.total(amounts)?.hours }

    func budget(_ pace: NativeBudgetPace, today: FinancialDate) -> NativeBudgetTime? {
        pace.shownTime(in: time, today: today)
    }

    func budget(
        _ pace: NativeBudgetPace, today: FinancialDate, after day: NativeBudgetPace.Day
    ) -> (spending: ExactRational, spent: ExactRational, left: ExactRational)? {
        pace.shownTime(in: time, today: today, after: day)
    }

    func even(_ pace: NativeBudgetPace, today: FinancialDate) -> (even: ExactRational, ahead: ExactRational?)? {
        pace.evenTime(in: time, today: today)
    }

    func periods(
        _ plan: BudgetPlan, calculations: [BudgetPeriodCalculation],
        at context: (FinancialEngineRead, FinancialDate, [ExchangeRateBasis])
    ) -> [EntityID<BudgetPeriod>: NativeBudgetTime] {
        NativeBudgetTime.periods(in: time, plan: plan, calculations: calculations, at: context)
    }

    func envelopes(
        _ plan: BudgetPlan, rows: [NativeBudgetEnvelopeFigures],
        at source: (read: FinancialEngineRead, today: FinancialDate, rates: [ExchangeRateBasis])
    ) -> [EntityID<BudgetRule>: NativeBudgetTime] {
        NativeBudgetEnvelopeAnalysis.times(plan, rows: rows, at: source, in: time)
    }

    func cap(_ status: NativeCapStatus, today: FinancialDate) -> NativeCapTime? { status.time(in: time, today: today) }

    func challenge(
        _ challenge: NativeSpendingChallenge, ledger: LedgerBook, today: FinancialDate, over: Bool
    ) -> (spent: ExactRational, left: ExactRational)? {
        NativeChallenges.time(challenge, ledger: ledger, today: today, over: over, in: time)
    }

    func owned(_ item: NativeOwnedItem, ledger: LedgerBook, today: FinancialDate) -> NativeOwnedItemTime? {
        NativeOwnedItemTime.makeIfAvailable(item, ledger: ledger, today: today, lifeTime: time)
    }
}

extension FigureRenderer {
    static func amount(_ amount: ExactQuantity?, beside time: ExactRational?) -> ExactQuantity? {
        NativeLifeTime.follows(time, amount?.value) == nil ? nil : amount
    }
}
