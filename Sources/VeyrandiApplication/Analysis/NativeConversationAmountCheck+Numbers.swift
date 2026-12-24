import VeyrandiCore

extension NativeConversationAmountCheck {
    func containsUncountedNumber(_ text: Substring) -> Bool {
        var rest = Substring(withoutDates(text))
        while let start = rest.firstIndex(where: Self.isDigit) {
            let digits = rest[start...].prefix(while: Self.isDigit)
            let after = rest[digits.endIndex...]
            let tail = Self.unitTail(after, digits: digits)
            guard isAccepted(digits, before: rest.base[..<start], after: after, tail: tail) else { return true }
            rest = tail
        }
        return false
    }

    private func isAccepted(_ digits: Substring, before: Substring, after: Substring, tail: Substring) -> Bool {
        let unit = tail.prefix(while: \.isLetter).caseKey
        let koreanDay = before.last == "월" && Self.isKoreanWord("일", unit)
        guard !NativeEastAsianText.joinsWords(before.last) || koreanDay, digits.count <= 4,
            digits.allSatisfy(\.isASCII), let count = Int(digits)
        else { return false }
        let kind = Self.kind(of: unit, count: count, language: language)
        let year = digits.count == 4 && years.contains(count) && isYear(unit, kind: kind, before: before, after: after)
        let counted = kind.map { count <= limits[$0, default: 0] } ?? false
        let vietnamese = isVietnameseCalendarNumber(count, unit: unit, before: before)
        return year || counted || vietnamese || isDate(count, unit: unit, before: before, tail: tail)
            || isPart(count, unit: unit, rest: tail.dropFirst(unit.count))
    }

    private static func unitTail(_ after: Substring, digits: Substring) -> Substring {
        var tail = after
        if let gap = tail.first, [" ", "\u{00A0}", "\u{202F}", "-"].contains(gap), !startsHangul(tail.dropFirst()) {
            tail = tail.dropFirst()
        }
        if tail.first == "." {
            let next = tail.dropFirst().drop(while: { $0 == " " })
            let word = next.prefix(while: \.isLetter).caseKey
            if [months, germanMonths, norwegianMonths, finnishMonths].contains(where: { $0.contains(word) }) {
                tail = next
            }
        }
        let unit = tail.prefix(while: \.isLetter).caseKey
        let next = tail.dropFirst(unit.count)
        let ending = after.first == "-" && numberEndings.contains(unit)
        guard next.first == " ", ending || unit == "er" && digits == "1" else { return tail }
        return next.dropFirst()
    }

    private func isPart(_ count: Int, unit: String, rest: Substring) -> Bool {
        let nordic = language == .danish && unit == "af" || [.swedish, .norwegian].contains(language) && unit == "av"
        guard nordic || ["of", "из", "von", "sur", "di", "su", "de", "van"].contains(unit) else { return false }
        let tail = rest.drop(while: { $0 == " " })
        let digits = tail.prefix(while: \.isNumber)
        guard let whole = Int(digits), count <= whole else { return false }
        let word = tail.dropFirst(digits.count).drop(while: { $0 == " " || $0 == "\u{00A0}" }).prefix(while: \.isLetter)
        guard let kind = Self.kind(of: word.caseKey, count: whole, language: language) else { return false }
        if unit == "sur", ![.category, .account, .subscription, .budget, .plan].contains(kind) { return false }
        return whole <= limits[kind, default: 0]
    }
}
