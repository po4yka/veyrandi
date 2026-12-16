import Foundation
import VeyrandiApplication
import VeyrandiCore

enum NativeAgentCapitalTools {
    static func capital(_ book: NativeAgentBook) -> NativeAgentTool {
        NativeAgentTool(
            name: "capital", title: "Net worth and debts",
            summary: "Net worth, assets, and liabilities today in one currency with each position, and the "
                + "remaining principal, interest, and fees of each debt in its own currency. A position that the "
                + "person keeps out of net worth, or that has no valuation yet, is absent. A position holds the "
                + "kind and id for get. The app calculates each value. "
                + "A value is null when the app cannot calculate it, and reason tells why.",
            level: .read, effect: .read, input: NativeAgentCapitalSchemas.input,
            output: NativeAgentCapitalSchemas.output
        ) { (arguments, _) async throws(NativeAgentToolError) in
            guard let code = arguments["currency"]?.text, let currency = Currency(isoCode: code) else {
                throw NativeAgentToolError(
                    .invalid, "The field currency is a currency code, such as EUR.", items: ["currency"])
            }
            let today = try book.day()
            let read = try await book.read()
            let rates = await book.rates()
            do {
                let query = try NativeOverviewQuery(
                    period: .init(start: today, end: today), today: today, reportingCurrency: currency,
                    rates: rates, valuationInstant: book.now(), timeZone: .current)
                return json(try NativeCapitalToday(read: read, query: query), read, currency, today)
            } catch {
                NativeFailureLog.record("agent capital", error)
                throw NativeAgentToolError(.unavailable, "The app could not calculate the capital.")
            }
        }
    }

    private static func json(
        _ capital: NativeCapitalToday, _ read: FinancialEngineRead, _ currency: Currency, _ today: FinancialDate
    ) -> NativeAgentJSON {
        let totals = [capital.netWorth, capital.assetTotal, capital.liabilityTotal]
        return [
            "today": NativeAgentValue.date(today), "currency": .string(currency.code),
            "netWorth": amount(capital.netWorth), "assetTotal": amount(capital.assetTotal),
            "liabilityTotal": amount(capital.liabilityTotal),
            "estimated": [
                "netWorth": .bool(capital.estimates.netWorth), "assetTotal": .bool(capital.estimates.assets),
                "liabilityTotal": .bool(capital.estimates.liabilities),
            ],
            "reason": totals.contains(nil)
                ? "A position has no value, so a total is absent. The position holds the reason." : .null,
            "assets": .array(capital.assets.map { position($0, currency) }),
            "liabilities": .array(capital.liabilities.map { position($0, currency) }),
            "debts": .array(
                read.ledger.capital.debts.filter { $0.debt.metadata.state.hasFinancialEffect }
                    .map { debt($0, read, today) }),
        ]
    }

    private static func position(_ position: NativeOverviewPosition, _ currency: Currency) -> NativeAgentJSON {
        let kind: String
        let id: UUID?
        switch position.kind {
        case .account: (kind, id) = ("units", position.accountUnitID?.rawValue)
        case .debt: (kind, id) = ("debts", position.debtID?.rawValue)
        case .holding: (kind, id) = ("holdings", position.holdingID?.rawValue)
        case .noncash: (kind, id) = ("noncash", position.noncashID?.rawValue)
        }
        let reason: NativeAgentJSON
        if position.amount != nil {
            reason = .null
        } else {
            reason =
                switch position.gap {
                case .price: "The holding has no price that the app can use."
                case .rate: .string("The app has no rate to \(currency.code) for this position.")
                case .notOpened: "The position has no opening on or before today."
                case nil where position.kind == .noncash:
                    "A different position has the same identity, and its value is absent or does not agree."
                case nil: "The app could not calculate this value."
                }
        }
        return [
            "kind": .string(kind), "id": id.map(NativeAgentValue.id) ?? .null, "name": .string(position.name),
            "amount": amount(position.amount), "estimated": .bool(position.isEstimated), "reason": reason,
        ]
    }

    private static func debt(_ plan: DebtPlan, _ read: FinancialEngineRead, _ today: FinancialDate)
        -> NativeAgentJSON
    {
        let value = NativeDebtPositionRead.value(for: plan, read: read, cutoff: today)
        let parts = [value?.remaining, value?.principal, value?.interest, value?.fees, value?.overpayment]
            .map { $0?.quantizedMoney }
        let complete = parts.allSatisfy { $0 != nil }
        let amounts = parts.map { amount(complete ? $0?.money : nil) }
        let reason: NativeAgentJSON
        if complete {
            reason = .null
        } else {
            reason = plan.opened > today ? "The debt opens after today." : "The app could not calculate this debt."
        }
        return [
            "debt": NativeAgentValue.id(plan.debt.id.rawValue), "name": .string(plan.debt.definition.name),
            "direction": .string(plan.debt.definition.direction.rawValue),
            "currency": .string(plan.debt.definition.principal.currency.code),
            "remaining": amounts[0], "principal": amounts[1], "interest": amounts[2], "fees": amounts[3],
            "overpayment": amounts[4],
            "estimated": .bool(complete && parts.contains { $0?.quantization.wasRounded == true }), "reason": reason,
        ]
    }

    private static func amount(_ money: Money?) -> NativeAgentJSON {
        money.map { .string($0.amount.canonicalString) } ?? .null
    }
}

enum NativeAgentCapitalSchemas {
    private static let text: NativeAgentJSON = ["type": "string"]
    private static let optionalText: NativeAgentJSON = ["type": ["string", "null"]]
    private static let flag: NativeAgentJSON = ["type": "boolean"]
    private static let positions = NativeAgentPlanSchemas.rows([
        "kind": text, "id": optionalText, "name": text, "amount": optionalText, "estimated": flag,
        "reason": optionalText,
    ])

    static let input: NativeAgentJSON = [
        "type": "object", "additionalProperties": false, "required": ["currency"],
        "properties": ["currency": ["type": "string", "description": "Reporting currency code, such as EUR."]],
    ]

    static let output: NativeAgentJSON = [
        "type": "object",
        "required": [
            "today", "currency", "netWorth", "assetTotal", "liabilityTotal", "estimated", "reason", "assets",
            "liabilities", "debts",
        ],
        "properties": [
            "today": text, "currency": text, "netWorth": optionalText, "assetTotal": optionalText,
            "liabilityTotal": optionalText, "reason": optionalText, "assets": positions, "liabilities": positions,
            "estimated": [
                "type": "object", "required": ["netWorth", "assetTotal", "liabilityTotal"],
                "properties": ["netWorth": flag, "assetTotal": flag, "liabilityTotal": flag],
            ],
            "debts": NativeAgentPlanSchemas.rows([
                "debt": text, "name": text,
                "direction": [
                    "type": "string", "enum": ["owed", "receivable"],
                    "description": "owed is money that the person must pay; receivable is money owed to the person.",
                ],
                "currency": text,
                "remaining": [
                    "type": ["string", "null"],
                    "description": .string(
                        "Principal, interest, and fees less the overpayment. A negative value is an overpayment "
                            + "that the other side must return."),
                ],
                "principal": optionalText, "interest": optionalText,
                "fees": optionalText, "overpayment": optionalText, "estimated": flag, "reason": optionalText,
            ]),
        ],
    ]
}
