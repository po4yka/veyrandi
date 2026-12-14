import SnapshotTesting
import SwiftUI
import UIKit
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiUI
import XCTest

final class LumenSpectrumSnapshotTests: XCTestCase {
    private static let sample: [Double?] = [752.5, 310.2, 188.4, 96.1, 83.77]
    private static let names = ["Housing", "Groceries", "Eating out", "Transport", "Other"]

    private struct Look {
        var colorScheme = ColorScheme.light
        var contrast = UIAccessibilityContrast.normal
        var dynamicTypeSize = DynamicTypeSize.large
    }

    @MainActor
    private func spectrum(_ amounts: [Double?], hidden: Bool = false) -> some View {
        let colors = [
            OverviewColors.category(CategoryColor.housing), OverviewColors.category(CategoryColor.groceries),
            OverviewColors.category(CategoryColor.eating), OverviewColors.category(CategoryColor.transport),
            OverviewColors(palette: .slate).neutral,
        ]
        let known = amounts.allSatisfy { ($0 ?? -1) >= 0 }
        let percents = LumenHeroThreads.split(amounts.map { $0 ?? 0 }, into: 100)
        let parts = amounts.enumerated().map { index, amount in
            let text = amount.map { String(format: "%.2f €", abs($0)) } ?? "Unavailable"
            let label = (amount ?? 0) < 0 ? "−" + text : text
            return LumenSpectrumPart(
                key: index, name: Self.names[index], amount: (label, label),
                percent: known ? "\(percents[index]) %" : nil, weight: amount ?? 0, color: colors[index])
        }
        return LumenSpectrum(
            parts: parts, state: LumenSpectrumShares.state(hidden: hidden, amounts: amounts, percents: true)
        ) { _ in }
    }

    @MainActor
    func testSpectrumLight() {
        assertSpectrumSnapshot(spectrum(Self.sample))
    }

    @MainActor
    func testSpectrumDark() {
        assertSpectrumSnapshot(spectrum(Self.sample), look: Look(colorScheme: .dark))
    }

    @MainActor
    func testSpectrumIncreasedContrast() {
        assertSpectrumSnapshot(spectrum(Self.sample), look: Look(contrast: .high))
    }

    @MainActor
    func testSpectrumIncreasedContrastDark() {
        assertSpectrumSnapshot(spectrum(Self.sample), look: Look(colorScheme: .dark, contrast: .high))
    }

    @MainActor
    func testSpectrumAccessibility3() {
        assertSpectrumSnapshot(spectrum(Self.sample), look: Look(dynamicTypeSize: .accessibility3))
    }

    @MainActor
    func testSpectrumOneCategory() {
        assertSpectrumSnapshot(spectrum([1430.97]))
    }

    @MainActor
    func testSpectrumDominantCategory() {
        assertSpectrumSnapshot(spectrum([1202, 96, 60, 40, 32.97]))
    }

    @MainActor
    func testSpectrumSmallTail() {
        assertSpectrumSnapshot(spectrum([860, 420, 120, 22, 8.97]))
    }

    @MainActor
    func testSpectrumHidden() {
        assertSpectrumSnapshot(spectrum(Self.sample, hidden: true))
    }

    @MainActor
    func testSpectrumHiddenDark() {
        assertSpectrumSnapshot(spectrum(Self.sample, hidden: true), look: Look(colorScheme: .dark))
    }

    @MainActor
    func testSpectrumHiddenAccessibility3() {
        assertSpectrumSnapshot(spectrum(Self.sample, hidden: true), look: Look(dynamicTypeSize: .accessibility3))
    }

    @MainActor
    func testSpectrumIncomplete() {
        assertSpectrumSnapshot(spectrum([752.5, 310.2, nil, 96.1, 83.77]))
    }

    @MainActor
    func testSpectrumNegativeCategory() {
        assertSpectrumSnapshot(spectrum([752.5, 310.2, 188.4, 96.1, -40]))
    }

    @MainActor
    func testSpectrumEmpty() {
        assertSpectrumSnapshot(spectrum([]))
    }

    @MainActor
    private func assertSpectrumSnapshot(
        _ view: some View, look: Look = Look(), file: StaticString = #filePath, testName: String = #function,
        line: UInt = #line
    ) {
        let style: UIUserInterfaceStyle = look.colorScheme == .dark ? .dark : .light
        let category: UIContentSizeCategory =
            look.dynamicTypeSize == .large ? .large : .accessibilityExtraLarge
        let traits = UITraitCollection { traits in
            traits.displayScale = 3
            traits.userInterfaceStyle = style
            traits.preferredContentSizeCategory = category
            traits.layoutDirection = .leftToRight
            traits.accessibilityContrast = look.contrast
        }
        let content =
            view
            .frame(width: 350, alignment: .leading)
            .padding(16)
            .background(Color(uiColor: .systemGroupedBackground))
            .tint(ShellTint.color(for: .slate))
            .environment(\.locale, Locale(identifier: "en_GB"))
            .environment(\.timeZone, .gmt)
            .environment(\.dynamicTypeSize, look.dynamicTypeSize)
            .environment(\.layoutDirection, .leftToRight)
            .preferredColorScheme(look.colorScheme)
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
