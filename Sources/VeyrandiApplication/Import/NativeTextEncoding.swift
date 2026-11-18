public import Foundation

/// The character set of a text file that states none: CSV, TSV, TAB, TXT, and QIF.
public enum NativeTextEncoding: String, Hashable, Sendable, CaseIterable {
    case utf8, utf16, windows1251, windows1252

    var encoding: String.Encoding {
        switch self {
        case .utf8: .utf8
        case .utf16: .utf16
        case .windows1251: .windowsCP1251
        case .windows1252: .windowsCP1252
        }
    }

    /// The character sets that can read these bytes, the most likely one first. UTF-16 needs a byte order mark, and
    /// valid UTF-8 is UTF-8; these leave no choice. Other bytes are a Windows code page, which no byte states, so
    /// both pages are offered. Bytes with a zero and no UTF-16 mark are not text and give no choice.
    public static func choices(for data: Data) -> [Self] {
        if data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF]) {
            return utf16.text(data) == nil ? [] : [.utf16]
        }
        guard !data.contains(0) else { return [] }
        if utf8.text(data) != nil { return [.utf8] }
        let pages: [Self] = looksCyrillic(data) ? [.windows1251, .windows1252] : [.windows1252, .windows1251]
        return pages.filter { $0.text(data) != nil }
    }

    /// Cyrillic text is words of bytes above 0x7F, so most of these bytes have a neighbour of the same kind.
    /// Western text has single accented letters between ASCII letters.
    static func looksCyrillic(_ data: Data) -> Bool {
        var high = 0
        var joined = 0
        var previous = false
        for byte in data {
            let isHigh = byte >= 0xC0
            if isHigh {
                high += 1
                if previous { joined += 2 }
            }
            previous = isHigh
        }
        // A run of n letters adds 2(n - 1), so a file of two-letter words gives exactly 1.
        return high > 0 && joined >= high
    }

    /// The text of the bytes in this character set, without a byte order mark, or nil when the bytes do not fit.
    func text(_ data: Data) -> String? {
        guard let text = String(data: data, encoding: encoding) else { return nil }
        return text.hasPrefix("\u{FEFF}") ? String(text.dropFirst()) : text
    }
}
