import Foundation
import Testing
import VeyrandiUI

private let hiddenMenu: [DifferenceCardIntent] = [.openDetail, .showAmounts]
/// Every amount, the sign, and the chip name of the reference fixture.
private let revealing = ["€", "3,410", "1,378", "2,031", "752", "+", "\u{2212}", "Housing"]

private func hidden(_ phase: DifferenceSummary.Phase) throws -> DifferenceCardContent {
    DifferenceCardContent(summary: try Fixture.summary(phase, hidden: true), locale: Fixture.english)
}

private func expectNothingRevealed(_ content: DifferenceCardContent) {
    let strings = [content.text, content.accessibilityLabel] + content.menu.map(\.title)
    for string in strings {
        for fragment in revealing { #expect(!string.contains(fragment), "\(fragment) in \(string)") }
    }
}

@Suite("Difference card hidden mode")
struct DifferenceHiddenTests {
    @Test("Values show the hidden figure and the Hidden form, with Open Cash flow and Show amounts only")
    func values() throws {
        let content = try hidden(.loaded(Fixture.referenceTotals()))
        #expect(content.hero == .hidden(Fixture.euro))
        #expect(content.text == "Cash flow for \(content.period). Amounts are hidden.")
        #expect(content.chip == nil)
        #expect(content.menu.map(\.intent) == hiddenMenu)
        #expect(content.menu.map(\.title) == ["Open Cash flow", "Show amounts"])
        #expect(content.accessibilityLabel == "Difference, \(content.period), in progress. \(content.text)")
        expectNothingRevealed(content)
    }

    @Test("Estimate keeps its caption word and drops Conversion basis")
    func estimate() throws {
        let content = try hidden(.loaded(Fixture.referenceTotals(expense: Fixture.side("1378.22", estimated: true))))
        #expect(content.hero == .hidden(Fixture.euro))
        #expect(content.caption == "Difference\u{00A0}· \(content.period)\u{00A0}· Estimate")
        #expect(content.menu.map(\.intent) == hiddenMenu)
        expectNothingRevealed(content)
    }

    @Test("Incomplete keeps its word and Add rate and uses the Hidden form")
    func incomplete() throws {
        let missing = DifferenceTotals.MissingRates(side: .expense, recordCount: 1, currencyCodes: ["GEL"])
        let totals = DifferenceTotals(
            difference: try Fixture.eur("2031.78"), income: try Fixture.side("3410.00"), expense: nil,
            missingRates: missing
        )
        let content = try hidden(.loaded(totals))
        #expect(content.hero == .word("Incomplete"))
        #expect(content.text == "Cash flow for \(content.period). Amounts are hidden.")
        #expect(content.action?.intent == .addRate)
        #expect(content.menu.map(\.intent) == hiddenMenu)
        #expect(content.accessibilityLabel == "Difference, Incomplete, \(content.period), in progress. \(content.text)")
        expectNothingRevealed(content)
    }

    @Test(
        "States without an amount keep their hero, text, and action",
        arguments: [DifferenceCardContent.State.empty, .error, .loading]
    )
    func statesWithoutAmount(state: DifferenceCardContent.State) throws {
        let phase: DifferenceSummary.Phase =
            switch state {
            case .error: .failed
            case .loading: .loading
            default: .loaded(DifferenceTotals(difference: try Fixture.eur("0.00"), income: nil, expense: nil))
            }
        let visible = DifferenceCardContent(summary: try Fixture.summary(phase), locale: Fixture.english)
        let content = try hidden(phase)
        #expect(content.state == state)
        #expect(content.hero == visible.hero)
        #expect(content.text == visible.text)
        #expect(content.action == visible.action)
        #expect(content.menu.map(\.intent) == hiddenMenu)
    }
}
