enum NativeAgentReadSchemas {
    private static let text: NativeAgentJSON = ["type": "string"]
    private static let whole: NativeAgentJSON = ["type": "integer"]
    private static let optionalText: NativeAgentJSON = ["type": ["string", "null"]]

    static let overview: NativeAgentJSON = [
        "type": "object",
        "required": ["book", "today", "accounts", "balances", "counts", "firstRecord", "lastRecord"],
        "properties": [
            "book": text, "today": text, "firstRecord": optionalText, "lastRecord": optionalText,
            "accounts": [
                "type": "array",
                "items": [
                    "type": "object", "required": ["id", "name", "type", "revision", "state"],
                    "properties": ["id": text, "name": text, "type": text, "revision": whole, "state": text],
                ],
            ],
            "balances": [
                "type": "array",
                "items": [
                    "type": "object", "required": ["unit", "account", "currency", "state", "openingDate", "basis"],
                    "properties": [
                        "unit": text, "account": text, "currency": text, "state": text,
                        "openingDate": optionalText, "balance": text, "basis": text,
                    ],
                ],
            ],
            "counts": [
                "type": "object", "required": ["records", "categories", "tags", "counterparties", "trashGroups"],
                "properties": [
                    "records": whole, "categories": whole, "tags": whole, "counterparties": whole,
                    "trashGroups": whole,
                ],
            ],
        ],
    ]

    static let searchInput: NativeAgentJSON = [
        "type": "object", "additionalProperties": false,
        "properties": [
            "from": ["type": "string", "description": "First financial date, YYYY-MM-DD, inclusive."],
            "through": ["type": "string", "description": "Last financial date, YYYY-MM-DD, inclusive."],
            "account": ["type": "string", "description": "Account identifier."],
            "category": ["type": "string", "description": "Category identifier."],
            "tag": ["type": "string", "description": "Tag identifier."],
            "text": ["type": "string", "description": "Text in the note, counterparty name, or category name."],
            "limit": ["type": "integer", "minimum": 1, "maximum": 200, "default": 50],
            "cursor": ["type": "string", "description": "The cursor of the reply before this page."],
        ],
    ]

    static let searchOutput: NativeAgentJSON = [
        "type": "object", "required": ["records"],
        "properties": [
            "cursor": text,
            "records": [
                "type": "array",
                "items": [
                    "type": "object",
                    "required": [
                        "id", "revision", "state", "date", "note", "excludedFromReports", "movements", "parts", "tags",
                    ],
                    "properties": [
                        "id": text, "revision": whole, "state": text, "date": text, "note": optionalText,
                        "excludedFromReports": ["type": "boolean"], "movements": movements, "parts": parts,
                        "tags": [
                            "type": "array",
                            "items": [
                                "type": "object", "required": ["id", "name"],
                                "properties": ["id": text, "name": optionalText],
                            ],
                        ],
                    ],
                ],
            ],
        ],
    ]

    private static let movements: NativeAgentJSON = [
        "type": "array",
        "items": [
            "type": "object", "required": ["unit", "account", "accountName", "amount", "currency"],
            "properties": [
                "unit": text, "account": optionalText, "accountName": optionalText, "amount": text, "currency": text,
            ],
        ],
    ]

    private static let parts: NativeAgentJSON = [
        "type": "array",
        "items": [
            "type": "object",
            "required": ["purpose", "amount", "currency", "counterparty", "counterpartyName", "categories"],
            "properties": [
                "purpose": text, "amount": text, "currency": text, "counterparty": optionalText,
                "counterpartyName": optionalText,
                "categories": [
                    "type": "array",
                    "items": [
                        "type": "object", "required": ["category", "categoryName", "amount"],
                        "properties": ["category": optionalText, "categoryName": optionalText, "amount": text],
                    ],
                ],
            ],
        ],
    ]

    static func kindInput(_ kinds: [String], id: Bool) -> NativeAgentJSON {
        let names = NativeAgentJSON.array(kinds.map { .string($0) })
        var properties: [String: NativeAgentJSON] = ["kind": ["type": "string", "enum": names]]
        if id { properties["id"] = ["type": "string", "description": "Entity identifier."] }
        return [
            "type": "object", "additionalProperties": false, "properties": .object(properties),
            "required": id ? ["kind", "id"] : ["kind"],
        ]
    }

    static let listOutput: NativeAgentJSON = [
        "type": "object", "required": ["kind", "items"],
        "properties": [
            "kind": text, "items": ["type": "array", "items": ["type": "object"]],
            "example": ["type": "object"], "choices": ["type": "object"],
        ],
    ]

    static let getOutput: NativeAgentJSON = [
        "type": "object", "required": ["kind", "item"], "properties": ["kind": text, "item": ["type": "object"]],
    ]
}
