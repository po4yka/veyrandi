import Testing
import VeyrandiUI

@Suite("Difference card in the Values state")
struct DifferenceValuesTests {
    private func content() throws -> DifferenceCardContent {
        DifferenceCardContent(summary: try Fixture.summary(.loaded(Fixture.referenceTotals())), locale: Fixture.english)
    }

    @Test("The text states income and expense, then the largest share with the Housing chip")
    func text() throws {
        let content = try content()
        #expect(content.state == .values)
        #expect(
            content.text == "You earned €3,410.00 and spent €1,378.22. The largest share went to Housing: €752.50."
        )
        #expect(content.chip == Fixture.housing)
        #expect(content.chipTrailing == ":")
    }

    @Test("The hero is the signed Difference, and the caption states the period and in progress")
    func heroAndCaption() throws {
        let content = try content()
        #expect(content.hero == .value(try Fixture.eur("2031.78")))
        #expect(!content.period.isEmpty)
        #expect(content.status == .inProgress)
        #expect(content.caption == "Difference\u{00A0}· \(content.period)\u{00A0}· in progress")
        #expect(content.action == nil)
    }

    @Test("The menu opens the detail and Housing, then shows as list and hides amounts")
    func menu() throws {
        let content = try content()
        #expect(
            content.menu.map(\.intent) == [.openDetail, .openCategory(Fixture.housingID), .showAsList, .hideAmounts])
        #expect(content.menu.map(\.title) == ["Open Cash flow", "Open Housing", "Show as list", "Hide amounts"])
    }

    @Test("VoiceOver reads the Difference, the period, the status, and the text with exact values")
    func accessibilityLabel() throws {
        let content = try content()
        let expected =
            "Difference, +€2,031.78, \(content.period), in progress. "
            + "You earned €3,410.00 and spent €1,378.22. The largest share went to Housing: €752.50."
        #expect(content.accessibilityLabel == expected)
    }
}
