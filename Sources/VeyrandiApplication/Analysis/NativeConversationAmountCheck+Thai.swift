extension NativeConversationAmountCheck {
    static let thaiWords = NativeAmountWords(exact: ["บาท", "ดอลลาร์", "ยูโร", "สตางค์"])

    static let thaiUnits: [(String, Counted)] = [
        ("วัน", .day), ("สัปดาห์", .week), ("อาทิตย์", .week), ("เดือน", .month), ("ปี", .year), ("ชั่วโมง", .hour),
        ("รายการ", .record), ("ครั้ง", .record), ("หมวด", .category), ("บัญชี", .account),
        ("การสมัครสมาชิก", .subscription), ("งบ", .budget), ("แผน", .plan),
    ]

    private static let thaiDigit = "(?:หนึ่ง|สอง|สาม|สี่|ห้า|หก|เจ็ด|แปด|เก้า)"
    private static let thaiScale = "(?:สิบ|ร้อย(?!ละ)|พัน(?!ธ)|หมื่น|แสน|ล้าน)"

    static let thaiAmount = [
        "(?:" + thaiDigit + "|สิบ|ยี่|หลาย|กี่|ครึ่ง)" + thaiScale,
        thaiScale + "(?:เอ็ด|" + thaiDigit + ")",
        "(?:หลัก|นับ|เป็น|กว่า|เกือบ)(?:ร้อย(?!ละ)|พัน(?!ธ)|หมื่น|แสน|ล้าน)",
        "(?:ร้อย|พัน|หมื่น|แสน|ล้าน)กว่า",
        "(?:สอง|สาม|สี่|ห้า|หก|เจ็ด|แปด|เก้า|สิบ) ?(?:รายการ|ครั้ง|วัน|สัปดาห์|เดือน|ปี|หมวด)",
        "(?:" + thaiDigit + "|สิบ|ร้อย|พัน|หมื่น|แสน|ล้าน) ?(?:เยน|ปอนด์|วอน)",
        "(?<!บท)บาท(?!หลวง|วิถี)|ดอลลาร์|ยูโร|หยวน|สตางค์",
    ].joined(separator: "|")

    static func thaiDates(_ years: ClosedRange<Int>) -> String {
        let accepted = years.flatMap { ["\($0)", "\($0 + 543)"] }.joined(separator: "|")
        let year = #"(?:(?:พ\.ศ\.|ค\.ศ\.|ปี) ?)?(?:"# + accepted + #")(?![0-9]|[.,][0-9])"#
        return [
            "(?:วันที่ ?)?(?<![0-9])(?:3[01]|[12][0-9]|[1-9]) ?" + NativeThaiText.monthNames + "(?: ?" + year + ")?",
            NativeThaiText.monthNames + " ?" + year,
            #"วันที่ ?(?:3[01]|[12][0-9]|[1-9])(?![0-9.,])"#,
            #"(?:พ\.ศ\.|ค\.ศ\.|ปี) ?(?:"# + accepted + #")(?![0-9]|[.,][0-9])"#,
        ].joined(separator: "|")
    }
}
