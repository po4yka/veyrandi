public import Foundation

public enum NativeCSVCell: Hashable, Sendable {
    case scalar(String), text(String)
    public var encodedSize: Int {
        let raw: String
        let marker: Int
        switch self {
        case .scalar(let text): raw = text; marker = 0
        case .text(let text): raw = text; marker = text.isEmpty ? 0 : 7
        }
        return raw.utf8.count + raw.utf8.reduce(0) { $0 + ($1 == 34 ? 1 : 0) } + marker + 2
    }
    public var quoted: String {
        let value: String
        switch self {
        case .scalar(let text): value = text
        case .text(let text): value = text.isEmpty ? "" : "[text] " + text
        }
        return "\"" + value.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
    public static let byteOrderMark = Data([0xEF, 0xBB, 0xBF])
    public static func row(_ fields: [Self]) -> String { fields.map(\.quoted).joined(separator: ",") }
}
