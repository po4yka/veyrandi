import Foundation
import VeyrandiApplication
import VeyrandiCore

public enum NativeAgentWriteTools {
    public static func tools(_ book: NativeAgentBook) -> [NativeAgentTool] {
        [proposals(book), add(book), update(book), trash(book), restore(book), apply(book)]
    }

    private static func proposals(_ book: NativeAgentBook) -> NativeAgentTool {
        NativeAgentTool(
            name: "proposals", title: "Proposals of this grant",
            summary: "The changes of this grant that wait for review in Veyrandi, or that the person approved "
                + "or rejected in the last seven days, and the history imports of this grant.",
            level: .propose, effect: .read, input: ["type": "object", "additionalProperties": false],
            output: NativeAgentWriteSchemas.proposals
        ) { (_, _) async throws(NativeAgentToolError) in
            let rows = try await book.proposals.all(at: book.now()).filter { $0.grant == book.grant }.map {
                [
                    "id": NativeAgentValue.id($0.id), "tool": .string($0.tool), "reason": .string($0.reason),
                    "state": .string($0.state.rawValue), "entities": .integer($0.entities),
                    "createdAt": .string($0.createdAt.ISO8601Format()),
                    "resolvedAt": $0.resolvedAt.map { .string($0.ISO8601Format()) } ?? .null,
                ] as NativeAgentJSON
            }
            let imports = try await book.imports.all(book: book.space.rawValue).filter { $0.header.grant == book.grant }
            return ["proposals": .array(rows), "imports": .array(imports.map(NativeHistorySchemas.summary))]
        }
    }

    private static func add(_ book: NativeAgentBook) -> NativeAgentTool {
        NativeAgentTool(
            name: "add_records", title: "Add records",
            summary: "Adds expenses, income, and transfers as one change: all rows or none. A row that matches a "
                + "record by account, date, amount, and kind fails unless it sets allowDuplicate. "
                + "Use preview to see the result first.",
            level: .propose, effect: .additive, input: NativeAgentWriteSchemas.addInput,
            output: NativeAgentWriteSchemas.output
        ) { (arguments, level) async throws(NativeAgentToolError) in
            let write = NativeAgentWrite(book: book, tool: "add_records", level: level)
            return try await write.run(arguments) { (read, _, instant) throws(NativeAgentToolError) in
                try NativeAgentRecordWrites.add(
                    arguments, read: read, agent: book.agent, device: book.device, instant: instant)
            }
        }
    }

    private static func update(_ book: NativeAgentBook) -> NativeAgentTool {
        NativeAgentTool(
            name: "update_records", title: "Change records",
            summary: "Sets one field on many records: the category, the tags, added tags, or the account unit. "
                + "Each record carries its revision from the read. All records change or none.",
            level: .propose, effect: .destructive, input: NativeAgentWriteSchemas.updateInput,
            output: NativeAgentWriteSchemas.output
        ) { (arguments, level) async throws(NativeAgentToolError) in
            let write = NativeAgentWrite(book: book, tool: "update_records", level: level)
            return try await write.run(arguments) { (read, operation, instant) throws(NativeAgentToolError) in
                try NativeAgentRecordWrites.update(
                    arguments, book: read.ledger, device: book.device, operation: operation, instant: instant)
            }
        }
    }

    private static func trash(_ book: NativeAgentBook) -> NativeAgentTool {
        NativeAgentTool(
            name: "trash_records", title: "Move records to the trash",
            summary: "Moves records to the trash as one group. The reply holds trashGroup for restore. "
                + "A refund that only covers a trashed purchase goes with it.",
            level: .propose, effect: .destructive, input: NativeAgentWriteSchemas.recordsInput,
            output: NativeAgentWriteSchemas.output
        ) { (arguments, level) async throws(NativeAgentToolError) in
            let write = NativeAgentWrite(book: book, tool: "trash_records", level: level)
            return try await write.run(arguments) { (read, operation, instant) throws(NativeAgentToolError) in
                try NativeAgentRecordWrites.trash(
                    arguments, book: read.ledger, device: book.device, operation: operation, instant: instant)
            }
        }
    }

    private static func restore(_ book: NativeAgentBook) -> NativeAgentTool {
        NativeAgentTool(
            name: "restore", title: "Restore a trash group",
            summary: "Restores the records of one trash group with their values before the trash. trashGroup "
                + "comes from the reply of trash_records or from list with the kind trash.",
            level: .propose, effect: .additive, input: NativeAgentWriteSchemas.restoreInput,
            output: NativeAgentWriteSchemas.output
        ) { (arguments, level) async throws(NativeAgentToolError) in
            let write = NativeAgentWrite(book: book, tool: "restore", level: level)
            return try await write.run(arguments) { (read, operation, instant) throws(NativeAgentToolError) in
                try NativeAgentRecordWrites.restore(
                    arguments, book: read.ledger, device: book.device, operation: operation, instant: instant)
            }
        }
    }
}

extension NativeAgentWriteTools {
    fileprivate static func apply(_ book: NativeAgentBook) -> NativeAgentTool {
        NativeAgentTool(
            name: "apply", title: "Apply entity operations",
            summary: "Saves or reorders entities in the canonical form of get and list: accounts, categories, "
                + "tags, budgets, goals, and the other entity kinds, and records when a field of a record "
                + "other than its category, tags, or account changes. All operations apply or none. An "
                + "operation on an existing entity carries its revision. For a new entity, change the values "
                + "of the example that list returns for its kind.",
            level: .propose, effect: .destructive, input: NativeAgentWriteSchemas.applyInput,
            output: NativeAgentWriteSchemas.output
        ) { (arguments, level) async throws(NativeAgentToolError) in
            let write = NativeAgentWrite(book: book, tool: "apply", level: level)
            return try await write.run(arguments) { (read, _, instant) throws(NativeAgentToolError) in
                try NativeAgentApply.change(
                    arguments, book: read.ledger, agent: book.agent, device: book.device, instant: instant)
            }
        }
    }
}

