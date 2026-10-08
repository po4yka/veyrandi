import CoreText
import Foundation
import Testing
import VeyrandiUI

private func october() throws -> DifferencePeriod {
    DifferencePeriod(
        start: try Fixture.day(2026, 10, 1), end: try Fixture.day(2026, 10, 31), calendar: Fixture.calendar,
        timing: .future
    )
}

private func noRecords() throws -> DifferenceSummary.Phase {
    .loaded(DifferenceTotals(difference: try Fixture.eur("0.00"), income: nil, expense: nil))
}

/// Every line start that Core Text chooses at widths from the widest word to 400 pt.
private func lineStarts(_ string: String, font: CTFont) -> Set<Int> {
    let attributes = [NSAttributedString.Key(kCTFontAttributeName as String): font]
    let typesetter = CTTypesetterCreateWithAttributedString(NSAttributedString(string: string, attributes: attributes))
    let width = { (text: String) -> Double in
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes))
        return CTLineGetTypographicBounds(line, nil, nil, nil)
    }
    let widest = string.split(separator: " ").map { width(String($0)) }.max() ?? 0
    let length = (string as NSString).length
    var starts = Set<Int>()
    for lineWidth in stride(from: widest + 1, through: 400, by: 0.5) {
        var index = 0
        while index < length {
            let count = CTTypesetterSuggestLineBreak(typesetter, index, lineWidth)
            guard count > 0 else { break }
            index += count
            if index < length { starts.insert(index) }
        }
    }
    return starts
}

private func expectNoBadBreak(_ string: String, period: String, font: CTFont) {
    let period = (string as NSString).range(of: period)
    for start in lineStarts(string, font: font) {
        let character = (string as NSString).substring(with: NSRange(location: start, length: 1))
        #expect(character != "·" && character != "—", "A line starts with \(character) in \(string)")
        #expect(
            !(start > period.location && start < period.location + period.length),
            "A break inside the period: \(string)"
        )
    }
}

@Suite("Difference card period text")
struct DifferencePeriodTests {
    @Test(
        "The period keeps the system format and never breaks",
        arguments: [
            (Fixture.english, "1\u{202F}\u{2060}–\u{2060}\u{202F}24\u{00A0}Sep"),
            (Fixture.russian, "1\u{2060}—\u{2060}24\u{00A0}сент."),
        ]
    )
    func range(locale: Locale, expected: String) throws {
        let content = DifferenceCardContent(summary: try Fixture.summary(.loading), locale: locale)
        #expect(content.period == expected)
    }

    @Test(
        "A future month shows the month and the year, and the sentence starts with the month",
        arguments: [
            (Fixture.english, "Oct\u{00A0}2026", "October has no records yet."),
            (Fixture.russian, "окт.\u{00A0}2026\u{202F}г.", "Октябрь: операций пока нет."),
        ]
    )
    func future(locale: Locale, period: String, sentence: String) throws {
        let content = DifferenceCardContent(
            summary: try Fixture.summary(noRecords(), period: october()), locale: locale)
        #expect(content.period == period)
        #expect(content.text.hasPrefix(sentence))
    }

    @Test("No caption or sentence breaks inside the period or starts a line with a dot or a dash")
    @MainActor
    func lineBreaks() throws {
        _ = VeyrandiTypography.font(.summary)
        let sentence = CTFontCreateWithName("Geist-SemiBold" as CFString, 22, nil)
        let caption = CTFontCreateUIFontForLanguage(.system, 15, nil) ?? sentence
        for locale in [Fixture.english, Fixture.russian] {
            let phases: [DifferenceSummary.Phase] = [.failed, try noRecords(), .loaded(try Fixture.referenceTotals())]
            for phase in phases {
                for hidden in [false, true] {
                    let content = DifferenceCardContent(
                        summary: try Fixture.summary(phase, hidden: hidden), locale: locale
                    )
                    expectNoBadBreak(content.caption, period: content.period, font: caption)
                    expectNoBadBreak(content.text, period: content.period, font: sentence)
                }
            }
        }
    }
}
