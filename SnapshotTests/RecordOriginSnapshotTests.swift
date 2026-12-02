import SnapshotTesting
import SwiftUI
import UIKit
import VeyrandiCore
@testable import VeyrandiUI
import XCTest

final class RecordOriginSnapshotTests: XCTestCase {
    private struct Look {
        var agent = "Laptop agent"
        var colorScheme = ColorScheme.light
        var dynamicTypeSize = DynamicTypeSize.large
        var locale = "en_GB"
    }

    private static let longName = "Statement import agent on the home Mac, the second grant"

    @MainActor func testRecordOriginLight() throws {
        try assertOriginSnapshot(Look())
    }

    @MainActor func testRecordOriginDark() throws {
        try assertOriginSnapshot(Look(colorScheme: .dark))
    }

    @MainActor func testRecordOriginRussian() throws {
        try assertOriginSnapshot(Look(locale: "ru_RU"))
    }

    @MainActor func testRecordOriginLongName() throws {
        try assertOriginSnapshot(Look(agent: Self.longName))
    }

    @MainActor func testRecordOriginAccessibility3() throws {
        try assertOriginSnapshot(Look(agent: Self.longName, dynamicTypeSize: .accessibility3))
    }

    @MainActor
    private func assertOriginSnapshot(
        _ look: Look, file: StaticString = #filePath, testName: String = #function, line: UInt = #line
    ) throws {
        let large = look.dynamicTypeSize == .large
        let traits = UITraitCollection { traits in
            traits.displayScale = 3
            traits.userInterfaceStyle = look.colorScheme == .dark ? .dark : .light
            traits.preferredContentSizeCategory = large ? .large : .accessibilityExtraLarge
        }
        let origin = try LedgerEventOrigin(agent: look.agent)
        let content = List {
            Section { NativeRecordOriginRow(origin: origin) }
        }
        .frame(width: 375, height: large ? 160 : 420)
        .environment(\.locale, Locale(identifier: look.locale))
        .environment(\.dynamicTypeSize, look.dynamicTypeSize)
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
