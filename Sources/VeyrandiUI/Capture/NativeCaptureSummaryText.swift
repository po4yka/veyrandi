import Foundation
import SwiftUI
import VeyrandiApplication

/// The summary sentence of the draft review: data spans in the label color, connective words in the secondary
/// color, and one category chip in the tint fill.
struct NativeCaptureSummaryText {
    let summary: NativeCaptureSummary
    let locale: Locale
    let tint: Color
    var hidden = false

    var attributed: AttributedString {
        let text = Localizer(locale: locale)
        guard !summary.entries.isEmpty else {
            var empty = AttributedString(text("No drafts left."))
            empty.foregroundColor = .secondary
            return empty
        }
        var result = connective(countPhrase(text) + ": ")
        let names = summary.entries.map { entry in
            let name = hidden ? String(entry.name.map { $0.isNumber ? "•" : $0 }) : entry.name
            var span = AttributedString(name.isEmpty ? text("No description") : name)
            if let amount = entry.amount {
                span.append(AttributedString(" "))
                var figure = AttributedString(text.money(amount))
                figure.font = .body.monospacedDigit()
                span.append(figure)
            }
            span.foregroundColor = .primary
            return span
        }
        var parts = names
        if summary.remaining > 0 { parts.append(connective(text("\(summary.remaining) more"))) }
        result.append(Self.joined(parts, locale: locale))
        if let category = summary.categoryName {
            let joiner: String
            switch summary.count {
            case 1: joiner = " " + text(key: "capture.summary.in", "in") + " "
            case 2: joiner = ", " + text(key: "capture.summary.both", "both") + " "
            default: joiner = ", " + text(key: "capture.summary.all", "all") + " "
            }
            result.append(connective(joiner))
            var chip = AttributedString("\u{2009}" + category + "\u{2009}")
            chip.foregroundColor = .primary
            chip.backgroundColor = tint.opacity(0.14)
            result.append(chip)
        }
        result.append(connective("."))
        if summary.notUnderstood > 0 {
            result.append(connective(" " + text("\(summary.notUnderstood) not understood.")))
        }
        return result
    }

    /// Up to three items the count is spelled out, so the figures of the sentence are the amounts.
    private func countPhrase(_ text: Localizer) -> String {
        let spelled: [String]
        switch summary.noun {
        case .expense:
            guard summary.count <= 3 else { return text("\(summary.count) expenses") }
            spelled = ["One expense", "Two expenses", "Three expenses"]
        case .income:
            guard summary.count <= 3 else { return text("\(summary.count) incomes") }
            spelled = ["One income", "Two incomes", "Three incomes"]
        case .item:
            guard summary.count <= 3 else { return text("\(summary.count) items") }
            spelled = ["One item", "Two items", "Three items"]
        }
        return text(String.LocalizationValue(spelled[summary.count - 1]))
    }

    private func connective(_ value: String) -> AttributedString {
        var span = AttributedString(value)
        span.foregroundColor = .secondary
        return span
    }

    /// Joins styled spans with the locale's list connectives ("a, b, and c" or "a, b и c").
    static func joined(_ parts: [AttributedString], locale: Locale) -> AttributedString {
        guard parts.count > 1 else { return parts.first ?? AttributedString() }
        let tokens = parts.indices.map { "\u{E000}\($0)\u{E001}" }
        let formatter = ListFormatter()
        formatter.locale = locale
        guard let pattern = formatter.string(from: tokens) else {
            return parts.reduce(into: AttributedString()) { $0.append($1) }
        }
        var result = AttributedString()
        var rest = Substring(pattern)
        for (index, token) in tokens.enumerated() {
            guard let range = rest.range(of: token) else { continue }
            if range.lowerBound > rest.startIndex {
                var glue = AttributedString(String(rest[rest.startIndex..<range.lowerBound]))
                glue.foregroundColor = .secondary
                result.append(glue)
            }
            result.append(parts[index])
            rest = rest[range.upperBound...]
        }
        return result
    }
}
