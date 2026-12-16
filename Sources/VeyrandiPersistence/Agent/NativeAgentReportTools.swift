import Foundation
import VeyrandiApplication
import VeyrandiCore

enum NativeAgentReportTools {
    static func tools(_ book: NativeAgentBook) -> [NativeAgentTool] {
        [report(book), NativeAgentPlanTools.plans(book), NativeAgentCapitalTools.capital(book), parse(book)]
    }

    private static func report(_ book: NativeAgentBook) -> NativeAgentTool {
        NativeAgentTool(
            name: "report", title: "Period report",
            summary: "Income, expenses, and their difference for a period in one currency, with expenses by "
                + "category and by account. The app calculates each value. A value is null when the app has "
                + "no rate for an amount of the period; do not add amounts of different currencies yourself.",
            level: .read, effect: .read, input: NativeAgentReportSchemas.reportInput,
            output: NativeAgentReportSchemas.reportOutput
        ) { (arguments, _) async throws(NativeAgentToolError) in
            let request = try NativeAgentReportRequest(arguments)
            return try report(await book.read(), request, rates: await book.rates(), today: book.day())
        }
    }

    private static func parse(_ book: NativeAgentBook) -> NativeAgentTool {
        NativeAgentTool(
            name: "parse_text", title: "Parse text into entries",
            summary: "Reads a short text, such as a bank message, the way the app reads it, and returns the "
                + "entries it finds. It saves nothing.",
            level: .read, effect: .read, input: NativeAgentReportSchemas.parseInput,
            output: NativeAgentReportSchemas.parseOutput
        ) { (arguments, _) async throws(NativeAgentToolError) in
            guard let text = arguments["text"]?.text, !text.isEmpty, text.count <= NativeCaptureInput.textLimit
            else {
                throw NativeAgentToolError(
                    .invalid, "The field text holds 1 to \(NativeCaptureInput.textLimit) characters.",
                    items: ["text"])
            }
            let given = try NativeAgentValue.day(arguments, "today")
            let today: FinancialDate
            if let given { today = given } else { today = try book.day() }
            return try parse(text, today: today, locale: arguments["locale"]?.text ?? Locale.current.identifier)
        }
    }

    static func parse(_ text: String, today: FinancialDate, locale: String) throws(NativeAgentToolError)
        -> NativeAgentJSON
    {
        let result: NativeCaptureResult
        do {
            result = try NativeCaptureParser.parse(
                NativeCaptureInput(source: .text, text: text, today: today, localeIdentifier: locale))
        } catch {
            throw NativeAgentToolError(.invalid, "The app could not read this text.", items: ["text"])
        }
        let items = result.items.map { item -> NativeAgentJSON in
            [
                "kind": .string(item.kind.rawValue), "name": .string(item.name),
                "amount": item.amount.map { .string($0.canonicalString) } ?? .null,
                "currency": item.currencyCode.map { .string($0) } ?? .null,
                "date": item.date.map(NativeAgentValue.date) ?? .null, "quote": .string(item.quote),
                "category": item.categoryHint.map { .string($0) } ?? .null,
                "repeats": item.repeatRule.map { .string($0.rawValue) } ?? .null,
                "issues": .array(item.issues.map { .string($0.rawValue) }),
            ]
        }
        return ["items": .array(items), "notUnderstood": .array(result.notUnderstood.map { .string($0) })]
    }

    static func report(
        _ read: FinancialEngineRead, _ request: NativeAgentReportRequest, rates: [ExchangeRateBasis],
        today: FinancialDate
    ) throws(NativeAgentToolError) -> NativeAgentJSON {
        do {
            var filter = NativeAnalyticsFilter()
            filter.period = try FinancialDateRange(start: request.from, end: request.through)
            filter.account = request.account.map { EntityID($0) }
            filter.category = request.category.map { EntityID($0) }
            let report = try NativeAnalyticsProjection.calculate(
                .init(
                    read: read, scope: .init(range: .month, containing: today, firstWeekday: 2), today: today,
                    reportingCurrency: request.currency, rates: rates, filter: filter))
            return try json(report, request)
        } catch {
            throw NativeAgentToolError(.unavailable, "The app could not calculate the report.")
        }
    }

