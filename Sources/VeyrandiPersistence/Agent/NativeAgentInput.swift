extension NativeAgentJSON {
    func requireInputShape(_ schema: NativeAgentJSON, field: String = "arguments") throws(NativeAgentToolError) {
        if let type = schema["type"] {
            let types = type.items ?? [type]
            guard types.contains(.string(inputType)) else {
                throw NativeAgentToolError(.invalid, "The field \(field) has the wrong type.", items: [.string(field)])
            }
        }
        if case .object(let fields) = self {
            try Self.requireFields(fields, schema: schema, field: field)
        } else if case .array(let items) = self, let child = schema["items"] {
            for (index, item) in items.enumerated() {
                try item.requireInputShape(child, field: "\(field)[\(index)]")
            }
        }
    }

    private static func requireFields(
        _ fields: [String: NativeAgentJSON], schema: NativeAgentJSON, field: String
    ) throws(NativeAgentToolError) {
        if let maximum = schema["maxProperties"]?.whole, fields.count > maximum {
            throw NativeAgentToolError(
                .invalid, "The field \(field) accepts at most \(maximum) fields.", items: [.string(field)])
        }
        for key in fields.keys.sorted() {
            if let child = schema["properties"]?[key], let value = fields[key] {
                try value.requireInputShape(child, field: field == "arguments" ? key : "\(field).\(key)")
            } else if schema["additionalProperties"] == false {
                throw NativeAgentToolError(.invalid, "The input contains an unknown field.", items: [.string(field)])
            }
        }
    }

    private var inputType: String {
        switch self {
        case .null: "null"
        case .bool: "boolean"
        case .integer: "integer"
        case .number: "number"
        case .string: "string"
        case .array: "array"
        case .object: "object"
        }
    }
}
