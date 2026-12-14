import Foundation
import SwiftUI
import Testing
import VeyrandiCore
import VeyrandiUI

private func content(
    income: String? = nil, expense: String, largest: [(SummaryChip, String)], locale: Locale = Fixture.english
) throws -> DifferenceCardContent {
    let totals = DifferenceTotals(
        difference: try Fixture.eur("-\(expense)"), income: try income.map { try Fixture.side($0) },
        expense: try Fixture.side(expense),
        largest: try largest.map { DifferenceTotals.Share(chip: $0.0, amount: try Fixture.eur($0.1)) }
    )
    return DifferenceCardContent(summary: try Fixture.summary(.loaded(totals)), locale: locale)
}

@Suite("Difference card largest share")
struct DifferenceLargestTests {
    static let eatingOut = SummaryChip(
        kind: .category(EntityID(), color: .orange), name: "Eating out", glyph: "utensils"
    )
    static let uncategorized = SummaryChip(kind: .uncategorized, name: "Uncategorized")

    @Test("Two tied categories are named without a chip")
    func twoTied() throws {
        let content = try content(
            expense: "800.00", largest: [(Fixture.housing, "400.00"), (Fixture.groceries, "400.00")])
        let expected =
            "You recorded no income and spent €800.00. "
            + "Housing and Groceries share the largest amount, €400.00 each."
        #expect(content.text == expected)
        #expect(content.chip == nil)
        #expect(content.menu.map(\.intent) == [.openDetail, .showAsList, .hideAmounts])
    }

    @Test("Three tied categories are counted without a chip")
    func threeTied() throws {
        let tied = [(Fixture.housing, "200.00"), (Fixture.groceries, "200.00"), (Self.eatingOut, "200.00")]
        let content = try content(income: "3410.00", expense: "600.00", largest: tied)
        #expect(content.text.hasSuffix(" 3 categories share the largest amount, €200.00 each."))
        #expect(content.chip == nil)
    }

    @Test("Uncategorized as the largest share opens the Uncategorized records")
    func uncategorizedLargest() throws {
        let content = try content(income: "3410.00", expense: "1378.22", largest: [(Self.uncategorized, "752.50")])
        #expect(content.text.hasSuffix(" The largest share went to Uncategorized: €752.50."))
        #expect(content.chip == Self.uncategorized)
        #expect(content.menu.map(\.intent) == [.openDetail, .openCategory(nil), .showAsList, .hideAmounts])
        #expect(content.menu.map(\.title) == ["Open Cash flow", "Open Uncategorized", "Show as list", "Hide amounts"])
    }

    @Test("A converted largest share has the estimate mark")
    func estimatedLargest() throws {
        let share = DifferenceTotals.Share(chip: Fixture.housing, amount: try Fixture.eur("752.50"), isEstimated: true)
        let totals = DifferenceTotals(
            difference: try Fixture.eur("-1378.22"), income: nil, expense: try Fixture.side("1378.22"),
            largest: [share])
        let content = DifferenceCardContent(summary: try Fixture.summary(.loaded(totals)), locale: Fixture.english)
        #expect(content.text.hasSuffix(" The largest share went to Housing: \u{2248}\u{00A0}€752.50."))
    }
}
