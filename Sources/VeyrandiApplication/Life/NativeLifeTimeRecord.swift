public import VeyrandiCore

public struct NativeLifeTimeRecord: Sendable {
    public struct Line: Identifiable, Sendable {
        public let id: EntityID<EventComponent>
        public let amount: Money
        public let expense: Bool
        public let income: Bool
        public let time: Result<NativeLifeTimeValue, LifeTimeGap>
    }

    public let lines: [Line]
    public let cost: Result<NativeLifeTimeValue, LifeTimeGap>?

    public init(event: LedgerEvent, time: NativeLifeTime, refunds: NativeLifeTimeRefunds) throws {
        var lines: [Line] = []
        var costHours: ExactRational?
        var costGap: LifeTimeGap?
        let date = event.dates.financialDate
        for part in event.components {
            let flow = try ReportFlow.kind(component: part, movements: event.movements)
            guard flow.expense || flow.income || flow.refund else { continue }
            let result: Result<NativeLifeTimeValue, LifeTimeGap>
            if flow.refund {
                result = try time.refundValue(component: part, on: date, refunds: refunds)
            } else {
                switch try time.equivalent(of: part.amount, on: date) {
                case .failure(let gap): result = .failure(gap)
                case .success(let equivalent): result = .success(try NativeLifeTimeValue(hours: equivalent.hours))
                }
            }
            if flow.expense {
                switch result {
                case .failure(let gap): costGap = costGap ?? gap
                case .success(let value): costHours = try (costHours ?? .zero).adding(value.hours)
                }
            }
            lines.append(
                .init(
                    id: part.id, amount: flow.expense ? try part.amount.negated() : part.amount,
                    expense: flow.expense, income: flow.income, time: result))
        }
        self.lines = lines
        if let costGap {
            cost = .failure(costGap)
        } else {
            cost = try costHours.map { .success(try NativeLifeTimeValue(hours: $0)) }
        }
    }
}
