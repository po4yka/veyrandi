import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    private static let unitFactors: [Character: Decimal] = [
        "千": 1_000, "万": 10_000, "萬": 10_000, "亿": 100_000_000, "億": 100_000_000, "百": 100,
        "毛": Decimal(1) / 10, "角": Decimal(1) / 10,
    ]
    private static let unitsRefusedBeforeYen = Set("亿億百")
    private static let unitsNeedingClose = Set("百毛角")

    private static func withoutUnits(
        _ value: ExactDecimal, end: String.Index, in text: String, home: String?
    ) -> (value: ExactDecimal, end: String.Index)? {
        if let thai = NativeThaiText.scaled(value.decimalValue, at: end, in: text) {
            return ExactDecimal(exactly: "\(thai.value)").map { ($0, thai.end) }
        }
        if let indian = indianScaled(value, at: end, in: text) { return indian }
        return hasDetachedUnits(end, in: text, home: home) ? nil : (value, end)
    }

    static func scaled(
        _ value: ExactDecimal, at range: Range<String.Index>, in text: String, home: String?
    ) -> (value: ExactDecimal, end: String.Index)? {
        let head = text[..<range.lowerBound]
        guard !followsUnit(head), !NativeHebrewText.continuesAmount(head) else { return nil }
        let units = text[range.upperBound...].prefix { unitFactors[$0] != nil }
        switch spokenUnit(after: text[range.upperBound...]) {
        case .scaled(let factor, let end):
            return ExactDecimal(exactly: "\(value.decimalValue * factor)").map { ($0, end) }
        case .unreadable: return nil
        case .none: break
        }
        guard !units.isEmpty else {
            return withoutUnits(value, end: range.upperBound, in: text, home: home)
        }
        if units.contains(where: { unitsNeedingClose.contains($0) }), !closes(units.endIndex, in: text, home: home) {
            let quantity = units.count > 1 || text[range].count == 1
            let approximate = text[units.endIndex...].first.map { "多余餘来來左几幾".contains($0) } == true
            let refused = quantity || approximate || isUnfinished(text[units.endIndex...])
            return refused ? nil : (value, range.upperBound)
        }
        guard units.count <= 3, let last = units.last.flatMap({ unitFactors[$0] }) else { return nil }
        var total = units.reduce(value.decimalValue) { $0 * (unitFactors[$1] ?? 1) }
        var end = units.endIndex
        if last >= 1_000, let rest = remainder(text[end...], below: last) {
            total += rest.value
            end = rest.end
        }
        let before = text[..<range.lowerBound].last
        let refusedBeforeYen =
            units.contains { unitsRefusedBeforeYen.contains($0) }
            || before.map { unitsRefusedBeforeYen.contains($0) } == true
        if refusedBeforeYen, text[end...].drop(while: { $0 == " " }).hasPrefix("円") { return nil }
        guard !isUnfinished(text[end...]) else { return nil }
        return ExactDecimal(exactly: "\(total)").map { ($0, end) }
    }

    private static func spokenUnit(after text: Substring) -> NativeArabicText.Spoken {
        let arabic = NativeArabicText.spokenUnit(after: text)
        if case .none = arabic { return NativeHebrewText.spokenUnit(after: text) }
        return arabic
    }

    private static func followsUnit(_ head: Substring) -> Bool {
        let tail = head.suffix(2)
        guard tail.count == 2, let before = tail.first, let last = tail.last else { return false }
        return before.isNumber && (unitFactors[last] != nil || last == "零")
    }

    private static func hasDetachedUnits(_ index: String.Index, in text: String, home: String?) -> Bool {
        let units = text[index...].drop { $0 == " " }.prefix { unitFactors[$0] != nil }
        return !units.isEmpty && closes(units.endIndex, in: text, home: home)
    }

    private static func closes(_ index: String.Index, in text: String, home: String?) -> Bool {
        guard let next = text[index...].first else { return true }
        return !(next.isLetter || next.isNumber) || "钱錢".contains(next)
            || currencyAfter(index, in: text, home: home) != nil
    }

    private static func isUnfinished(_ rest: Substring) -> Bool {
        guard let next = rest.first else { return false }
        if next == "." || next == "," { return rest.dropFirst().first?.isNumber == true }
        return next.isNumber || next == "零" || unitFactors[next] != nil
    }

    private static func remainder(_ rest: Substring, below unit: Decimal) -> (value: Decimal, end: String.Index)? {
        guard let match = rest.prefixMatch(of: #/([0-9]{1,3}(?:,[0-9]{3})+|[0-9]+)(千?)/#) else { return nil }
        let digits = match.1.filter { $0 != "," }
        guard let number = Decimal(string: String(digits), locale: Locale(identifier: "en_US_POSIX")) else {
            return nil
        }
        let value = match.2.isEmpty ? number : number * 1_000
        let end = match.range.upperBound
        guard value < unit, !match.2.isEmpty || digits.count >= 3 || rest[end...].hasPrefix("円") else { return nil }
        return (value, end)
    }
}
