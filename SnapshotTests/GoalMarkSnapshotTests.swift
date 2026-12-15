import SnapshotTesting
import SwiftUI
import UIKit
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation
@testable import VeyrandiUI
import XCTest

final class GoalMarkSnapshotTests: XCTestCase {
    private struct Look {
        var width: CGFloat
        var colorScheme = ColorScheme.light
        var increasedContrast = false
        var dynamicTypeSize = DynamicTypeSize.large
        var direction = LayoutDirection.leftToRight
        var palette = NativePalette.slate
    }

    private static let tile = Look(width: 141)
    private static let lead = Look(width: 343)

    @MainActor private var tiles: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach([0.08, 0.55, 0.99, 1, 1.12], id: \.self) { LumenTileGoal(fraction: $0) }
            LumenTileGoal(fraction: nil)
        }
    }

    @MainActor private func leads() throws -> some View {
        let below = try ExactDecimal("92")
        let full = try ExactDecimal("100")
        return VStack(spacing: 16) {
            NativeGoalLead(name: "Trip", percent: below)
            NativeGoalLead(name: "Trip", percent: full)
            NativeGoalLead(name: "Trip", percent: below).environment(\.amountsHidden, true)
        }
    }

    @MainActor func testGoalTileLight() {
        assertMarkSnapshot(tiles, Self.tile)
    }

    @MainActor func testGoalTileDark() {
        var look = Self.tile
        look.colorScheme = .dark
        assertMarkSnapshot(tiles, look)
    }

    @MainActor func testGoalTileIncreasedContrast() {
        var look = Self.tile
        look.increasedContrast = true
        assertMarkSnapshot(tiles, look)
    }

    @MainActor func testGoalTileAccessibility3() {
        var look = Self.tile
        look.dynamicTypeSize = .accessibility3
        assertMarkSnapshot(tiles, look)
    }

    @MainActor func testGoalTileRightToLeft() {
        var look = Self.tile
        look.direction = .rightToLeft
        assertMarkSnapshot(tiles, look)
    }

    @MainActor func testGoalTileSage() {
        var look = Self.tile
        look.palette = .sage
        assertMarkSnapshot(tiles, look)
    }

    @MainActor func testGoalLeadLight() throws {
        assertMarkSnapshot(try leads(), Self.lead)
    }

    @MainActor func testGoalLeadDark() throws {
        var look = Self.lead
        look.colorScheme = .dark
        assertMarkSnapshot(try leads(), look)
    }

    @MainActor func testGoalLeadIncreasedContrast() throws {
        var look = Self.lead
        look.increasedContrast = true
        assertMarkSnapshot(try leads(), look)
    }

    @MainActor func testGoalLeadAccessibility3() throws {
        var look = Self.lead
        look.dynamicTypeSize = .accessibility3
        assertMarkSnapshot(try leads(), look)
    }

    @MainActor func testGoalLeadRightToLeft() throws {
        var look = Self.lead
        look.direction = .rightToLeft
        assertMarkSnapshot(try leads(), look)
    }

    @MainActor
    private func assertMarkSnapshot(
        _ view: some View, _ look: Look, file: StaticString = #filePath, testName: String = #function,
        line: UInt = #line
    ) {
        let dark = look.colorScheme == .dark
        let large = look.dynamicTypeSize == .large
        let rightToLeft = look.direction == .rightToLeft
        let traits = UITraitCollection { traits in
            traits.displayScale = 3
            traits.userInterfaceStyle = dark ? .dark : .light
            traits.preferredContentSizeCategory = large ? .large : .accessibilityExtraLarge
            traits.layoutDirection = rightToLeft ? .rightToLeft : .leftToRight
            traits.accessibilityContrast = look.increasedContrast ? .high : .normal
        }
        let content =
            view
            .frame(width: look.width, alignment: .leading)
            .padding(16)
            .background(Color(uiColor: .systemGroupedBackground))
            .tint(ShellTint.color(for: look.palette))
            .environment(\.nativePalette, look.palette)
            .environment(\.locale, Locale(identifier: "en_GB"))
            .environment(\.dynamicTypeSize, look.dynamicTypeSize)
            .environment(\.layoutDirection, look.direction)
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