enum NativeAgentWriteSchemas {
    private static let text: NativeAgentJSON = ["type": "string"]

    private static let common: [String: NativeAgentJSON] = [
        "operationId": ["type": "string", "description": "A new UUID for this change. Send it again to retry."],
        "reason": ["type": "string", "description": "Why the change is made, at most 200 characters."],
        "preview": ["type": "boolean", "description": "True returns the result and changes nothing."],
    ]

    private static func input(_ fields: [String: NativeAgentJSON], required: [String]) -> NativeAgentJSON {
        [
            "type": "object", "additionalProperties": false,
            "properties": .object(common.merging(fields) { _, last in last }),
            "required": .array((["operationId", "reason"] + required).map { .string($0) }),
        ]
    }

    private static let recordRefs: NativeAgentJSON = [
        "type": "array", "minItems": 1, "maxItems": .integer(NativeAgentWritePolicy.entityLimit),
        "items": [
            "type": "object", "additionalProperties": false, "required": ["id", "revision"],
            "properties": ["id": text, "revision": ["type": "integer"]],
        ],
    ]

    static let addInput = input(
        [
            "records": [
                "type": "array", "minItems": 1, "maxItems": .integer(NativeAgentWritePolicy.entityLimit),
                "items": [
                    "type": "object", "additionalProperties": false,
                    "required": ["kind", "date", "amount", "account"],
                    "properties": [
                        "kind": ["type": "string", "enum": ["expense", "income", "transfer"]],
                        "date": ["type": "string", "description": "Financial date, YYYY-MM-DD."],
                        "amount": ["type": "string", "description": "Positive decimal string, such as 12.50."],
                        "account": ["type": "string", "description": "Account identifier."],
                        "currency": [
                            "type": "string",
                            "description": "Currency code of the account unit. Needed when the account has several.",
                        ],
                        "toAccount": ["type": "string", "description": "Second account of a transfer."],
                        "toCurrency": text,
                        "received": [
                            "type": "string",
                            "description": "Amount that the second account received, for two currencies.",
                        ],
                        "rate": [
                            "type": "string",
                            "description":
                                "Second currency for one of the first. Derived from the amounts when absent.",
                        ],
                        "category": text, "counterparty": text, "tags": ["type": "array", "items": text],
                        "note": text, "excludeFromReports": ["type": "boolean"],
                        "allowDuplicate": [
                            "type": "boolean", "description": "True when a matching record is a separate entry.",
                        ],
                    ],
                ],
            ]
        ], required: ["records"])

    static let updateInput = input(
        [
            "records": recordRefs,
            "set": [
                "type": "object", "additionalProperties": false, "minProperties": 1, "maxProperties": 1,
                "properties": [
                    "category": ["type": ["string", "null"], "description": "Category identifier, or null."],
                    "tags": ["type": "array", "items": text], "addTags": ["type": "array", "items": text],
                    "unit": ["type": "string", "description": "Account unit identifier from overview balances."],
                ],
            ],
        ], required: ["records", "set"])

    static let applyInput = input(
        [
            "operations": [
                "type": "array", "minItems": 1, "maxItems": .integer(NativeAgentWritePolicy.entityLimit),
                "items": [
                    "type": "object", "additionalProperties": false, "required": ["kind", "value"],
                    "properties": [
                        "kind": ["type": "string", "enum": .array(NativeAgentApply.kinds.map { .string($0) })],
                        "value": [
                            "description":
                                "Canonical entity, or an ordered list of objects with id and revision."
                        ],
                        "revision": [
                            "type": "integer", "description": "The revision of an existing entity from the read.",
                        ],
                    ],
                ],
            ]
        ], required: ["operations"])

    static let recordsInput = input(["records": recordRefs], required: ["records"])

    static let restoreInput = input(
        ["trashGroup": ["type": "string", "description": "The trashGroup of a trash reply or of list trash."]],
        required: ["trashGroup"])

    static let proposals: NativeAgentJSON = [
        "type": "object", "required": ["proposals", "imports"],
        "properties": [
            "imports": NativeHistorySchemas.imports,
            "proposals": [
                "type": "array",
                "items": [
                    "type": "object",
                    "required": ["id", "tool", "reason", "state", "entities", "createdAt", "resolvedAt"],
                    "properties": [
                        "id": text, "tool": text, "reason": text, "state": text, "entities": ["type": "integer"],
                        "createdAt": text, "resolvedAt": ["type": ["string", "null"]],
                    ],
                ],
            ],
        ],
    ]

    static let output: NativeAgentJSON = [
        "type": "object", "required": ["status", "operation", "records"],
        "properties": [
            "status": [
                "type": "string",
                "enum": ["committed", "replayed", "preview", "unchanged", "proposed", "rejected"],
            ],
            "operation": text, "trashGroup": text, "records": ["type": "array", "items": ["type": "object"]],
            "balances": ["type": "array", "items": ["type": "object"]],
            "entities": [
                "type": "array",
                "items": [
                    "type": "object", "required": ["kind", "value"],
                    "properties": ["kind": text, "value": ["type": "object"]],
                ],
            ],
        ],
    ]
}
