import Foundation

enum NativeThaiText {
    static func isThai(_ scalar: Unicode.Scalar) -> Bool {
        (0x0E01...0x0E3A).contains(scalar.value) || (0x0E40...0x0E4E).contains(scalar.value)
    }

    private static let months = [
        ("มกราคม", "ม.ค."), ("กุมภาพันธ์", "ก.พ."), ("มีนาคม", "มี.ค."), ("เมษายน", "เม.ย."), ("พฤษภาคม", "พ.ค."),
        ("มิถุนายน", "มิ.ย."), ("กรกฎาคม", "ก.ค."), ("สิงหาคม", "ส.ค."), ("กันยายน", "ก.ย."), ("ตุลาคม", "ต.ค."),
        ("พฤศจิกายน", "พ.ย."), ("ธันวาคม", "ธ.ค."),
    ]

    static let monthNames =
        "(?:"
        + months.flatMap { [$0.0, NSRegularExpression.escapedPattern(for: String($0.1.dropLast())) + #"\.?"#] }
        .joined(separator: "|") + ")"

    static func month(_ name: String) -> Int? {
        let key = name.filter { $0 != "." }
        return months.firstIndex { $0.0 == key || $0.1.filter { $0 != "." } == key }.map { $0 + 1 }
    }

    static func commonEra(_ year: Int) -> Int { year >= 2400 ? year - 543 : year }

    static func year(_ digits: String) -> Int? {
        guard let year = Int(digits) else { return nil }
        guard digits.count == 2 else { return commonEra(year) }
        return year >= 43 ? 1957 + year : 2000 + year
    }

    static let currencies: [(word: String, code: String)] = [
        ("บาท", "THB"), ("บ.", "THB"), ("ดอลลาร์ฮ่องกง", "HKD"), ("ดอลลาร์สิงคโปร์", "SGD"),
        ("ดอลลาร์ออสเตรเลีย", "AUD"), ("ดอลลาร์ไต้หวัน", "TWD"), ("ดอลลาร์แคนาดา", "CAD"),
        ("ดอลลาร์นิวซีแลนด์", "NZD"), ("ดอลลาร์", "USD"), ("ยูโร", "EUR"), ("เยน", "JPY"),
        ("ปอนด์สเตอร์ลิง", "GBP"), ("หยวน", "CNY"), ("วอน", "KRW"),
    ]

    private static let counters = [
        "แก้ว", "ชิ้น", "อัน", "คน", "ใบ", "ขวด", "กล่อง", "ถุง", "จาน", "ชาม", "ชุด", "ตัว", "คู่", "เล่ม", "แพ็ค",
        "แพ็ก", "ห่อ", "กระป๋อง", "ลูก", "ฟอง", "มื้อ", "ท่าน", "ครั้ง", "ชั่วโมง", "นาที", "โมง", "น.", "กิโล", "กก.",
        "กรัม", "ลิตร", "เมตร", "กม.", "เปอร์เซ็นต์", "ปอนด์",
    ]

    private static let periodCounters = ["วัน", "สัปดาห์", "อาทิตย์", "เดือน", "ปี"]

    static func isCounted(_ rest: Substring) -> Bool {
        let tail = rest.drop { $0 == " " }
        if periodCounters.contains(where: { tail.hasPrefix($0) && tail.dropFirst($0.count).first?.isLetter != true }) {
            return true
        }
        return counters.contains { counter in
            guard tail.hasPrefix(counter) else { return false }
            let next = tail.dropFirst(counter.count)
            return !next.hasPrefix("นี้") && !(counter == "คน" && next.hasPrefix("ละ"))
        }
    }

    private static let units: [(word: String, factor: Decimal)] = [
        ("ล้าน", 1_000_000), ("แสน", 100_000), ("หมื่น", 10_000), ("พัน", 1_000), ("ร้อย", 100),
    ]

    private static let namesAfterNumbers = ["ร้อยเอ็ด", "แสนแสบ", "แสนสิริ", "แสนอร่อย", "ล้านนา", "พันทิป"]

    private static func unit(at index: String.Index, in text: String) -> (factor: Decimal, end: String.Index)? {
        let tail = text[index...].drop { $0 == " " }
        guard let unit = units.first(where: { tail.hasPrefix($0.word) }),
            !namesAfterNumbers.contains(where: { tail.hasPrefix($0) })
        else { return nil }
        let next = tail.dropFirst(unit.word.count)
        if unit.word == "พัน", next.unicodeScalars.first == "ธ" { return nil }
        if unit.word == "ร้อย", next.hasPrefix("ละ") { return nil }
        return (unit.factor, next.startIndex)
    }

    static func scaled(
        _ value: Decimal, at index: String.Index, in text: String
    ) -> (value: Decimal, end: String.Index)? {
        guard var found = unit(at: index, in: text) else { return nil }
        var factor = found.factor
        while let next = unit(at: found.end, in: text) {
            factor *= next.factor
            found = next
        }
        var total = value * factor
        var end = found.end
        if text[end...].hasPrefix("ครึ่ง") {
            total += factor / 2
            end = text.index(end, offsetBy: "ครึ่ง".count)
        }
        if let match = text[end...].prefixMatch(of: #/ ?([0-9]{1,3}) ?/#),
            let rest = Decimal(string: String(match.1), locale: Locale(identifier: "en_US_POSIX")),
            let lower = scaled(rest, at: match.range.upperBound, in: text), lower.value < factor
        {
            total += lower.value
            end = lower.end
        } else if let match = text[end...].prefixMatch(of: #/ ?([0-9]{3}) ?(?=บาท|บ\.|฿|$)/#),
            let rest = Decimal(string: String(match.1), locale: Locale(identifier: "en_US_POSIX")), rest < factor
        {
            total += rest
            end = match.range.upperBound
        }
        return (total, end)
    }

    static let relativeDays: [(words: String, days: Int)] = [
        ("เมื่อวานซืน|เมื่อวานนี้ซืน|วานซืน", -2), ("เมื่อวาน(?:นี้)?|เมื่อคืน(?:นี้)?|วานนี้", -1), ("วันนี้", 0),
        ("มะรืน(?:นี้)?", 2), ("พรุ่งนี้", 1),
    ]

    static let monthlyWords = "ทุก ?เดือน|รายเดือน|เดือนละ|ต่อเดือน"
    static let weeklyWords = "ทุก ?(?:สัปดาห์|อาทิตย์)|รายสัปดาห์|(?:สัปดาห์|อาทิตย์)ละ"
    static let yearlyWords = "ทุก ?ปี|รายปี|ปีละ|ต่อปี"
    static let irregularWords = "เป็นประจำ(?! ?ทุก)|บางครั้ง|นานๆ ?ครั้ง"
    static let joiners = "และ|แล้วก็"
    static let totalWords =
        "ยอดรวม|รวมทั้งสิ้น|รวมทั้งหมด|รวมสุทธิ|รวมเงิน|ราคารวม|จำนวนเงินรวม|ยอดสุทธิ|ยอดชำระ|ยอดเงินรวม|^รวม(?!มิตร)"
    static let invoiceWords = "ใบแจ้งหนี้|ใบแจ้งค่า|กำหนดชำระ|ครบกำหนด|ชำระภายใน"
    static let balanceWords = "ยอดคงเหลือ|คงเหลือ|ยอดยกมา|ยอดยกไป"
    static let incomeWords = "(?<!จ่าย)เงินเดือน|รายได้|รายรับ|โบนัส|เงินคืน|ได้คืนเงิน|ได้รับ|(?<!ผู้|ใบเสร็จ|ใบ)รับเงิน|เงินเข้า|รับโอน"
    static let statementWords = "รายการเดินบัญชี|ใบแจ้งยอด"
    static let fillerWords =
        "จ่ายไป|ใช้ไป|เสียไป|หมดไป|ประมาณ|ราคา(?=\\s|$)|วันที่(?=\\s|$)|^\\s*(?:จ่าย|ซื้อ)"
    static let weekdays = "วัน(?:จันทร์|อังคาร|พุธ|พฤหัสบดี|พฤหัส|ศุกร์|เสาร์|อาทิตย์)(?:ที่)?"
    static let headingWords = totalWords + "|" + balanceWords + "|รวม|วันที่|ทั้งสิ้น"

    static func westernDate(_ value: String) -> String {
        let named = #"^(\d{1,2})\s*("# + monthNames + #")\s*(?:พ\.ศ\.|ค\.ศ\.)?\s*(\d{4}|\d{2})$"#
        let numbered = #"^(\d{1,2})([/.\-])(\d{1,2})\2((?:24|25)\d{2}|[67]\d)$"#
        let yearFirst = #"^((?:24|25)\d{2})([/.\-].*)$"#
        if let parts = groups(named, in: value), let month = month(parts[2]), let year = year(parts[3]) {
            return "\(year)/\(month)/\(parts[1])"
        }
        if let parts = groups(numbered, in: value), let year = year(parts[4]) {
            let separator = parts[2] == "." ? "." : "/"
            return [parts[1], parts[3], String(year)].joined(separator: separator)
        }
        if let parts = groups(yearFirst, in: value), let year = year(parts[1]) { return "\(year)\(parts[2])" }
        return value
    }

    private static func groups(_ pattern: String, in text: String) -> [String]? {
        let regex = NativeCaptureParser.regex(pattern)
        guard let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else { return nil }
        return (0..<match.numberOfRanges).map { Range(match.range(at: $0), in: text).map { String(text[$0]) } ?? "" }
    }
}
