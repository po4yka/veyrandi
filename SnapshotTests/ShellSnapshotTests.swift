import CoreGraphics
import Foundation
import SnapshotTesting
import SwiftUI
import UIKit
@testable import VeyrandiUI
import Vision
import XCTest

final class ShellSnapshotTests: XCTestCase {
    private static let personal = ShellSpace.personal(locale: .init(identifier: "en_US"))
    enum TextSize {
        case large
        case largest

        var dynamicTypeSize: DynamicTypeSize { self == .large ? .large : .accessibility5 }
        var contentSizeCategory: UIContentSizeCategory {
            self == .large ? .large : .accessibilityExtraExtraExtraLarge
        }
    }

    struct Render {
        var configuration: ViewImageConfig = .iPhone13Pro
        var scale: CGFloat = 3
        var colorScheme: ColorScheme = .light
        var textSize: TextSize = .large
        var locale = Locale(identifier: "en_US_POSIX")
        var layoutDirection: LayoutDirection = .leftToRight

        var userInterfaceStyle: UIUserInterfaceStyle { colorScheme == .dark ? .dark : .light }
        var dynamicTypeSize: DynamicTypeSize { textSize.dynamicTypeSize }
        var contentSizeCategory: UIContentSizeCategory { textSize.contentSizeCategory }

        static var largestText: Render { Render(textSize: .largest) }
    }

    private var overview: ShellSnapshotContent { ShellSnapshotContent(destination: .overview) }

    private var planning: ShellSnapshotContent { ShellSnapshotContent(destination: .planning) }

    @MainActor
    func testLargestTextTitleIsReadable() throws {
        let render = Render.largestText
        let controller = hostingController(overview, state: shellState(), render: render)
        let strategy = Snapshotting<UIViewController, UIImage>.image(
            on: render.configuration,
            traits: UITraitCollection(preferredContentSizeCategory: render.contentSizeCategory)
        )
        let imageReady = expectation(description: "Rendered maximum-text Overview root")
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
        XCTAssertTrue(
            text.contains("Overview"),
            "The title must be readable at the largest text size. OCR: \(text)")
    }

    func testRecognizedTextReadsTopToBottomWhateverTheObservationOrder() {
        let lines = [
            RecognizedLine(text: "three", boundingBox: CGRect(x: 0.1, y: 0.60, width: 0.3, height: 0.05)),
            RecognizedLine(text: "one  two", boundingBox: CGRect(x: 0.1, y: 0.70, width: 0.4, height: 0.05)),
            RecognizedLine(text: "four five", boundingBox: CGRect(x: 0.1, y: 0.40, width: 0.5, height: 0.05)),
        ]
        XCTAssertEqual(RecognizedText.reading(lines), "one two three four five")
    }

    func testRecognizedTextReadsOneVisualLineLeftToRight() {
        let lines = [
            RecognizedLine(text: "three", boundingBox: CGRect(x: 0.55, y: 0.69, width: 0.2, height: 0.06)),
            RecognizedLine(text: "two", boundingBox: CGRect(x: 0.40, y: 0.71, width: 0.1, height: 0.04)),
            RecognizedLine(text: "one", boundingBox: CGRect(x: 0.10, y: 0.70, width: 0.25, height: 0.05)),
            RecognizedLine(text: "four five", boundingBox: CGRect(x: 0.10, y: 0.40, width: 0.5, height: 0.05)),
        ]
        XCTAssertEqual(RecognizedText.reading(lines), "one two three four five")
    }

    @MainActor
    func testShellPhoneLight() {
        assertShellSnapshot(overview, state: shellState())
    }

    @MainActor
    func testShellPhoneDark() {
        assertShellSnapshot(overview, state: shellState(), render: Render(colorScheme: .dark))
    }

    @MainActor
    func testShellPhoneAccessibility5() {
        assertShellSnapshot(overview, state: shellState(), render: .largestText)
    }

    @MainActor
    func testShellPhoneRussian() {
        let render = Render(locale: Locale(identifier: "ru_RU"))
        assertShellSnapshot(planning, state: shellState(), render: render)
    }

    @MainActor
    func testShellPhoneRightToLeft() {
        assertShellSnapshot(overview, state: shellState(), render: Render(layoutDirection: .rightToLeft))
    }

    @MainActor
    func testShellPadPortrait() {
        assertShellSnapshot(
            overview, state: shellState(), render: Render(configuration: .iPadPro11(.portrait), scale: 2))
    }

    @MainActor
    func testShellPadLandscape() {
        let render = Render(configuration: .iPadPro11(.landscape), scale: 2)
        assertShellSnapshot(overview, state: shellState(), render: render)
    }

    @MainActor
    func testPrivacyCover() {
        assertShellSnapshot(PrivacyCover(), state: shellState())
    }

    @MainActor
    private func shellState() -> ShellState {
        ShellState(space: Self.personal, now: Date())
    }

    @MainActor
    private func hostingController(
        _ content: some View, state: ShellState, render: Render
    ) -> UIHostingController<some View> {
        let view =
            content
            .shellEnvironment(state)
            .environment(\.locale, render.locale)
            .environment(\.timeZone, .gmt)
            .environment(\.dynamicTypeSize, render.dynamicTypeSize)
            .environment(\.layoutDirection, render.layoutDirection)
            .preferredColorScheme(render.colorScheme)
            .transaction { transaction in
                transaction.animation = nil
                transaction.disablesAnimations = true
            }
        let controller = UIHostingController(rootView: view)
        controller.overrideUserInterfaceStyle = render.userInterfaceStyle
        return controller
    }

    @MainActor
    private func assertShellSnapshot(
        _ content: some View, state: ShellState, render: Render = Render(), file: StaticString = #filePath,
        testName: String = #function, line: UInt = #line
    ) {
        let traits = render.configuration.traits.modifyingTraits { traits in
            traits.displayScale = render.scale
            traits.userInterfaceStyle = render.userInterfaceStyle
            traits.preferredContentSizeCategory = render.contentSizeCategory
            traits.layoutDirection = render.layoutDirection == .rightToLeft ? .rightToLeft : .leftToRight
            traits.accessibilityContrast = .normal
        }
        verifyReviewedSnapshot(
            of: hostingController(content, state: state, render: render),
            as: .image(
                on: render.configuration, precision: 1,
                perceptualPrecision: reviewedPerceptualPrecision, traits: traits),
            file: file, testName: testName, line: line)
    }
}

struct RecognizedLine {
    let text: String
    let boundingBox: CGRect
}

enum RecognizedText {
    static func reading(_ lines: [RecognizedLine]) -> String {
        var rows: [(range: ClosedRange<CGFloat>, lines: [RecognizedLine])] = []
        for line in lines.sorted(by: { $0.boundingBox.maxY > $1.boundingBox.maxY }) {
            let box = line.boundingBox
            if let last = rows.last, last.range.contains(box.midY) {
                rows[rows.count - 1] = (
                    min(last.range.lowerBound, box.minY)...max(last.range.upperBound, box.maxY), last.lines + [line]
                )
            } else {
                rows.append((box.minY...box.maxY, [line]))
            }
        }
        return
            rows
            .flatMap { $0.lines.sorted { $0.boundingBox.minX < $1.boundingBox.minX } }
            .flatMap { $0.text.split(whereSeparator: \.isWhitespace) }
            .joined(separator: " ")
    }
}
