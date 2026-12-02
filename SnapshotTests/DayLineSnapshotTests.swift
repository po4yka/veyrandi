import SnapshotTesting
import SwiftUI
import UIKit
import VeyrandiApplication
@testable import VeyrandiUI
import XCTest

final class DayLineSnapshotTests: XCTestCase {
    private struct Sample {
        let name: String
        let line: LumenDayLine
        var selection: Int?
        var hidden = false
        var amount: String?
    }

    private static let month: [Double] = [
        22, 0, 35, 18, 0, 64, 12, 41, 9, 0, 27, 55, 0, 16, 38, 0, 71, 24, 13, 0, 46, 31, 8, 59, 0, 0, 0, 0, 0, 0,
    ]
    private static let pay: [Int: Double] = [0: 2400, 14: 1010]
    private static let kinds: [Color] = [
        Color(red: 0.49, green: 0.36, blue: 0.26), Color(red: 0.2, green: 0.55, blue: 0.45),
        Color(red: 0.75, green: 0.42, blue: 0.2), Color(red: 0.38, green: 0.4, blue: 0.72),
    ]

    private static func entries(_ spent: [Double], income: [Int: Double]) -> [LumenDayEntry] {
        spent.indices.map { day in
            LumenDayEntry(
                spent: spent[day], income: income[day] ?? 0, kinds: [(day * 7 + 1) % 4: spent[day]],
                records: spent[day] > 0 || income[day] != nil ? 1 : 0)
        }
    }

    private static func year(_ day: Int) -> Double {
        day * 37 % 11 < 3 ? 0 : Double(8 + day * 53 % 67)
    }

    private static var samples: [Sample] {
        var large = month
        large[11] = 940
        var missing = entries(month, income: pay)
        missing[5].complete = false
        missing[6].complete = false
        let salary = Dictionary(uniqueKeysWithValues: stride(from: 0, to: 365, by: 30).map { ($0, 2400.0) })
        let usual = LumenDayLine(entries: entries(month, income: pay), today: 23)
        return [
            Sample(name: "Usual month", line: usual),
            Sample(
                name: "One large day", line: LumenDayLine(entries: entries(large, income: pay), today: 23),
                amount: "€940"),
            Sample(
                name: "Expense above the income",
                line: LumenDayLine(entries: entries(month.map { $0 * 3 }, income: [9: 900]), today: 23)),
            Sample(
                name: "First days",
                line: LumenDayLine(
                    entries: entries(month.indices.map { $0 < 3 ? month[$0] : 0 }, income: [0: 2400]), today: 2)),
            Sample(
                name: "One year in weeks",
                line: LumenDayLine(entries: entries((0..<365).map(year), income: salary), today: 364, lead: 3)),
            Sample(
                name: "No records",
                line: LumenDayLine(entries: Array(repeating: LumenDayEntry(), count: 30), today: 23)),
            Sample(name: "Selected day", line: usual, selection: 16),
            Sample(name: "Hidden amounts", line: usual, hidden: true),
            Sample(name: "Two days with no rate", line: LumenDayLine(entries: missing, today: 23)),
        ]
    }

    @MainActor
    private var board: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Self.samples, id: \.name) { sample in
                Text(verbatim: sample.name).font(.caption2).foregroundStyle(.secondary)
                LumenDayLineMark(
                    line: sample.line, selection: sample.selection, hidden: sample.hidden, kinds: Self.kinds,
                    amount: sample.amount)
            }
        }
    }

    @MainActor
    func testStatesLight() {
        assertBoardSnapshot()
    }

    @MainActor
    func testStatesDark() {
        assertBoardSnapshot(colorScheme: .dark)
    }

    @MainActor
    func testStatesIncreasedContrast() {
        assertBoardSnapshot(contrast: .high)
    }

    @MainActor
    func testStatesAccessibilityText() {
        assertBoardSnapshot(dynamicTypeSize: .accessibility3)
    }

    @MainActor
    func testStatesRightToLeft() {
        assertBoardSnapshot(layoutDirection: .rightToLeft)
    }

    @MainActor
    private func assertBoardSnapshot(
        colorScheme: ColorScheme = .light, contrast: UIAccessibilityContrast = .normal,
        dynamicTypeSize: DynamicTypeSize = .large, layoutDirection: LayoutDirection = .leftToRight,
        file: StaticString = #filePath, testName: String = #function, line: UInt = #line
    ) {
        let traits = UITraitCollection { traits in
            traits.displayScale = 3
            traits.userInterfaceStyle = colorScheme == .dark ? .dark : .light
            traits.preferredContentSizeCategory = dynamicTypeSize == .large ? .large : .accessibilityExtraLarge
            traits.layoutDirection = layoutDirection == .rightToLeft ? .rightToLeft : .leftToRight
            traits.accessibilityContrast = contrast
        }
        let content =
            board
            .frame(width: 362, alignment: .leading)
            .padding(16)
            .background(Color(uiColor: .systemGroupedBackground))
            .tint(ShellTint.color(for: .slate))
            .environment(\.locale, Locale(identifier: "en_GB"))
            .environment(\.dynamicTypeSize, dynamicTypeSize)
            .environment(\.layoutDirection, layoutDirection)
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
