import CoreText
import Foundation
import SwiftUI
import Testing
import VeyrandiCore

@testable import VeyrandiUI

/// Defects found in the review of 2026-10-07.
@Suite("Difference card regressions")
struct DifferenceRegressionTests {
    private func content(chip: SummaryChip, locale: Locale) throws -> DifferenceCardContent {
        let totals = DifferenceTotals(
            difference: try Fixture.eur("2031.78"), income: try Fixture.side("3410.00"),
            expense: try Fixture.side("1378.22"),
            largest: [DifferenceTotals.Share(chip: chip, amount: try Fixture.eur("752.50"))]
        )
        return DifferenceCardContent(summary: try Fixture.summary(.loaded(totals)), locale: locale)
    }

    @Test("The trailing punctuation follows the chip, not a template word with the same text")
    func trailingAfterTheChip() throws {
        let chip = SummaryChip(kind: .category(EntityID(), color: .brown), name: "всего", glyph: "tag")
        #expect(try content(chip: chip, locale: Fixture.russian).chipTrailing == ":")
    }

    @Test("A name that ends with dots keeps them")
    func namesKeepTheirDots() throws {
        let chip = SummaryChip(kind: .category(EntityID(), color: .brown), name: "Misc...", glyph: "tag")
        let content = try content(chip: chip, locale: Fixture.english)
        #expect(content.menu.map(\.title).contains("Open Misc..."))
        #expect(content.accessibilityLabel.hasSuffix("went to Misc... €752.50."))
    }

    @Test("Without expense there is no largest-share sentence")
    func noLargestWithoutExpense() throws {
        let totals = DifferenceTotals(
            difference: try Fixture.eur("3410.00"), income: try Fixture.side("3410.00"), expense: nil,
            largest: [DifferenceTotals.Share(chip: Fixture.housing, amount: try Fixture.eur("752.50"))]
        )
        let content = DifferenceCardContent(summary: try Fixture.summary(.loaded(totals)), locale: Fixture.english)
        #expect(content.text == "You earned €3,410.00 and recorded no expense.")
        #expect(content.chip == nil)
    }

    @Test(
        "A capsule name breaks before the chip and never inside it",
        arguments: ["Food/Drinks", "Travel – Europe", "餐饮娱乐", "Household, utilities"]
    )
    func capsuleNameDoesNotBreak(name: String) {
        let font =
            CTFontCreateUIFontForLanguage(.system, 19, nil) ?? CTFontCreateWithName("Helvetica" as CFString, 19, nil)
        let attributes = [NSAttributedString.Key(kCTFontAttributeName as String): font]
        let width = { (text: String) -> Double in
            CTLineGetTypographicBounds(
                CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: attributes)), nil, nil,
                nil)
        }
        let lead = "went to "
        let chip = SummaryChip.capsuleName(name) + ":"
        let typesetter = CTTypesetterCreateWithAttributedString(
            NSAttributedString(string: lead + chip, attributes: attributes))
        let lineWidth = max(width(chip) + 1, width(lead + chip) - 1)
        #expect(CTTypesetterSuggestLineBreak(typesetter, 0, lineWidth) == (lead as NSString).length)
    }

    @Test("The motion identity changes with the sign, the currency, and the state, not with the value")
    func motionIdentity() throws {
        let values = try content(chip: Fixture.housing, locale: Fixture.english)
        let estimateTotals = try Fixture.referenceTotals(expense: Fixture.side("1378.22", estimated: true))
        let estimate = DifferenceCardContent(
            summary: try Fixture.summary(.loaded(estimateTotals)), locale: Fixture.english)
        let otherValue = DifferenceCardContent(
            summary: try Fixture.summary(
                .loaded(
                    DifferenceTotals(
                        difference: try Fixture.eur("2081.78"), income: try Fixture.side("3460.00"),
                        expense: try Fixture.side("1378.22"),
                        largest: [DifferenceTotals.Share(chip: Fixture.housing, amount: try Fixture.eur("752.50"))]))),
            locale: Fixture.english)
        let negative = DifferenceCardContent(
            summary: try Fixture.summary(
                .loaded(
                    DifferenceTotals(
                        difference: try Fixture.eur("-412.33"), income: try Fixture.side("965.89"),
                        expense: try Fixture.side("1378.22"),
                        largest: [DifferenceTotals.Share(chip: Fixture.housing, amount: try Fixture.eur("752.50"))]))),
            locale: Fixture.english)
        #expect(values.motionIdentity == otherValue.motionIdentity)
        #expect(values.motionIdentity != estimate.motionIdentity)
        #expect(values.motionIdentity != negative.motionIdentity)
    }
}
