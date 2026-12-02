import SnapshotTesting
import SwiftUI
import UIKit
import XCTest

@testable import VeyrandiUI

final class ThinkingOrbSequenceSnapshotTests: XCTestCase {
    @MainActor
    func testOrbSequencesLight() { assertSequence(dark: false) }

    @MainActor
    func testOrbSequencesDark() { assertSequence(dark: true) }

    @MainActor
    func testOrbSequencesIncreasedContrastLight() { assertSequence(dark: false, increasedContrast: true) }

    @MainActor
    func testOrbSequencesIncreasedContrastDark() { assertSequence(dark: true, increasedContrast: true) }

    @MainActor
    private var sheet: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(verbatim: "Processing indicator sequences").font(.headline)
            Text(verbatim: "Six elapsed-time samples per pattern. Drawings retain their native 20 and 64 pt sizes.")
                .font(.caption)
            ForEach(ThinkingOrbState.allCases, id: \.self) { state in
                HStack(spacing: 8) {
                    Text(verbatim: state.rawValue.capitalized)
                        .font(.subheadline).frame(width: 92, alignment: .leading)
                    ForEach(0..<6) { index in self.phase(state: state, index: index) }
                }
            }
        }
        .environment(\.locale, Locale(identifier: "en_US_POSIX"))
        .environment(\.dynamicTypeSize, .large)
    }

    @MainActor
    private func phase(state: ThinkingOrbState, index: Int) -> some View {
        VStack(spacing: 2) {
            HStack(alignment: .center, spacing: 4) {
                drawing(state: state, size: .inline, index: index)
                drawing(state: state, size: .regular, index: index)
            }
            Text(verbatim: String(format: "20 pt: %.2f s", times(state, size: .inline)[index]))
            Text(verbatim: String(format: "64 pt: %.2f s", times(state, size: .regular)[index]))
        }
        .font(.caption2.monospacedDigit())
        .frame(width: 96)
    }

    @MainActor
    private func drawing(state: ThinkingOrbState, size: ThinkingOrbSize, index: Int) -> some View {
        OrbDrawing(
            frame: OrbGeometry.frame(state: state, size: size, time: times(state, size: size)[index]), size: size
        )
        .frame(width: size.points, height: size.points)
    }

    private func times(_ state: ThinkingOrbState, size: ThinkingOrbSize) -> [Double] {
        switch state {
        case .working: [0, 0.3, 0.6, 1.2, 2.4, 4.8]
        case .searching, .listening: [0, 0.6, 1.2, 2.4, 3.8, 5.2]
        case .solving:
            size == .inline ? [0, 0.48, 2.3, 3.6, 5.2, 6.0] : [0, 0.38, 1.82, 2.86, 4.15, 4.85]
        case .connecting: [0, 0.8, 1.8, 3.1, 4.7, 6.3]
        case .weaving, .composing, .breathing: [0, 0.3, 0.6, 0.9, 1.2, 1.5]
        case .shaping:
            size == .inline ? [0.22, 0.88, 1.32, 1.98, 2.42, 3.08] : [0.2, 0.8, 1.2, 1.8, 2.2, 2.8]
        }
    }

    @MainActor
    private func assertSequence(
        dark: Bool, increasedContrast: Bool = false, testName: String = #function, line: UInt = #line
    ) {
        let environment = ProcessInfo.processInfo.environment
        guard let profile = environment["VEYRANDI_SNAPSHOT_PROFILE"],
            profile.range(of: #"^[A-Za-z0-9][A-Za-z0-9._-]*$"#, options: .regularExpression) != nil
        else {
            XCTFail("A validated snapshot profile is required.", line: line)
            return
        }
        let content = sheet.frame(width: 716, alignment: .leading).padding(16)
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
            as: .image(
                precision: 1,
                perceptualPrecision: reviewedPerceptualPrecision, layout: .sizeThatFits, traits: traits),
            record: record, snapshotDirectory: directory, testName: testName)
        if let failure { XCTFail(failure, line: line) }
    }
}
