import Foundation
import SwiftUI
import VeyrandiApplication
import VeyrandiPresentation

struct NativeCaptureSummaryText {
    let summary: NativeCaptureSummary
    let locale: Locale
    let tint: Color
    var hidden = false

    var attributed: AttributedString {
        let text = Localizer(locale: locale)
        guard !summary.entries.isEmpty else {
            let drafts = summary.count
            if drafts == 0 && summary.notUnderstood == 0 { return connective(text("No drafts left.")) }
            var result = drafts > 0 ? text(key: "sentence.ended", "\(countPhrase(text)).") : ""
            if summary.notUnderstood > 0 {
                if !result.isEmpty { result += " " }
                result += text("\(summary.notUnderstood) not understood.")
            }
            return connective(result)
        }
        let figureFont = Font.allo(.body).monospacedDigit()
        let names = summary.entries.map { entry in
            let name = hidden ? String(entry.name.map { $0.isNumber ? "•" : $0 }) : entry.name
            var span = AttributedString(name.isEmpty ? text("No description") : name)
            if let amount = entry.amount {
                span.append(AttributedString(" "))
                var figure = AttributedString(text.money(amount))
                figure.font = figureFont
                span.append(figure)
            }
            span.foregroundColor = .primary
            return span
        }
        var parts = names
        if summary.remaining > 0 { parts.append(connective(text("\(summary.remaining) more"))) }
        var result = sentence(text, list: Self.joined(parts, locale: locale))
        if summary.notUnderstood > 0 {
            result.append(connective(" " + text("\(summary.notUnderstood) not understood.")))
        }
        return result
    }

    private func sentence(_ text: Localizer, list: AttributedString) -> AttributedString {
        let count = "\u{E000}0\u{E001}", items = "\u{E000}1\u{E001}", place = "\u{E000}2\u{E001}"
        var parts = [connective(countPhrase(text)), list]
        guard !hidden, let category = summary.categoryName else {
            return Self.filled(text(key: "capture.summary.sentence.plain", "\(count): \(items)."), parts)
        }
        var chip = AttributedString("\u{2009}" + category + "\u{2009}")
        chip.foregroundColor = .primary
        chip.backgroundColor = tint.opacity(0.14)
        parts.append(chip)
        let pattern =
            switch summary.count {
            case 1: text(key: "capture.summary.sentence.one", "\(count): \(items) in \(place).")
            case 2: text(key: "capture.summary.sentence.two", "\(count): \(items), both \(place).")
            default: text(key: "capture.summary.sentence.all", "\(count): \(items), all \(place).")
            }
        return Self.filled(pattern, parts)
    }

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
        span.foregroundColor = Color("ShellSecondaryLabel", bundle: .presentation)
        return span
    }

    static func joined(_ parts: [AttributedString], locale: Locale) -> AttributedString {
        guard parts.count > 1 else { return parts.first ?? AttributedString() }
        let tokens = parts.indices.map { "\u{E000}\($0)\u{E001}" }
        let formatter = ListFormatter()
        formatter.locale = locale
        guard let pattern = formatter.string(from: tokens) else {
            return parts.reduce(into: AttributedString()) { $0.append($1) }
        }
        return filled(pattern, parts)
    }

    static func filled(_ pattern: String, _ parts: [AttributedString]) -> AttributedString {
        var result = AttributedString()
        var rest = Substring(pattern)
        while let start = rest.firstIndex(of: "\u{E000}"), let end = rest[start...].firstIndex(of: "\u{E001}"),
            let index = Int(rest[rest.index(after: start)..<end]), parts.indices.contains(index)
        {
            result.append(glue(rest[..<start]))
            result.append(parts[index])
            rest = rest[rest.index(after: end)...]
        }
        result.append(glue(rest))
        return result
    }

    private static func glue(_ value: Substring) -> AttributedString {
        var span = AttributedString(String(value))
        span.foregroundColor = Color("ShellSecondaryLabel", bundle: .presentation)
        return span
    }
}
