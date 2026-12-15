import Foundation
import VeyrandiApplication
import VeyrandiCore

enum NativeAgentPlanTools {
    static let defaultDays = 30
    static let maximumDays = 366

    static func plans(_ book: NativeAgentBook) -> NativeAgentTool {
        NativeAgentTool(
            name: "plans", title: "Budgets, goals, and planned payments",
            summary: "The current period of each budget with its limit, spending, and remainder, the progress of "
                + "each goal, and the open planned payments and subscription charges from today through the next "
                + "\(defaultDays) days. An earlier from date adds overdue payments. A payment with the kind "
                + "income is money that the person expects to receive. The app calculates each "
                + "value. A value is null when the app cannot calculate it, and reason tells why.",
            level: .read, effect: .read, input: NativeAgentPlanSchemas.input, output: NativeAgentPlanSchemas.output
        ) { (arguments, _) async throws(NativeAgentToolError) in
            let today = try book.day()
            let window = try window(arguments, today: today)
            return plans(try await book.read(), rates: await book.rates(), window: window, today: today)
        }
    }

    private static func window(_ arguments: NativeAgentJSON, today: FinancialDate) throws(NativeAgentToolError)
        -> FinancialDateRange
    {
        let from = try NativeAgentValue.day(arguments, "from") ?? today
        let given = try NativeAgentValue.day(arguments, "through")
        do {
            let through = try given ?? max(from, today).adding(days: defaultDays)
            if from <= through, from.days(to: through) <= maximumDays {
                return try FinancialDateRange(start: from, end: through)
            }
        } catch {
            NativeFailureLog.record("agent plan window", error)
        }
        throw NativeAgentToolError(
            .invalid, "The field from is not after through, and the dates are at most \(maximumDays) days apart.",
            items: ["from", "through"])
    }

    private static func plans(
        _ read: FinancialEngineRead, rates: [ExchangeRateBasis], window: FinancialDateRange, today: FinancialDate
    ) -> NativeAgentJSON {
        let payments: [NativePlannedItem]?
        do {
            payments = try NativePlannedCalendar.items(in: read.ledger, window: window, asOf: today)
                .filter { !$0.isHandled(asOf: today) }
        } catch {
            NativeFailureLog.record("agent planned payments", error)
            payments = nil
        }
        let planning = read.ledger.planning
        return [
            "today": NativeAgentValue.date(today), "from": NativeAgentValue.date(window.start),
            "through": NativeAgentValue.date(window.end),
            "budgets": .array(
                planning.budgets.filter { $0.budget.metadata.state.isActive }.map { budget($0, read, rates, today) }),
            "goals": .array(
                planning.goals.filter { $0.metadata.state.isActive }.map { goal($0, read, rates, today) }),
            "payments": payments.map { .array($0.map(payment)) } ?? .null,
            "paymentsReason": payments == nil ? "The app could not calculate the planned payments." : .null,
        ]
    }

    private static func budget(
        _ plan: BudgetPlan, _ read: FinancialEngineRead, _ rates: [ExchangeRateBasis], _ today: FinancialDate
    ) -> NativeAgentJSON {
        let period = NativeBudgetPace.currentPeriod(in: plan, today: today)
        let calculation = NativeBudgetAnalysis.evaluateIfAvailable(plan, read: read, cutoff: today, rates: rates)?
            .calculation.value?.first { $0.period == period?.id }
        let causes = calculation?.gapCauses
        let spendingKnown = causes.map { $0.missingRates.isEmpty && !$0.hasOther } ?? false
        let complete = calculation?.isComplete ?? false
        let spent = spendingKnown ? calculation?.spentFigure : nil
        let limit = complete ? NativeBudgetFigure(calculation?.capacity) : nil
        let remaining = complete ? calculation?.remainingFigure : nil
        return [
            "budget": NativeAgentValue.id(plan.budget.id.rawValue), "name": .string(plan.budget.definition.name),
            "mode": .string(plan.budget.definition.mode.rawValue),
            "currency": .string(plan.budget.definition.currency.code),
            "from": period.map { NativeAgentValue.date($0.definition.dates.start) } ?? .null,
            "through": period.map { NativeAgentValue.date($0.definition.dates.end) } ?? .null,
            "limit": amount(limit?.money), "spent": amount(spent?.money), "remaining": amount(remaining?.money),
            "estimated": .bool([limit, spent, remaining].contains { $0?.isEstimated == true }),
            "reason": reason(causes, period: period, complete: complete),
        ]
    }

    private static func reason(_ causes: BudgetPeriodGapCauses?, period: BudgetPeriod?, complete: Bool)
        -> NativeAgentJSON
    {
        if period == nil { return "The budget has no period." }
        guard let causes else { return "The app could not calculate this budget." }
        if complete { return .null }
        if !causes.missingRates.isEmpty {
            let codes = causes.missingRates.map(\.code).sorted().joined(separator: ", ")
            return .string("The spending has no rate for: \(codes).")
        }
        return causes.capacityUnknown ? "The budget has no known limit." : "The budget data is incomplete."
    }

