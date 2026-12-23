import VeyrandiCore

extension NativeConversationAmountCheck {
    static let vietnameseWords = NativeAmountWords(
        parts: ["nghìn", "ngàn", "triệu"],
        numbers: ["mươi"],
        counted: [
            "ngày": .day, "tuần": .week, "tháng": .month, "năm": .year, "giờ": .hour, "bản": .record,
            "giao": .record, "lần": .record, "khoản": .record, "danh": .category, "tài": .account,
            "gói": .subscription, "ngân": .budget, "kế": .plan,
        ])

    private static let vietnameseNumber = "(?:một|hai|ba|bốn|tư|năm|lăm|sáu|bảy|tám|chín|mười|vài|mấy|chục|nửa)"

    static let vietnameseAmountPhrase =
        #"(?<!\p{L})"# + vietnameseNumber + #"\s+(?:trăm|chục|tỷ(?!\s+lệ|\s+giá)|tỉ(?!\s+lệ|\s+giá)|"#
        + #"đồng(?!\s+thời|\s+ý|\s+bộ|\s+hồ)|đô(?!\s+thị))(?!\p{L})|"#
        + #"(?<!\p{L})mười\s+(?:một|hai|ba|bốn|lăm|sáu|bảy|tám|chín)(?!\p{L})|"#
        + #"(?<!\p{L})(?:(?:bằng|tiền)\s+(?:đồng(?!\s+thời|\s+hồ)|đô(?!\s+thị))|"#
        + #"việt\s+nam\s+đồng|đồng\s+việt\s+nam|đô\s+la|đô\s+mỹ)(?!\p{L})"#

    private static let vietnameseMoneyUnits: Set<String> = [
        "đồng", "đô", "đ", "tỷ", "tỉ", "trăm", "chục", "nghìn", "ngàn", "triệu", "k", "tr",
    ]

    func isVietnameseCalendarNumber(_ count: Int, unit: String, before: Substring) -> Bool {
        guard language == .vietnamese, before.last?.isWhitespace == true, !Self.vietnameseMoneyUnits.contains(unit)
        else { return false }
        let words = before.split(whereSeparator: { !$0.isLetter }).suffix(2).map { $0.lowercased() }
        guard let word = words.last, !["mỗi", "hàng", "hằng"].contains(words.dropLast().last ?? "") else {
            return false
        }
        return word == "ngày" && (1...31).contains(count) || word == "tháng" && (1...12).contains(count)
            || word == "năm" && years.contains(count)
    }
}
