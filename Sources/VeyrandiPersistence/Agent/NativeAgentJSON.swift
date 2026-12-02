public import Foundation

public enum NativeAgentJSON: Hashable, Sendable, Codable {
    case null
    case bool(Bool)
    case integer(Int)
    case number(Double)
    case string(String)
    case array([NativeAgentJSON])
    case object([String: NativeAgentJSON])

    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try Self.decodeIfTypeMatches(Bool.self, from: container) {
            self = .bool(value)
        } else if let value = try Self.decodeIfTypeMatches(Double.self, from: container) {
            if value.rounded() == value, (Double(Int.min)...Double(Int.max)).contains(value) {
                self = .integer(try container.decode(Int.self))
            } else {
                self = .number(value)
            }
        } else if let value = try Self.decodeIfTypeMatches(String.self, from: container) {
            self = .string(value)
        } else if let value = try Self.decodeIfTypeMatches([NativeAgentJSON].self, from: container) {
            self = .array(value)
        } else {
            self = .object(try container.decode([String: NativeAgentJSON].self))
        }
    }

    private static func decodeIfTypeMatches<Value: Decodable>(
        _ type: Value.Type, from container: any SingleValueDecodingContainer
    ) throws -> Value? {
        do {
            return try container.decode(type)
        } catch DecodingError.typeMismatch {
            return nil
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .null: try container.encodeNil()
        case .bool(let value): try container.encode(value)
        case .integer(let value): try container.encode(value)
        case .number(let value): try container.encode(value)
        case .string(let value): try container.encode(value)
        case .array(let value): try container.encode(value)
        case .object(let value): try container.encode(value)
        }
    }

    public subscript(key: String) -> NativeAgentJSON? {
        if case .object(let fields) = self { fields[key] } else { nil }
    }

    public var text: String? {
        if case .string(let value) = self { value } else { nil }
    }

    public var whole: Int? {
        if case .integer(let value) = self { value } else { nil }
    }

    public var items: [NativeAgentJSON]? {
        if case .array(let value) = self { value } else { nil }
    }

    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(self)
    }
}

extension NativeAgentJSON: ExpressibleByNilLiteral, ExpressibleByBooleanLiteral, ExpressibleByIntegerLiteral,
    ExpressibleByStringLiteral, ExpressibleByArrayLiteral, ExpressibleByDictionaryLiteral
{
    public init(nilLiteral: ()) { self = .null }
    public init(booleanLiteral value: Bool) { self = .bool(value) }
    public init(integerLiteral value: Int) { self = .integer(value) }
    public init(stringLiteral value: String) { self = .string(value) }
    public init(arrayLiteral elements: NativeAgentJSON...) { self = .array(elements) }
    public init(dictionaryLiteral elements: (String, NativeAgentJSON)...) {
        self = .object(Dictionary(elements, uniquingKeysWith: { _, last in last }))
    }
}
