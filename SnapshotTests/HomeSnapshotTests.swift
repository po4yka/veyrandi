import Foundation
import SnapshotTesting
import SwiftUI
import UIKit
import VeyrandiUI
import Vision
import XCTest

final class HomeSnapshotTests: XCTestCase {
    @MainActor
    func testLargestTextTitleIsReadable() throws {
        let view = HomeView()
            .environment(\.locale, Locale(identifier: "en_US_POSIX"))
            .environment(\.dynamicTypeSize, .accessibility5)
            .preferredColorScheme(.light)
        let controller = UIHostingController(rootView: view)
        let strategy = Snapshotting<UIViewController, UIImage>.image(
            on: .iPhone13Pro,
            traits: UITraitCollection(preferredContentSizeCategory: .accessibilityExtraExtraExtraLarge)
        )
        let imageReady = expectation(description: "Rendered maximum-text home screen")
        var renderedImage: UIImage?
        strategy.snapshot(controller).run { image in
            renderedImage = image
            imageReady.fulfill()
        }
        wait(for: [imageReady], timeout: 10)
        let image = try XCTUnwrap(renderedImage?.cgImage)
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.recognitionLanguages = ["en-US"]
        try VNImageRequestHandler(cgImage: image).perform([request])
        let lines = (request.results ?? []).compactMap { observation in
            observation.topCandidates(1).first.map {
                RecognizedLine(text: $0.string, boundingBox: observation.boundingBox)
            }
        }
        let text = RecognizedText.reading(lines)
        XCTAssertTrue(text.contains("Ready to build"), "The full empty-state title must be readable. OCR: \(text)")
    }

    func testRecognizedTextReadsTopToBottomWhateverTheObservationOrder() {
        let lines = [
            RecognizedLine(text: "build", boundingBox: CGRect(x: 0.1, y: 0.60, width: 0.3, height: 0.05)),
            RecognizedLine(text: "Ready  to", boundingBox: CGRect(x: 0.1, y: 0.70, width: 0.4, height: 0.05)),
            RecognizedLine(text: "Add accounts", boundingBox: CGRect(x: 0.1, y: 0.40, width: 0.5, height: 0.05)),
        ]
        XCTAssertEqual(RecognizedText.reading(lines), "Ready to build Add accounts")
    }

    @MainActor
    func testIPhoneLight() {
        assertHomeSnapshot(on: .iPhone13Pro, colorScheme: .light, scale: 3)
    }

    @MainActor
    func testIPhoneDark() {
        assertHomeSnapshot(on: .iPhone13Pro, colorScheme: .dark, scale: 3)
    }

    @MainActor
    func testIPhoneAccessibility5() {
        assertHomeSnapshot(
            on: .iPhone13Pro,
            colorScheme: .light,
            scale: 3,
            dynamicTypeSize: .accessibility5,
            contentSizeCategory: .accessibilityExtraExtraExtraLarge
        )
    }

    @MainActor
    func testIPadPortrait() {
        assertHomeSnapshot(on: .iPadPro11(.portrait), colorScheme: .light, scale: 2)
    }

    @MainActor
    func testIPadLandscape() {
        assertHomeSnapshot(on: .iPadPro11(.landscape), colorScheme: .light, scale: 2)
    }

    @MainActor
    private func assertHomeSnapshot(
        on configuration: ViewImageConfig,
        colorScheme: ColorScheme,
        scale: CGFloat,
        dynamicTypeSize: DynamicTypeSize = .large,
        contentSizeCategory: UIContentSizeCategory = .large,
        file: StaticString = #filePath,
        testName: String = #function,
        line: UInt = #line
    ) {
        let environment = ProcessInfo.processInfo.environment
        guard let profile = environment["VEYRANDI_SNAPSHOT_PROFILE"],
            profile.range(of: #"^[A-Za-z0-9][A-Za-z0-9._-]*$"#, options: .regularExpression) != nil
        else {
            XCTFail("Set VEYRANDI_SNAPSHOT_PROFILE to a validated snapshot profile.", file: file, line: line)
            return
        }
        guard let timeZone = TimeZone(secondsFromGMT: 0) else {
            XCTFail("The UTC time zone is unavailable.", file: file, line: line)
            return
        }

        let style: UIUserInterfaceStyle = colorScheme == .dark ? .dark : .light
        let traits = configuration.traits.modifyingTraits { traits in
            traits.displayScale = scale
            traits.userInterfaceStyle = style
            traits.preferredContentSizeCategory = contentSizeCategory
            traits.layoutDirection = .leftToRight
            traits.accessibilityContrast = .normal
        }
        let view = HomeView()
            .environment(\.locale, Locale(identifier: "en_US_POSIX"))
            .environment(\.timeZone, timeZone)
            .environment(\.dynamicTypeSize, dynamicTypeSize)
            .environment(\.layoutDirection, .leftToRight)
            .preferredColorScheme(colorScheme)
            .transaction { transaction in
                transaction.animation = nil
                transaction.disablesAnimations = true
            }
        let controller = UIHostingController(rootView: view)
        controller.overrideUserInterfaceStyle = style

        let baselineDirectory = URL(fileURLWithPath: String(describing: file))
            .deletingLastPathComponent()
            .appendingPathComponent("Baselines", isDirectory: true)
            .appendingPathComponent(profile, isDirectory: true)
        let record: SnapshotTestingConfiguration.Record =
            environment["VEYRANDI_RECORD_SNAPSHOTS"] == "1" ? .all : .never

        let failure = verifySnapshot(
            of: controller,
            as: .image(on: configuration, precision: 1, perceptualPrecision: 1, traits: traits),
            record: record,
            snapshotDirectory: baselineDirectory.path,
            file: file,
            testName: testName
        )
        if let failure {
            XCTFail(failure, file: file, line: line)
        }
    }
}

struct RecognizedLine {
    let text: String
    let boundingBox: CGRect
}

enum RecognizedText {
    /// Vision gives no order guarantee. Its boxes use a bottom-left origin, so reading order is descending minY, then minX.
    static func reading(_ lines: [RecognizedLine]) -> String {
        lines
            .sorted { first, second in
                first.boundingBox.minY != second.boundingBox.minY
                    ? first.boundingBox.minY > second.boundingBox.minY
                    : first.boundingBox.minX < second.boundingBox.minX
            }
            .flatMap { $0.text.split(whereSeparator: \.isWhitespace) }
            .joined(separator: " ")
    }
}
