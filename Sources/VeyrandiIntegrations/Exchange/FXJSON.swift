import Foundation
import VeyrandiCore

indirect enum FXJSON {
    case object([String: FXJSON]), array([FXJSON]), text(String), number(String), flag(Bool), null

    var object: [String: FXJSON] {
        get throws { guard case .object(let value) = self else { throw FXError.invalidResponse }; return value }
    }
    var array: [FXJSON] {
        get throws { guard case .array(let value) = self else { throw FXError.invalidResponse }; return value }
    }
    var text: String {
        get throws {
            switch self {
            case .text(let value), .number(let value): return value
            default: throw FXError.invalidResponse
            }
        }
    }
    var textValue: String? {
        switch self {
        case .text(let value), .number(let value): value
        default: nil
        }
    }
    var textOrNil: String? {
        get throws {
            if case .null = self { return nil }
            return try text
        }
    }
    var bool: Bool? { if case .flag(let value) = self { return value }; return nil }
    subscript(key: String) -> FXJSON? { if case .object(let value) = self { return value[key] }; return nil }
    func required(_ key: String) throws -> FXJSON {
        guard let value = self[key] else { throw FXError.invalidResponse }; return value
    }
}

struct FXJSONParser {
    private let bytes: [UInt8]
    private var index = 0
    private var nodes = 0
    init(data: Data, source: FXSource) throws {
        guard data.count <= FXResponseLimit.bytes(for: source) else { throw FXError.responseTooLarge }
        bytes = Array(data)
    }
    mutating func parse() throws -> FXJSON {
        let result = try value(depth: 0)
        whitespace()
        guard index == bytes.count else { throw FXError.invalidResponse }
        return result
    }
    private mutating func whitespace() {
        while index < bytes.count, [9, 10, 13, 32].contains(bytes[index]) { index += 1 }
    }
    private mutating func value(depth: Int) throws -> FXJSON {
        nodes += 1
        guard depth <= 16, nodes <= 100_000 else { throw FXError.resourceLimit }
        whitespace()
        guard index < bytes.count else { throw FXError.invalidResponse }
        switch bytes[index] {
        case 123: return try object(depth: depth)
        case 91: return try array(depth: depth)
        case 34: return .text(try string())
        case 116: try literal("true"); return .flag(true)
        case 102: try literal("false"); return .flag(false)
        case 110: try literal("null"); return .null
        default: return .number(try number())
        }
    }
    private mutating func object(depth: Int) throws -> FXJSON {
        index += 1; whitespace()
        var result: [String: FXJSON] = [:]
        if consume(125) { return .object(result) }
        repeat {
            whitespace(); let key = try string(); whitespace()
            guard consume(58), result[key] == nil else { throw FXError.invalidResponse }
            result[key] = try value(depth: depth + 1); whitespace()
            if consume(125) { return .object(result) }
        } while consume(44)
        throw FXError.invalidResponse
    }
    private mutating func array(depth: Int) throws -> FXJSON {
        index += 1; whitespace(); var result: [FXJSON] = []
        if consume(93) { return .array(result) }
        repeat {
            result.append(try value(depth: depth + 1)); whitespace()
            if consume(93) { return .array(result) }
        } while consume(44)
        throw FXError.invalidResponse
    }
    private mutating func string() throws -> String {
        let start = index
        guard consume(34) else { throw FXError.invalidResponse }
        while index < bytes.count {
            let byte = bytes[index]; index += 1
            if byte == 34 {
                let data = Data(bytes[start..<index])
                do {
                    let object = try JSONSerialization.jsonObject(with: data, options: .fragmentsAllowed)
                    guard let value = object as? String else { throw FXError.invalidResponse }
                    return value
                } catch {
                    throw FXError.invalidResponse
                }
            }
            if byte == 92 { index += 1 }
        }
        throw FXError.invalidResponse
    }
    private func isNumberByte(_ byte: UInt8) -> Bool {
        [45, 43, 46, 69, 101].contains(byte) || (48...57).contains(byte)
    }
    private mutating func number() throws -> String {
        let start = index
        while index < bytes.count, isNumberByte(bytes[index]) {
            index += 1
        }
        guard let text = String(bytes: bytes[start..<index], encoding: .utf8) else { throw FXError.invalidResponse }
        guard
            text.range(
                of: #"^-?(0|[1-9][0-9]*)(\.[0-9]+)?([eE][+-]?[0-9]+)?$"#,
                options: .regularExpression) != nil
        else { throw FXError.invalidResponse }
        return text
    }
    private mutating func literal(_ text: String) throws {
        for byte in text.utf8 { guard consume(byte) else { throw FXError.invalidResponse } }
    }
    private mutating func consume(_ byte: UInt8) -> Bool {
        guard index < bytes.count, bytes[index] == byte else { return false }; index += 1; return true
    }
}
