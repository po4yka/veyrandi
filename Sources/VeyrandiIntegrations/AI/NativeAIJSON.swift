import Foundation

enum NativeAIJSON {
    static func object(_ data: Data) -> [String: Any]? {
        let parsed: Any
        do {
            parsed = try JSONSerialization.jsonObject(with: data)
        } catch {
            return nil
        }
        guard var object = parsed as? [String: Any] else { return nil }
        if var usage = object["usage"] as? [String: Any], usage["cost"] is NSNumber,
            let cost = numberText(in: data, path: ["usage", "cost"])
        {
            usage["cost"] = cost
            object["usage"] = usage
        }
        return object
    }

    static func numberText(in data: Data, path: [String]) -> String? {
        var scan = Scan(bytes: Array(data))
        return scan.number(at: path[...])
    }

    private struct Scan {
        let bytes: [UInt8]
        var index = 0

        mutating func number(at path: ArraySlice<String>) -> String? {
            whitespace()
            guard let key = path.first else {
                let start = index
                while index < bytes.count,
                    bytes[index] == 45 || bytes[index] == 43 || bytes[index] == 46
                        || bytes[index] == 69 || bytes[index] == 101 || (48...57).contains(bytes[index])
                {
                    index += 1
                }
                return index > start ? String(bytes: bytes[start..<index], encoding: .utf8) : nil
            }
            guard consume(123) else { return nil }
            repeat {
                whitespace()
                guard let name = string() else { return nil }
                whitespace()
                guard consume(58) else { return nil }
                if name.elementsEqual(key.utf8) { return number(at: path.dropFirst()) }
                skipValue()
                whitespace()
            } while consume(44)
            return nil
        }

        private mutating func string() -> ArraySlice<UInt8>? {
            guard consume(34) else { return nil }
            let start = index
            while index < bytes.count {
                if bytes[index] == 34 {
                    index += 1
                    return bytes[start..<(index - 1)]
                }
                index += bytes[index] == 92 ? 2 : 1
            }
            return nil
        }

        private mutating func skipValue() {
            whitespace()
            var depth = 0
            while index < bytes.count {
                switch bytes[index] {
                case 34:
                    _ = string()
                    if depth == 0 { return }
                    continue
                case 123, 91: depth += 1
                case 125, 93:
                    if depth == 0 { return }
                    depth -= 1
                    if depth == 0 { index += 1; return }
                case 44 where depth == 0: return
                default: break
                }
                index += 1
            }
        }

        private mutating func whitespace() {
            while index < bytes.count, [9, 10, 13, 32].contains(bytes[index]) { index += 1 }
        }

        private mutating func consume(_ byte: UInt8) -> Bool {
            guard index < bytes.count, bytes[index] == byte else { return false }
            index += 1
            return true
        }
    }
}
