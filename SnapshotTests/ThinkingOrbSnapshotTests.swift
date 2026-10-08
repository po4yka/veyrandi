import SnapshotTesting
import SwiftUI
import UIKit
import VeyrandiUI
import XCTest

final class ThinkingOrbSnapshotTests: XCTestCase {
    @MainActor
    func testOrbsLight() { assertImage(sheet, dark: false) }

    @MainActor
    func testOrbsDark() { assertImage(sheet, dark: true) }

    @MainActor
    func testOrbsIncreasedContrast() { assertImage(sheet, dark: false, increasedContrast: true) }

    @MainActor
    func testOrbStatusEnglish() { assertStatus(locale: "en", dark: false) }

    @MainActor
    func testOrbStatusRussian() { assertStatus(locale: "ru", dark: false) }

    @MainActor
    func testOrbStatusEnglishDark() { assertStatus(locale: "en", dark: true) }

    @MainActor
    func testOrbStatusRussianDark() { assertStatus(locale: "ru", dark: true) }

    @MainActor
    private var sheet: some View {
        VStack(spacing: 8) {
            ForEach(ThinkingOrbState.allCases, id: \.self) { state in
                HStack {
                    Text(state.rawValue.capitalized).font(.body)
                    Spacer()
                    ThinkingOrb(state: state, size: .inline, isActive: false)
                    ThinkingOrb(state: state, size: .regular, isActive: false)
                }
            }
        }
    }

    @MainActor
    private func assertStatus(locale: String, dark: Bool, testName: String = #function, line: UInt = #line) {
        // The caller supplies the status text. This synthetic text lives in the test bundle catalog.
        let label = LocalizedStringResource(
            "Processing the selected records. You can cancel this operation.",
            bundle: .forClass(ThinkingOrbSnapshotTests.self))
        let row = ThinkingOrbStatusRow(state: .searching, label: label, isActive: false) {}
            .environment(\.locale, Locale(identifier: locale))
            .environment(\.dynamicTypeSize, .accessibility3)
        assertImage(row, dark: dark, testName: testName, line: line)
    }

    @MainActor
    private func assertImage(
        _ view: some View, dark: Bool, increasedContrast: Bool = false, testName: String = #function,
        line: UInt = #line
    ) {
        let environment = ProcessInfo.processInfo.environment
        guard let profile = environment["VEYRANDI_SNAPSHOT_PROFILE"],
            profile.range(of: #"^[A-Za-z0-9][A-Za-z0-9._-]*$"#, options: .regularExpression) != nil
        else {
            XCTFail("A validated snapshot profile is required.", line: line)
            return
        }
        let content =
            view
            .frame(width: 335, alignment: .leading)
            .padding(16)
            .background(Color(uiColor: .systemBackground))
            .preferredColorScheme(dark ? .dark : .light)
        let traits = UITraitCollection(mutations: { traits in
            traits.displayScale = 3
            traits.userInterfaceStyle = dark ? .dark : .light
            traits.accessibilityContrast = increasedContrast ? .high : .normal
        })
        let directory = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("Baselines/\(profile)").path
        let record: SnapshotTestingConfiguration.Record =
            environment["VEYRANDI_RECORD_SNAPSHOTS"] == "1" ? .all : .never
        let failure = verifySnapshot(
            of: content,
            as: .image(precision: 1, perceptualPrecision: 1, layout: .sizeThatFits, traits: traits),
            record: record, snapshotDirectory: directory, testName: testName)
        if let failure { XCTFail(failure, line: line) }
    }
}
