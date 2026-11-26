import Foundation

enum NativeStoredJSON {
    static func matches(_ input: Data, encoded: Data) throws -> Bool {
        if input == encoded { return true }
        guard memberCount(input) == memberCount(encoded),
            let stored = try JSONSerialization.jsonObject(with: input) as? NSDictionary,
            let expected = try JSONSerialization.jsonObject(with: encoded) as? NSDictionary
        else { return false }
        return stored.isEqual(expected)
    }

    private static func memberCount(_ data: Data) -> Int {
        var quoted = false
        var escaped = false
        var count = 0
        for byte in data {
            if escaped {
                escaped = false
            } else if quoted && byte == 92 {
                escaped = true
            } else if byte == 34 {
                quoted.toggle()
            } else if !quoted && byte == 58 {
                count += 1
            }
        }
        return count
    }
}
