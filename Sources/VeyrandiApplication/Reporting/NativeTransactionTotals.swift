public import VeyrandiCore

public struct NativeTransactionTimeBasis: Sendable {
    let time: NativeLifeTime
    let refunds: NativeLifeTimeRefunds

    public init(time: NativeLifeTime, refunds: NativeLifeTimeRefunds) {
        self.time = time
        self.refunds = refunds
    }

    func parts(
        for component: EventComponent, amount: ExactDecimal, on date: FinancialDate, flow: ReportFlow,
        category: ScopedReference<VeyrandiCore.Category>?
    ) throws
        -> [NativeLifeTimePart]
    {
        let currency = component.amount.currency
        if flow.refund {
            let original = Money(amount, currency: currency)
            if let category {
                return try refunds.parts(component: component.id, original: original, date: date, category: category.id)
            }
            return try refunds.parts(component: component.id, original: original, date: date)
        }
        return [
            .init(kind: flow.income ? .income : .expense, amount: ExactRational(amount), currency: currency, date: date)
        ]
    }
}

public struct NativeTransactionTotals: Hashable, Sendable {
    public struct Line: Hashable, Sendable {
        public let income: Money
        public let expense: Money
        public let difference: Money

        public init(income: Money, expense: Money, difference: Money) {
            self.income = income
            self.expense = expense
            self.difference = difference
        }
    }

    public let lines: [Line]
    public private(set) var life: NativeLifeTimeFlow?

    #if DEBUG
        package init(lines: [Line]) { self.lines = lines }
    #endif

    public init(
        records: [LedgerEvent], category: ScopedReference<VeyrandiCore.Category>? = nil, everyCurrency: Bool = false,
        lifeTime: NativeTransactionTimeBasis? = nil
    ) throws {
        var sides: [Currency: (income: ExactDecimal, expense: ExactDecimal)] = [:]
        var parts: [NativeLifeTimePart] = []
        for event in records where !event.content.annotations.excludedFromReports {
            for component in event.components {
                let flow = try ReportFlow.kind(component: component, movements: event.movements)
                if everyCurrency, category == nil, sides[component.amount.currency] == nil {
                    sides[component.amount.currency] = (.zero, .zero)
                }
                guard flow.income || flow.expense || flow.refund else { continue }
                var amount = component.amount.amount
                if let category {
                    let shares = event.content.classifications.filter {
                        $0.component.id == component.id && $0.category == category
                    }
                    guard !shares.isEmpty else { continue }
                    amount = try shares.reduce(ExactDecimal.zero) { try $0.adding($1.amount.amount) }
                }
                var side = sides[component.amount.currency] ?? (.zero, .zero)
                if flow.income { side.income = try side.income.adding(amount) }
                if flow.expense { side.expense = try side.expense.adding(amount) }
                if flow.refund { side.expense = try side.expense.subtracting(amount) }
                sides[component.amount.currency] = side
                if let lifeTime {
                    parts += try lifeTime.parts(
                        for: component, amount: amount, on: event.dates.financialDate, flow: flow, category: category)
                }
            }
        }
        life = lifeTime?.time.flow(parts)
        lines = try sides.sorted { $0.key.code < $1.key.code }.map { currency, side in
            .init(
                income: Money(side.income, currency: currency), expense: Money(side.expense, currency: currency),
                difference: Money(try side.income.subtracting(side.expense), currency: currency))
        }
    }
}