    private static func goal(
        _ goal: SavingsGoal, _ read: FinancialEngineRead, _ rates: [ExchangeRateBasis], _ today: FinancialDate
    ) -> NativeAgentJSON {
        let target = read.ledger.planning.targets.first { $0.id == goal.target.id }
        let evaluation = NativeGoalAnalysis.evaluateIfAvailable(
            goalID: goal.id, read: read, cutoff: today, rates: rates)
        let value = evaluation.flatMap { $0.progress.gaps.isEmpty ? $0.progress.value : nil }
        let reason: NativeAgentJSON
        if let target, target.definition.target == nil {
            reason = "The goal has no target amount."
        } else if value != nil {
            reason = .null
        } else if let gaps = evaluation?.progress.gaps, !gaps.isEmpty {
            reason = .string("The progress is incomplete: \(gaps.joined(separator: ", ")).")
        } else {
            reason = "The app could not calculate this goal."
        }
        return [
            "goal": NativeAgentValue.id(goal.id.rawValue), "name": target.map { .string($0.name) } ?? .null,
            "currency": target?.definition.target.map { .string($0.currency.code) } ?? .null,
            "target": amount(target?.definition.target), "saved": amount(NativeBudgetFigure(value?.funded)?.money),
            "needed": amount(NativeBudgetFigure(value?.needed)?.money),
            "percent": evaluation?.compactPercentIfAvailable().map { .string($0.canonicalString) } ?? .null,
            "estimated": .bool(value != nil && evaluation?.isEstimated == true), "reason": reason,
        ]
    }

    private static func payment(_ item: NativePlannedItem) -> NativeAgentJSON {
        let kind: String
        let id: UUID
        switch item.source {
        case .payment(let plan, _): (kind, id) = (item.isIncome ? "income" : "payment", plan.rawValue)
        case .subscription(let subscription): (kind, id) = ("subscription", subscription.rawValue)
        }
        let status =
            switch item.status {
            case .overdue: "overdue"
            case .remaining: "partlyPaid"
            case .postponed: "postponed"
            default: "planned"
            }
        return [
            "kind": .string(kind), "id": NativeAgentValue.id(id), "name": .string(item.name),
            "date": NativeAgentValue.date(item.date), "amount": amount(item.amount),
            "currency": item.amount.map { .string($0.currency.code) } ?? .null,
            "estimated": .bool(item.isEstimate), "status": .string(status),
            "category": item.category.map { .string($0) } ?? .null,
            "reason": item.amount == nil ? "The subscription has no known price for this date." : .null,
        ]
    }

    private static func amount(_ money: Money?) -> NativeAgentJSON {
        money.map { .string($0.amount.canonicalString) } ?? .null
    }
}

enum NativeAgentPlanSchemas {
    private static let text: NativeAgentJSON = ["type": "string"]
    private static let optionalText: NativeAgentJSON = ["type": ["string", "null"]]
    private static let flag: NativeAgentJSON = ["type": "boolean"]

    static let input: NativeAgentJSON = [
        "type": "object", "additionalProperties": false,
        "properties": [
            "from": ["type": "string", "description": "First payment date, YYYY-MM-DD. Today when absent."],
            "through": [
                "type": "string",
                "description": .string(
                    "Last payment date, YYYY-MM-DD, at most \(NativeAgentPlanTools.maximumDays) days after from."),
            ],
        ],
    ]

    static let output: NativeAgentJSON = [
        "type": "object", "required": ["today", "from", "through", "budgets", "goals", "payments", "paymentsReason"],
        "properties": [
            "today": text, "from": text, "through": text, "paymentsReason": optionalText,
            "budgets": rows([
                "budget": text, "name": text, "mode": text, "currency": text, "from": optionalText,
                "through": optionalText, "limit": optionalText, "spent": optionalText, "remaining": optionalText,
                "estimated": flag, "reason": optionalText,
            ]),
            "goals": rows([
                "goal": text, "name": optionalText, "currency": optionalText, "target": optionalText,
                "saved": optionalText, "needed": optionalText, "percent": optionalText, "estimated": flag,
                "reason": optionalText,
            ]),
            "payments": rows(
                type: ["array", "null"],
                [
                    "kind": text, "id": text, "name": text, "date": text, "amount": optionalText,
                    "currency": optionalText, "estimated": flag, "status": text, "category": optionalText,
                    "reason": optionalText,
                ]),
        ],
    ]

    private static func rows(type: NativeAgentJSON = "array", _ fields: [String: NativeAgentJSON])
        -> NativeAgentJSON
    {
        [
            "type": type,
            "items": [
                "type": "object", "required": .array(fields.keys.sorted().map { .string($0) }),
                "properties": .object(fields),
            ],
        ]
    }
}
