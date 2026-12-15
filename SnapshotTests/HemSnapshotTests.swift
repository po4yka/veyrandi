import SnapshotTesting
import SwiftUI
import UIKit
import VeyrandiPresentation
@testable import VeyrandiUI
import XCTest

final class HemSnapshotTests: XCTestCase {
    @MainActor
    func testHemStatesLight() { assertStates() }

    @MainActor
    func testHemStatesDark() { assertStates(dark: true) }

    @MainActor
    func testHemStatesIncreasedContrast() { assertStates(increasedContrast: true) }

    @MainActor
    func testHemStatesIncreasedContrastDark() { assertStates(dark: true, increasedContrast: true) }

    @MainActor
    func testHemStatesAccessibility3() { assertStates(textSize: .accessibility3) }

    @MainActor
    func testHemStatesRightToLeft() { assertStates(rightToLeft: true) }

    private static func snapshots(_ assets: [Double], _ liabilities: [Double]) -> [LumenHemSnapshot?] {
        zip(assets, liabilities).map { LumenHemSnapshot(assets: $0 * 1000, liabilities: $1 * 1000) }
    }

    private static let growth = snapshots(
        [21.0, 21.8, 23.1, 22.4, 24.9, 26.2, 27.0, 28.8, 30.1, 31.4, 33.0, 34.6],
        [9.0, 8.8, 8.6, 8.9, 8.2, 8.0, 7.7, 7.5, 7.2, 7.0, 6.8, 6.5])
    private static let slow = snapshots([24.0, 24.1, 24.3, 24.2, 24.4, 24.6], [1.2, 1.2, 1.1, 1.1, 1.0, 1.0])
    private static let negative = snapshots([3.2, 3.4, 3.1, 3.8, 4.1, 4.4], [9.4, 9.1, 8.9, 8.6, 8.2, 7.9])
    private static let crossing = snapshots([2.0, 2.6, 3.4, 4.8, 6.1, 7.5], [5.2, 5.0, 4.9, 4.7, 4.4, 4.1])
    private static let long: [LumenHemSnapshot?] = (0..<60).map { month in
        let step = Double(month)
        return LumenHemSnapshot(assets: 12000 + step * 420 + sin(step / 3) * 900, liabilities: 9000 - step * 95)
    }
    private static var gap: [LumenHemSnapshot?] {
        var values = growth
        values[5] = nil
        return values
    }

    private static var unknown: [LumenHemSnapshot?] {
        var values = growth
        values[4] = LumenHemSnapshot(net: 16700)
        return values
    }

    private struct Case {
        let name: String
        let snapshots: [LumenHemSnapshot?]
        var first = 0
        var selection: Int?
        var hidden = false
    }

    private static let states = [
        Case(name: "Growth", snapshots: growth), Case(name: "Slow growth", snapshots: slow),
        Case(name: "Negative", snapshots: negative), Case(name: "From negative to positive", snapshots: crossing),
        Case(name: "Incomplete month", snapshots: gap), Case(name: "Unknown sides", snapshots: unknown),
        Case(name: "60 months", snapshots: long), Case(name: "3 months", snapshots: growth, first: 9),
        Case(name: "Selection", snapshots: growth, selection: 3),
        Case(name: "Hidden amounts", snapshots: gap, hidden: true),
    ]

    @MainActor
    private func assertStates(
        dark: Bool = false, increasedContrast: Bool = false, textSize: DynamicTypeSize = .large,
        rightToLeft: Bool = false, file: StaticString = #filePath, testName: String = #function, line: UInt = #line
    ) {
        let direction: LayoutDirection = rightToLeft ? .rightToLeft : .leftToRight
        let traits = UITraitCollection { traits in
            traits.displayScale = 3
            traits.userInterfaceStyle = dark ? .dark : .light
            traits.preferredContentSizeCategory = textSize == .large ? .large : .accessibilityExtraLarge
            traits.layoutDirection = rightToLeft ? .rightToLeft : .leftToRight
            traits.accessibilityContrast = increasedContrast ? .high : .normal
        }
        let content = VStack(alignment: .leading, spacing: 12) {
            ForEach(Self.states, id: \.name) { state in
                Text(verbatim: state.name).font(.footnote).foregroundStyle(.secondary)
                LumenHem(
                    snapshots: state.snapshots, first: state.first, selection: .constant(state.selection),
                    hidden: state.hidden, loops: false)
            }
        }
        .frame(width: 335, alignment: .leading)
        .padding(16)
        .background(Lumen.page)
        .environment(\.dynamicTypeSize, textSize)
        .environment(\.layoutDirection, direction)
        .preferredColorScheme(dark ? .dark : .light)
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
