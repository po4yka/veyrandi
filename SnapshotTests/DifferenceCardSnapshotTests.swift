import SnapshotTesting
import SwiftUI
import UIKit
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiUI
import XCTest

final class DifferenceCardSnapshotTests: XCTestCase {
    private static let english = Locale(identifier: "en_GB")
    private static let russian = Locale(identifier: "ru_RU")
    private static let housingColor = Color(red: 0.49, green: 0.36, blue: 0.26)

    private enum Look {
        case light, dark, rightToLeft, increasedContrast, reduceTransparency
    }

    private func eur(_ amount: String) throws -> Money { try Money(amount, currency: .eur) }

    private func summary(_ phase: DifferenceSummary.Phase, hidden: Bool = false) throws -> DifferenceSummary {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let start = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 9, day: 1)))
        let end = try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 9, day: 24)))
        let period = DifferencePeriod(start: start, end: end, calendar: calendar, timing: .inProgress)
        return DifferenceSummary(period: period, currency: .eur, isHidden: hidden, phase: phase)
    }

    private func totals(
        chip: SummaryChip? = nil, estimated: Bool = false, missing: DifferenceTotals.MissingRates? = nil
    ) throws -> DifferenceTotals {
        let housing =
            chip ?? SummaryChip(kind: .category(EntityID(), color: Self.housingColor), name: "Housing", glyph: "house")
        return DifferenceTotals(
            difference: try eur("2031.78"), income: .init(amount: try eur("3410.00")),
            expense: missing == nil ? .init(amount: try eur("1378.22"), isEstimated: estimated) : nil,
            largest: missing == nil ? [.init(chip: housing, amount: try eur("752.50"))] : [], missingRates: missing
        )
    }

    @MainActor
    private func card(_ summary: DifferenceSummary, surface: DifferenceCardSurface = .lead) -> DifferenceCard {
        DifferenceCard(summary: summary, surface: surface) { _ in }
    }

    @MainActor
    func testCardValuesEnglish() throws {
        assertCardSnapshot(card(try summary(.loaded(totals()))))
    }

    @MainActor
    func testCardValuesRussian() throws {
        assertCardSnapshot(card(try summary(.loaded(totals()))), locale: Self.russian)
    }

    @MainActor
    func testCardLongNameNarrow() throws {
        let long = SummaryChip(
            kind: .category(EntityID(), color: Self.housingColor), name: "Household, utilities and home insurance",
            glyph: "house")
        assertCardSnapshot(card(try summary(.loaded(totals(chip: long)))), width: 335)
    }

    @MainActor
    func testCardLongNameWide() throws {
        let long = SummaryChip(
            kind: .category(EntityID(), color: Self.housingColor), name: "Household, utilities and home insurance",
            glyph: "house")
        assertCardSnapshot(card(try summary(.loaded(totals(chip: long)))), width: 400)
    }

    @MainActor
    func testCardAccessibility3() throws {
        assertCardSnapshot(card(try summary(.loaded(totals()))), dynamicTypeSize: .accessibility3)
    }

    @MainActor
    func testCardEstimate() throws {
        assertCardSnapshot(card(try summary(.loaded(totals(estimated: true)))))
    }

    @MainActor
    func testCardIncomplete() throws {
        let missing = DifferenceTotals.MissingRates(side: .expense, recordCount: 1, currencyCodes: ["GEL"])
        assertCardSnapshot(card(try summary(.loaded(totals(missing: missing)))))
    }

    @MainActor
    func testCardError() throws {
        assertCardSnapshot(card(try summary(.failed)))
    }

    @MainActor
    func testCardHidden() throws {
        assertCardSnapshot(card(try summary(.loaded(totals()), hidden: true)))
    }

    @MainActor
    func testCardPageDark() throws {
        assertCardSnapshot(card(try summary(.loaded(totals())), surface: .page), width: 343, look: .dark)
    }

    @MainActor
    func testCardUncategorized() throws {
        let uncategorized = SummaryChip(kind: .uncategorized, name: "Uncategorized")
        assertCardSnapshot(card(try summary(.loaded(totals(chip: uncategorized)))))
    }

    @MainActor
    func testSentenceAccountChip() {
        let account = SummaryChip(kind: .account, name: "Main card")
        assertCardSnapshot(SummarySentence(chip: account, trailing: ".") { chip in Text("Paid from \(chip).") })
    }

    @MainActor
    func testCardValuesDark() throws {
        assertCardSnapshot(card(try summary(.loaded(totals()))), look: .dark)
    }

    @MainActor
    func testSentenceChipLarge() {
        let housing = SummaryChip(
            kind: .category(EntityID(), color: Self.housingColor), name: "Housing", glyph: "house")
        assertCardSnapshot(SummarySentence(chip: housing) { $0 }, dynamicTypeSize: .accessibility3)
    }

    @MainActor
    func testSentenceRightToLeft() {
        let housing = SummaryChip(kind: .category(EntityID(), color: Self.housingColor), name: "السكن", glyph: "house")
        let amount = Text(verbatim: "752,50\u{00A0}€").foregroundStyle(Color.primary)
        assertCardSnapshot(
            SummarySentence(chip: housing, trailing: ":") { chip in
                Text("\(Text(verbatim: "أكبر حصة ذهبت إلى")) \(chip): \(amount).")
            }, look: .rightToLeft)
    }

    @MainActor
    func testSentenceIncreaseContrast() {
        let housing = SummaryChip(
            kind: .category(EntityID(), color: Self.housingColor), name: "Housing", glyph: "house")
        let amount = Text(verbatim: "€752.50").foregroundStyle(Color.primary)
        assertCardSnapshot(
            SummarySentence(chip: housing, trailing: ":") { chip in
                Text("\(Text(verbatim: "The largest share went to")) \(chip): \(amount).")
            }, look: .increasedContrast)
    }

    @MainActor
    func testSentenceReduceTransparency() {
        let housing = SummaryChip(
            kind: .category(EntityID(), color: Self.housingColor), name: "Housing", glyph: "house")
        let account = SummaryChip(kind: .account, name: "Main card")
        let amount = Text(verbatim: "€752.50").foregroundStyle(Color.primary)
        assertCardSnapshot(
            VStack(alignment: .leading, spacing: 12) {
                SummarySentence(chip: housing, trailing: ":") { chip in
                    Text("\(Text(verbatim: "The largest share went to")) \(chip): \(amount).")
                }
                SummarySentence(chip: account, trailing: ".") { chip in Text("Paid from \(chip).") }
            }, look: .reduceTransparency)
    }

    @MainActor
    func testSentenceCastMiddle() {
        func entry(_ name: String, _ glyph: String, _ color: Color, _ amount: String) -> ChipEntry {
            let chip = SummaryChip(kind: .category(EntityID(), color: color), name: name, glyph: glyph)
            let money = Text(verbatim: amount).foregroundStyle(Color.primary)
            return ChipEntry(chip: chip, trailing: ":") { chip in
                Text("\(Text(verbatim: "The largest share went to")) \(chip): \(money).")
            }
        }
        let groceries = Color(red: 0.2, green: 0.45, blue: 0.3)
        assertCardSnapshot(
            ChipCastPair(
                progress: 0.5, leaving: entry("Housing", "house", Self.housingColor, "€752.50"),
                arriving: entry("Groceries", "shopping-basket", groceries, "€310.00"), size: .lead))
    }

    @MainActor
    func testHeroOverflowAccessibility3() throws {
        assertCardSnapshot(HeroFigure(.amount(try eur("9876543.21"))), dynamicTypeSize: .accessibility3)
    }

    @MainActor
    private func assertCardSnapshot(
        _ view: some View, width: CGFloat = 335, look: Look = .light, locale: Locale = english,
        dynamicTypeSize: DynamicTypeSize = .large, file: StaticString = #filePath, testName: String = #function,
        line: UInt = #line
    ) {
        let colorScheme: ColorScheme = look == .dark ? .dark : .light
        let layoutDirection: LayoutDirection = look == .rightToLeft ? .rightToLeft : .leftToRight
        let style: UIUserInterfaceStyle = colorScheme == .dark ? .dark : .light
        let category: UIContentSizeCategory = dynamicTypeSize == .large ? .large : .accessibilityExtraLarge
        let traits = UITraitCollection { traits in
            traits.displayScale = 3
            traits.userInterfaceStyle = style
            traits.preferredContentSizeCategory = category
            traits.layoutDirection = layoutDirection == .rightToLeft ? .rightToLeft : .leftToRight
            traits.accessibilityContrast = look == .increasedContrast ? .high : .normal
        }
        let content =
            view
            .frame(width: width, alignment: .leading)
            .padding(16)
            .background(Color(uiColor: .systemGroupedBackground))
            .tint(ShellTint.color(for: .slate))
            .environment(\.locale, locale)
            .environment(\.timeZone, .gmt)
            .environment(\.dynamicTypeSize, dynamicTypeSize)
            .environment(\.layoutDirection, layoutDirection)
            .environment(\._accessibilityReduceTransparency, look == .reduceTransparency)
            .preferredColorScheme(colorScheme)
            .transaction { transaction in
                transaction.animation = nil
                transaction.disablesAnimations = true
            }
        verifyReviewedSnapshot(
            of: content,
            as: .image(
                precision: 1,
                perceptualPrecision: reviewedPerceptualPrecision, layout: .sizeThatFits, traits: traits),
            file: file, testName: testName, line: line)
    }
}
