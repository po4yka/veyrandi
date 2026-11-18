public import Foundation

/// The character set of a text file that states none: CSV, TSV, TAB, TXT, QIF, and an OFX file with no `CHARSET`.
public enum NativeTextEncoding: String, Hashable, Sendable, CaseIterable {
    case utf8, utf16, windows1250, windows1251, windows1252, windows1253, windows1257

    /// The code pages of the markets: Central Europe, Cyrillic, Western Europe, Greek, and Baltic. Georgian bank
    /// files are Unicode; no Windows code page holds Georgian letters.
    var encoding: String.Encoding {
        switch self {
        case .utf8: .utf8
        case .utf16: .utf16
        case .windows1250: .windowsCP1250
        case .windows1251: .windowsCP1251
        case .windows1252: .windowsCP1252
        case .windows1253: .windowsCP1253
        case .windows1257:
            .init(
                rawValue: CFStringConvertEncodingToNSStringEncoding(
                    CFStringEncoding(CFStringEncodings.windowsBalticRim.rawValue)))
        }
    }

    /// The character sets that can read these bytes, the most likely one first. UTF-16 has a byte order mark or the
    /// zero bytes of its ASCII characters, and valid UTF-8 is UTF-8; these leave no choice. Other bytes are a
    /// Windows code page, which no byte states, so each page that can read the bytes is offered. Other bytes with a
    /// zero are not text and give no choice.
    public static func choices(for data: Data) -> [Self] {
        if data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF]) || data.contains(0) {
            return utf16.text(data) == nil ? [] : [.utf16]
        }
        if utf8.text(data) != nil { return [.utf8] }
        let latin: [Self] =
            looksCentralEuropean(data)
            ? [.windows1250, .windows1252, .windows1257] : [.windows1252, .windows1250, .windows1257]
        let script: [Self] = looksGreek(data) ? [.windows1253, .windows1251] : [.windows1251, .windows1253]
        return (looksLikeWords(data) ? script + latin : latin + script).filter { $0.text(data) != nil }
    }

    /// Cyrillic and Greek text is words of bytes above 0x7F, so most of these bytes have a neighbour of the same
    /// kind. Latin text has single accented letters between ASCII letters.
    static func looksLikeWords(_ data: Data) -> Bool {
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

    /// A Greek accented vowel (0xDC to 0xDF) follows a small letter, as in `καφές`. In Windows-1251 these bytes are
    /// the capitals Ь, Э, Ю, and Я, which do not follow a small letter. Greek in capitals only gives no such sign.
    static func looksGreek(_ data: Data) -> Bool {
        var previous: UInt8 = 0
        for byte in data {
            if (0xDC...0xDF).contains(byte), (0xE0...0xFE).contains(previous) { return true }
            previous = byte
        }
        return false
    }

    /// A Polish or Slovak letter that Windows-1252 reads as a sign: `ł`, `ą`, `Ł`, `Ż` before a letter, `Ą`, `Ľ`,
    /// `ľ` next to a letter, or `ż` after a letter. The signs `³`, `¹`, `£`, `¯`, `¥`, `¼`, `¾`, and `¿` do not
    /// stand there in Western text. Czech, Hungarian, and Baltic letters are also Western letters, so only the
    /// person can tell those pages apart.
    static func looksCentralEuropean(_ data: Data) -> Bool {
        func isLetter(_ byte: UInt8?) -> Bool {
            guard let byte else { return false }
            return (0x41...0x5A).contains(byte) || (0x61...0x7A).contains(byte) || byte >= 0xC0
        }
        let bytes = [UInt8](data)
        for (index, byte) in bytes.enumerated() {
            let before = index > 0 ? bytes[index - 1] : nil
            let after = index + 1 < bytes.count ? bytes[index + 1] : nil
            switch byte {
            case 0xB3, 0xB9, 0xA3, 0xAF: if isLetter(after) { return true }
            case 0xA5, 0xBC, 0xBE: if isLetter(before) || isLetter(after) { return true }
            case 0xBF: if isLetter(before) { return true }
            default: break
            }
        }
        return false
    }

    /// The byte order of UTF-16 text without a mark. The digits, separators, and line ends of a table are ASCII,
    /// so at least one unit in five has a zero byte, and the zeros stand on one side of the units.
    static func unmarkedWide(_ data: Data) -> String.Encoding? {
        guard data.count >= 2, data.count.isMultiple(of: 2) else { return nil }
        var first = 0
        var second = 0
        for (offset, byte) in data.enumerated() where byte == 0 {
            if offset.isMultiple(of: 2) { first += 1 } else { second += 1 }
        }
        let units = data.count / 2
        if second * 5 >= units, first * 10 <= second { return .utf16LittleEndian }
        if first * 5 >= units, second * 10 <= first { return .utf16BigEndian }
        return nil
    }

    private static func isBinary(_ scalar: Unicode.Scalar) -> Bool {
        scalar.properties.generalCategory == .control && !["\t", "\n", "\r"].contains(scalar)
    }

    /// The text of the bytes in this character set, without a byte order mark, or nil when the bytes do not fit.
    func text(_ data: Data) -> String? {
        var encoding = encoding
        if self == .utf16, !data.starts(with: [0xFF, 0xFE]), !data.starts(with: [0xFE, 0xFF]) {
            guard let order = Self.unmarkedWide(data) else { return nil }
            encoding = order
        }
        guard let text = String(data: data, encoding: encoding) else { return nil }
        // Binary 16-bit values can have the zeros of UTF-16. Text has no control character but tab and line ends.
        if encoding != self.encoding, text.unicodeScalars.contains(where: Self.isBinary) { return nil }
        return text.hasPrefix("\u{FEFF}") ? String(text.dropFirst()) : text
    }
}
