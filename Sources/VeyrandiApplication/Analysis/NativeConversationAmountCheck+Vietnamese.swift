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
        #"(?<!\p{L})"# + vietnameseNumber + #" (?:trăm|chục|tỷ(?! lệ| giá)|tỉ(?! lệ| giá)|đồng(?! thời| ý| bộ| hồ)|"#
        + #"đô(?! thị))(?!\p{L})|(?<!\p{L})mười (?:một|hai|ba|bốn|lăm|sáu|bảy|tám|chín)(?!\p{L})|"#
        + #"(?<!\p{L})(?:(?:bằng|tiền) (?:đồng(?! thời| hồ)|đô(?! thị))|"#
        + #"việt nam đồng|đồng việt nam|đô la|đô mỹ)(?!\p{L})"#

    func isVietnameseCalendarNumber(_ count: Int, before: Substring) -> Bool {
        guard language == .vietnamese else { return false }
        let word = before.split(whereSeparator: { !$0.isLetter }).last?.lowercased()
        guard before.last == " " else { return false }
        return word == "ngày" && (1...31).contains(count) || word == "tháng" && (1...12).contains(count)
            || word == "năm" && years.contains(count)
    }
}