    private static func json(_ report: NativeAnalyticsReport, _ request: NativeAgentReportRequest) throws
        -> NativeAgentJSON
    {
        let scale = try DecimalQuantization(scale: request.currency.minorUnits)
        func amount(_ value: ExactQuantity?) throws -> NativeAgentJSON {
            try value.map { .string(try $0.value.quantized(using: scale).value.canonicalString) } ?? .null
        }
        let code = request.currency.code
        let complete = report.income != nil && report.expense != nil
        return [
            "from": NativeAgentValue.date(request.from), "through": NativeAgentValue.date(request.through),
            "currency": .string(code), "income": try amount(report.income), "expenses": try amount(report.expense),
            "difference": try amount(report.difference),
            "estimated": [
                "income": .bool(report.estimate.income), "expenses": .bool(report.estimate.expense),
                "difference": .bool(report.estimate.difference),
            ],
            "reason": complete
                ? .null : .string("An amount of this period has no rate to \(code), so the app gives no total."),
            "gaps": .array(report.gaps.map { .string($0) }),
            "categories": .array(
                try report.categories.map { category in
                    [
                        "category": category.categoryID.map { NativeAgentValue.id($0.rawValue) } ?? .null,
                        "name": category.name.map { .string($0) } ?? .null,
                        "expenses": category.complete ? try amount(category.amount) : .null,
                        "estimated": .bool(category.isEstimated),
                    ]
                }),
            "accounts": .array(
                try report.accounts.map { account in
                    [
                        "account": NativeAgentValue.id(account.accountID.rawValue), "name": .string(account.name),
                        "expenses": try amount(account.expense), "estimated": .bool(account.isEstimated),
                    ]
                }),
        ]
    }
}

struct NativeAgentReportRequest {
    let from: FinancialDate
    let through: FinancialDate
    let currency: Currency
    let account: UUID?
    let category: UUID?

    init(_ arguments: NativeAgentJSON) throws(NativeAgentToolError) {
        guard let from = try NativeAgentValue.day(arguments, "from"),
            let through = try NativeAgentValue.day(arguments, "through"), from <= through
        else {
            throw NativeAgentToolError(
                .invalid, "The fields from and through are dates, and from is not after through.",
                items: ["from", "through"])
        }
        guard let code = arguments["currency"]?.text, let currency = Currency(isoCode: code) else {
            throw NativeAgentToolError(
                .invalid, "The field currency is a currency code, such as EUR.", items: ["currency"])
        }
        self.from = from
        self.through = through
        self.currency = currency
        account = try NativeAgentValue.uuid(arguments, "account")
        category = try NativeAgentValue.uuid(arguments, "category")
    }
}

enum NativeAgentReportSchemas {
    private static let text: NativeAgentJSON = ["type": "string"]
    private static let optionalText: NativeAgentJSON = ["type": ["string", "null"]]
    private static let flag: NativeAgentJSON = ["type": "boolean"]

    static let reportInput: NativeAgentJSON = [
        "type": "object", "additionalProperties": false, "required": ["from", "through", "currency"],
        "properties": [
            "from": ["type": "string", "description": "First financial date, YYYY-MM-DD, inclusive."],
            "through": ["type": "string", "description": "Last financial date, YYYY-MM-DD, inclusive."],
            "currency": ["type": "string", "description": "Reporting currency code, such as EUR."],
            "account": ["type": "string", "description": "Account identifier."],
            "category": ["type": "string", "description": "Category identifier."],
        ],
    ]

    static let reportOutput: NativeAgentJSON = [
        "type": "object",
        "required": [
            "from", "through", "currency", "income", "expenses", "difference", "estimated", "reason", "gaps",
            "categories", "accounts",
        ],
        "properties": [
            "from": text, "through": text, "currency": text, "income": optionalText, "expenses": optionalText,
            "difference": optionalText, "reason": optionalText, "gaps": ["type": "array", "items": text],
            "estimated": [
                "type": "object", "required": ["income", "expenses", "difference"],
                "properties": ["income": flag, "expenses": flag, "difference": flag],
            ],
            "categories": [
                "type": "array",
                "items": [
                    "type": "object", "required": ["category", "name", "expenses", "estimated"],
                    "properties": [
                        "category": optionalText, "name": optionalText, "expenses": optionalText, "estimated": flag,
                    ],
                ],
            ],
            "accounts": [
                "type": "array",
                "items": [
                    "type": "object", "required": ["account", "name", "expenses", "estimated"],
                    "properties": ["account": text, "name": text, "expenses": optionalText, "estimated": flag],
                ],
            ],
        ],
    ]

    static let parseInput: NativeAgentJSON = [
        "type": "object", "additionalProperties": false, "required": ["text"],
        "properties": [
            "text": ["type": "string", "description": "The text to read, at most 600 characters."],
            "today": ["type": "string", "description": "The date that relative words use, YYYY-MM-DD."],
            "locale": ["type": "string", "description": "Locale identifier of the text, such as en_US."],
        ],
    ]

    static let parseOutput: NativeAgentJSON = [
        "type": "object", "required": ["items", "notUnderstood"],
        "properties": [
            "notUnderstood": ["type": "array", "items": text],
            "items": [
                "type": "array",
                "items": [
                    "type": "object",
                    "required": [
                        "kind", "name", "amount", "currency", "date", "quote", "category", "repeats", "issues",
                    ],
                    "properties": [
                        "kind": text, "name": text, "amount": optionalText, "currency": optionalText,
                        "date": optionalText, "quote": text, "category": optionalText, "repeats": optionalText,
                        "issues": ["type": "array", "items": text],
                    ],
                ],
            ],
        ],
    ]
}
