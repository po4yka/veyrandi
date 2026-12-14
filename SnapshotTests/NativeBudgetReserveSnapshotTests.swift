import SnapshotTesting
import SwiftUI
import UIKit
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation
@testable import VeyrandiUI
import XCTest

final class NativeBudgetReserveSnapshotTests: XCTestCase {
    private typealias Fixture = NativeBudgetPreviewFixture
    private typealias Expense = NativeBudgetPreviewFixture.Expense

    private static let steady: [Expense] = [
        .init(amount: "22.00", month: 9, day: 1), .init(amount: "35.50", month: 9, day: 3),
        .init(amount: "18.20", month: 9, day: 4), .init(amount: "64.00", month: 9, day: 6),
        .init(amount: "41.30", month: 9, day: 8), .init(amount: "27.00", month: 9, day: 11),
        .init(amount: "55.10", month: 9, day: 12), .init(amount: "38.40", month: 9, day: 15),
    ]

    @MainActor func testReserveStatesLight() throws { try assertStates() }
    @MainActor func testReserveStatesDark() throws { try assertStates(dark: true) }
    @MainActor func testReserveStatesIncreasedContrastLight() throws { try assertStates(contrast: true) }
    @MainActor func testReserveStatesIncreasedContrastDark() throws { try assertStates(dark: true, contrast: true) }
    @MainActor func testReserveStatesAccessibilityText() throws { try assertStates(large: true) }

    @MainActor
    private func states() throws -> some View {
        let within = try Fixture.lead(expenses: Self.steady)
        let ahead = try Fixture.lead(expenses: Fixture.aheadOfPace)
        let over = try Fixture.lead(expenses: Fixture.overTheLimit)
        let planned = try Fixture.lead(expenses: Fixture.underTheLimit, planned: ("100.00", .eur))
        let first = try Fixture.pace(limit: "400", expenses: [.init(amount: "22.00", month: 9, day: 1)], today: (9, 1))
        let last = try Fixture.pace(limit: "400", expenses: Self.steady, today: (9, 30))
        return VStack(alignment: .leading, spacing: 28) {
            card("Within the limit, slower than the even pace", within.lead)
            card("Within the limit, ahead of the even pace", ahead.lead)
            card("Over the limit", over.lead)
            mark("A planned payment", planned.lead.pace)
            mark("The first day", first)
            mark("The last day", last)
            mark("Day 8 selected", within.lead.pace, selection: 7)
            mark("Hidden amounts", within.lead.pace).environment(\.amountsHidden, true)
        }
    }

    @MainActor
    private func card(_ title: String, _ lead: NativePlanningLead) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: title).font(.caption).foregroundStyle(.secondary)
            NativeBudgetLeadCard(lead: lead, name: "Food") {
                EmptyView()
            } extra: {
                EmptyView()
            }
        }
    }

    @MainActor
    private func mark(_ title: String, _ pace: NativeBudgetPace, selection: Int? = nil) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: title).font(.caption).foregroundStyle(.secondary)
            NativeBudgetReserve(pace: pace, selection: .constant(selection))
        }
    }

    @MainActor
    private func assertStates(
        dark: Bool = false, contrast: Bool = false, large: Bool = false, file: StaticString = #filePath,
        testName: String = #function, line: UInt = #line
    ) throws {
        let traits = UITraitCollection { traits in
            traits.displayScale = 3
            traits.userInterfaceStyle = dark ? .dark : .light
            traits.preferredContentSizeCategory = large ? .accessibilityExtraLarge : .large
            traits.layoutDirection = .leftToRight
            traits.accessibilityContrast = contrast ? .high : .normal
        }
        let content =
            try states()
            .frame(width: 370, alignment: .leading)
            .padding(16)
            .background(Lumen.page)
            .tint(ShellTint.color(for: .slate))
            .environment(\.lumenReserveStill, true)
            .environment(\.locale, Locale(identifier: "en_GB"))
            .environment(\.dynamicTypeSize, large ? .accessibility3 : .large)
            .environment(\.layoutDirection, .leftToRight)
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
