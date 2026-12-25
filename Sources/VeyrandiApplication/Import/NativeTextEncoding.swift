public import Foundation

public enum NativeTextEncoding: String, Hashable, Sendable, CaseIterable {
    case utf8, utf16, gb18030, shiftJIS, iso88592, iso88596, iso88598
    case windows874, windows1250, windows1251, windows1252, windows1253, windows1255, windows1256, windows1257

    var encoding: String.Encoding {
        switch self {
        case .utf8: .utf8
        case .utf16: .utf16
        case .gb18030:
            .init(
                rawValue: CFStringConvertEncodingToNSStringEncoding(
                    CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)))
        case .shiftJIS:
            .init(
                rawValue: CFStringConvertEncodingToNSStringEncoding(
                    CFStringEncoding(CFStringEncodings.dosJapanese.rawValue)))
        case .iso88592: .isoLatin2
        case .windows1250: .windowsCP1250
        case .windows1251: .windowsCP1251
        case .windows1252: .windowsCP1252
        case .windows1253: .windowsCP1253
        case .windows1255:
            .init(
                rawValue: CFStringConvertEncodingToNSStringEncoding(
                    CFStringEncoding(CFStringEncodings.windowsHebrew.rawValue)))
        case .iso88598:
            .init(
                rawValue: CFStringConvertEncodingToNSStringEncoding(
                    CFStringEncoding(CFStringEncodings.isoLatinHebrew.rawValue)))
        case .windows1256:
            .init(
                rawValue: CFStringConvertEncodingToNSStringEncoding(
                    CFStringEncoding(CFStringEncodings.windowsArabic.rawValue)))
        case .iso88596:
            .init(
                rawValue: CFStringConvertEncodingToNSStringEncoding(
                    CFStringEncoding(CFStringEncodings.isoLatinArabic.rawValue)))
        case .windows1257:
            .init(
                rawValue: CFStringConvertEncodingToNSStringEncoding(
                    CFStringEncoding(CFStringEncodings.windowsBalticRim.rawValue)))
        case .windows874:
            .init(
                rawValue: CFStringConvertEncodingToNSStringEncoding(
                    CFStringEncoding(CFStringEncodings.dosThai.rawValue)))
        }
    }

    public static func choices(for data: Data) -> [Self] {
        if data.starts(with: [0xFF, 0xFE]) || data.starts(with: [0xFE, 0xFF]) || data.contains(0) {
            return utf16.text(data) == nil ? [] : [.utf16]
        }
        if utf8.text(data) != nil { return [.utf8] }
        let eastAsian: [Self] =
            looksChinese(data)
            ? [.gb18030] : looksJapanese(data) ? [.shiftJIS] : looksThai(data) ? [.windows874] : []
        let latin: [Self] =
            looksCentralEuropean(data)
            ? [.windows1250, .windows1252, .windows1257] : [.windows1252, .windows1250, .windows1257]
        let script: [Self] = looksGreek(data) ? [.windows1253, .windows1251] : [.windows1251, .windows1253]
        let arabic = [Self.windows1256, .iso88596].filter { looksArabic(data, as: $0) }
        let hebrew = [Self.windows1255, .iso88598].filter { looksHebrew(data, as: $0) }
        let polish: [Self] = looksLatin2(data) ? [.iso88592] : []
        let others = looksLikeWords(data) ? script + latin : latin + script
        let unnamed = [Self.windows1256, .iso88596, .windows1255, .iso88598].filter {
            !arabic.contains($0) && !hebrew.contains($0)
        }
        return (eastAsian + hebrew + arabic + polish + others + unnamed).filter { $0.text(data) != nil }
    }

    private static func looksChinese(_ data: Data) -> Bool {
        guard let text = gb18030.text(data) else { return false }
        return ["金额", "日期", "交易", "账户", "支出", "收入", "备注", "余额", "账单", "时间"].contains(where: text.contains)
    }

    private static func looksThai(_ data: Data) -> Bool {
        guard let text = windows874.text(data) else { return false }
        return ["วันที่", "จำนวนเงิน", "รายการ", "บัญชี", "คงเหลือ", "ถอน", "ฝาก"].contains(where: text.contains)
    }

    private static func looksJapanese(_ data: Data) -> Bool {
        guard let text = shiftJIS.text(data) else { return false }
        if ["日付", "金額", "残高", "利用日", "取引日", "年月日", "摘要", "出金"].contains(where: text.contains) { return true }
        return text.matches(of: #/[\u3041-\u30FF]{2}/#).count >= 2
    }

    private static func looksArabic(_ data: Data, as candidate: Self) -> Bool {
        guard let text = candidate.text(data) else { return false }
        let columns = ["تاريخ", "مبلغ", "الرصيد", "الوصف", "الحساب", "العملة", "البيان"]
        return columns.contains(where: text.contains)
    }

    private static func looksHebrew(_ data: Data, as candidate: Self) -> Bool {
        guard let text = candidate.text(data) else { return false }
        let columns = ["תאריך", "סכום", "יתרה", "תיאור", "חובה", "זכות", "אסמכתא"]
        return text.split { !$0.isLetter }.contains { columns.contains(String($0)) }
    }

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
        return high > 0 && joined >= high
    }

    static func looksGreek(_ data: Data) -> Bool {
        var previous: UInt8 = 0
        for byte in data {
            if (0xDC...0xDF).contains(byte), (0xE0...0xFE).contains(previous) { return true }
            previous = byte
        }
        return false
    }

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

    static func looksLatin2(_ data: Data) -> Bool {
        func isSmallLetter(_ byte: UInt8) -> Bool { (0x61...0x7A).contains(byte) }
        let bytes = [UInt8](data)
        guard !bytes.contains(where: (0x80...0x9F).contains) else { return false }
        return bytes.indices.contains { index in
            guard bytes[index] == 0xB1 || bytes[index] == 0xB6 else { return false }
            let before = index > 0 ? bytes[index - 1] : 0
            let after = index + 1 < bytes.count ? bytes[index + 1] : 0
            return isSmallLetter(before) || before >= 0xC0 || isSmallLetter(after)
        }
    }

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

    func text(_ data: Data) -> String? {
        var encoding = encoding
        if self == .utf16, !data.starts(with: [0xFF, 0xFE]), !data.starts(with: [0xFE, 0xFF]) {
            guard let order = Self.unmarkedWide(data) else { return nil }
            encoding = order
        }
        guard let text = String(data: data, encoding: encoding) else { return nil }
        if encoding != self.encoding, text.unicodeScalars.contains(where: Self.isBinary) { return nil }
        return text.hasPrefix("\u{FEFF}") ? String(text.dropFirst()) : text
    }
}
