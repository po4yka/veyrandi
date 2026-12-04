import Foundation

enum NativeHistorySchemas {
    private static let text: NativeAgentJSON = ["type": "string"]
    private static let key: NativeAgentJSON = [
        "type": "string", "description": "Key of the plan, 1 to 60 characters and at most 240 bytes.",
    ]
    private static let name: NativeAgentJSON = [
        "type": "string", "description": "Name of the plan, 1 to 40 characters and at most 160 bytes.",
    ]
    private static let number: NativeAgentJSON = ["type": "integer"]
    private static let objects: NativeAgentJSON = ["type": "array", "items": ["type": "object"]]
    private static let decimal: NativeAgentJSON = ["type": "string", "description": "Decimal string, such as 12.50."]
    private static let money: NativeAgentJSON = [
        "type": "object", "required": ["amount", "currency"], "properties": ["amount": text, "currency": text],
    ]

    private static func object(_ properties: [String: NativeAgentJSON], required: [String] = []) -> NativeAgentJSON {
        [
            "type": "object", "additionalProperties": false, "properties": .object(properties),
            "required": .array(required.map { .string($0) }),
        ]
    }

    private static func list(_ item: NativeAgentJSON, limit: Int? = nil) -> NativeAgentJSON {
        var schema: [String: NativeAgentJSON] = ["type": "array", "items": item]
        if let limit { schema["maxItems"] = .integer(limit) }
        return .object(schema)
    }

    private static let source = object(
        [
            "label": ["type": "string", "description": "Name of the source, at most 60 characters and 240 bytes."],
            "kind": ["type": "string", "enum": ["statement", "message", "receipt", "other"]],
            "account": ["type": "string", "description": "Account identifier, or the key of a planned account."],
            "currency": text, "openingBalance": decimal, "closingBalance": decimal,
            "firstMonth": ["type": "string", "description": "First month of the source, YYYY-MM."],
            "lastMonth": ["type": "string", "description": "Last month of the source, YYYY-MM."],
        ], required: ["label", "kind", "account"])

    private static let row = object(
        [
            "source": ["type": "string", "description": "Label of a declared source."],
            "reference": [
                "type": "string",
                "description":
                    "Stable line identity in the source, such as a line id, 1 to 100 characters and at most 400 bytes.",
            ],
            "date": ["type": "string", "description": "Financial date, YYYY-MM-DD, before the account opening."],
            "kind": ["type": "string", "enum": ["expense", "income", "refund", "transfer"]],
            "amount": ["type": "string", "description": "Positive decimal string, such as 12.50."],
            "currency": text,
            "account": ["type": "string", "description": "Account identifier, or the key of a planned account."],
            "toAccount": [
                "type": "string", "description": "Second account of a transfer, or its name, at most 240 bytes.",
            ],
            "category": ["type": "string", "description": "Category identifier, or the key of a planned category."],
            "payee": ["type": "string", "description": "Payee of the row, at most 400 bytes."],
            "note": ["type": "string", "description": "Note of the row, at most 2,000 bytes."],
            "quote": [
                "type": "string", "description": "Source text of the row, at most 200 characters and 800 bytes.",
            ],
            "inferred": list(["type": "string", "enum": ["category", "counterparty", "kind", "date"]]),
            "allowDuplicate": ["type": "boolean", "description": "True when a likely duplicate is a separate entry."],
        ], required: ["source", "reference", "date", "kind", "amount", "currency", "account"])

    static let stageInput = object(
        [
            "operationId": ["type": "string", "description": "A new UUID for this call. Send it again to retry."],
            "importId": ["type": "string", "description": "The import to add to. Absent starts a new import."],
            "sources": list(source),
            "accounts": list(
                object(
                    [
                        "key": key, "name": name, "currency": text,
                        "type": [
                            "type": "string",
                            "enum": ["bank", "cash", "savings", "deposit", "credit", "investment"],
                        ],
                    ], required: ["key", "name", "currency"])),
            "categories": list(object(["key": key, "name": name], required: ["key", "name"])),
            "rows": list(row, limit: NativeHistoryImportStore.callLimit),
            "capital": list(
                object(
                    [
                        "date": ["type": "string", "description": "Month end, YYYY-MM-DD, before the first opening."],
                        "currency": text, "assets": decimal, "liabilities": decimal, "netWorth": decimal,
                    ], required: ["date", "currency"])),
        ], required: ["operationId"])

    static let importInput = object(
        ["importId": ["type": "string", "description": "The importId of history_stage."]], required: ["importId"])

    static let stageOutput: NativeAgentJSON = [
        "type": "object", "required": ["importId", "state", "rows", "capital", "total"],
        "properties": ["importId": text, "state": text, "rows": objects, "capital": objects, "total": number],
    ]

    static let submitOutput: NativeAgentJSON = [
        "type": "object", "required": ["importId", "state", "rows"],
        "properties": ["importId": text, "state": text, "rows": number],
    ]

    static let checkOutput: NativeAgentJSON = [
        "type": "object",
        "required": ["importId", "state", "months", "totals", "notIncluded", "emptyMonths", "balances", "capital"],
        "properties": [
            "importId": text, "state": text, "months": objects, "notIncluded": objects, "emptyMonths": objects,
            "capital": objects,
            "totals": [
                "type": "array",
                "items": [
                    "type": "object", "required": ["category", "kind", "total"],
                    "properties": ["category": ["type": ["string", "null"]], "kind": text, "total": money],
                ],
            ],
            "balances": [
                "type": "array",
                "items": [
                    "type": "object", "required": ["source", "available"],
                    "properties": [
                        "source": text, "available": ["type": "boolean"], "explained": ["type": "boolean"],
                        "difference": money,
                    ],
                ],
            ],
        ],
    ]

    static func summary(_ content: NativeHistoryContent) -> NativeAgentJSON {
        [
            "id": NativeAgentValue.id(content.header.id), "state": .string(content.state.rawValue),
            "rows": .integer(content.rows.count), "createdAt": .string(content.header.createdAt.ISO8601Format()),
            "submittedAt": content.header.submittedAt.map { .string($0.ISO8601Format()) } ?? .null,
        ]
    }

    static let imports: NativeAgentJSON = [
        "type": "array",
        "items": [
            "type": "object", "required": ["id", "state", "rows", "createdAt", "submittedAt"],
            "properties": [
                "id": text, "state": text, "rows": number, "createdAt": text,
                "submittedAt": ["type": ["string", "null"]],
            ],
        ],
    ]
}
