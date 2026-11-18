import Foundation
import VeyrandiCore

extension NativeCaptureParser {
    // MARK: - Dates

    static func dates(in text: String, today: FinancialDate, reading: Reading) -> [DateMatch] {
        dateCandidates(in: text, reading: reading).compactMap { candidate in
            guard let date = candidate.resolve(today) else { return nil }
            return .init(range: candidate.range, date: date)
        }
    }

    struct DateCandidate {
        let range: Range<String.Index>
        let resolve: (FinancialDate) -> FinancialDate?
    }

    static func dateCandidates(in text: String, reading: Reading) -> [DateCandidate] {
        var result: [DateCandidate] = []
        func add(_ pattern: String, _ make: @escaping ([String], FinancialDate) -> FinancialDate?) {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return }
            for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                guard let range = Range(match.range, in: text),
                    !result.contains(where: { $0.range.overlaps(range) })
                else { continue }
                let groups = (0..<match.numberOfRanges).map { index -> String in
                    Range(match.range(at: index), in: text).map { String(text[$0]) } ?? ""
                }
                result.append(.init(range: range) { make(groups, $0) })
            }
        }
        add(#"(?<!\d)(\d{4})-(\d{1,2})-(\d{1,2})(?!\d)"#) { parts, _ in
            day(parts[1], parts[2], parts[3])
        }
        add(#"(?<![\d.])(\d{1,2})\.(\d{1,2})\.(\d{4}|\d{2})(?![\d.])"#) { parts, _ in
            day(parts[3].count == 2 ? "20" + parts[3] : parts[3], parts[2], parts[1])
        }
        let monthFirst = reading.monthFirst
        add(#"(?<![\d/])(\d{1,2})/(\d{1,2})/(\d{4}|\d{2})(?![\d/])"#) { parts, _ in
            let year = parts[3].count == 2 ? "20" + parts[3] : parts[3]
            return monthFirst ? day(year, parts[1], parts[2]) : day(year, parts[2], parts[1])
        }
        // The year is a recent one, so "12 мая 1500" keeps 1500 as an amount.
        add(#"(?<!\d)(\d{1,2})\s+(\p{L}{3,9})\.?,?\s+((?:19|20)\d{2})(?!\d)"#) { parts, _ in
            month(parts[2]).flatMap { day(parts[3], String($0), parts[1]) }
        }
        add(#"(?<!\p{L})(\p{L}{3,9})\.?\s+(\d{1,2}),?\s+((?:19|20)\d{2})(?!\d)"#) { parts, _ in
            month(parts[1]).flatMap { day(parts[3], String($0), parts[2]) }
        }
        add(#"(?<!\p{L})(today|сегодня)(?!\p{L})"#) { _, today in today }
        add(#"(?<!\p{L})(day before yesterday|позавчера)(?!\p{L})"#) { _, today in try? today.adding(days: -2) }
        add(#"(?<!\p{L})(yesterday|вчера)(?!\p{L})"#) { _, today in try? today.adding(days: -1) }
        add(#"(?<!\p{L})(tomorrow|завтра)(?!\p{L})"#) { _, today in try? today.adding(days: 1) }
        // A candidate that names no real day, such as 31.02.2026 or "12 units 2026", is not a date.
        let reference = try? FinancialDate(year: 2001, month: 1, day: 1)
        return result.filter { candidate in reference.map { candidate.resolve($0) != nil } ?? true }
            .sorted { $0.range.lowerBound < $1.range.lowerBound }
    }

    private static func day(_ year: String, _ month: String, _ day: String) -> FinancialDate? {
        guard let year = Int(year), let month = Int(month), let day = Int(day) else { return nil }
        return try? FinancialDate(year: year, month: month, day: day)
    }

    /// A month name or its start: `nov`, `sept`, `november`, `ноя`, `ноября`. A word that only begins like a month,
    /// such as `market` or `маркера`, is not one.
    private static func month(_ word: String) -> Int? {
        let english = [
            "january", "february", "march", "april", "may", "june", "july", "august", "september", "october",
            "november", "december",
        ]
        let russian = [
            ("январ", 1), ("феврал", 2), ("март", 3), ("апрел", 4), ("июн", 6), ("июл", 7), ("август", 8),
            ("сентябр", 9), ("октябр", 10), ("ноябр", 11), ("декабр", 12),
        ]
        let lowered = word.lowercased()
        guard lowered.count >= 3 else { return nil }
        if ["май", "мая", "мае"].contains(lowered) { return 5 }
        if let index = english.firstIndex(where: { $0.hasPrefix(lowered) }) { return index + 1 }
        return russian.first { stem, _ in
            stem.hasPrefix(lowered) || (lowered.hasPrefix(stem) && lowered.count <= stem.count + 2)
        }?.1
    }

}
