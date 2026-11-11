import CoreGraphics
import Foundation
import SnapshotTesting
import SwiftUI
import UIKit
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiUI
import Vision
import XCTest

/// Reviewed renders of the shell (openspec/specs/app-shell). Every case hosts toolbar-free root content or the privacy
/// cover, because a hosted render draws no tab bar, sidebar, toolbar items, or glass. The images prove the content,
/// the text wrapping, the tint, and the cover surface. They do not prove native window privacy or system chrome.
final class ShellSnapshotTests: XCTestCase {
    private static let personal = ShellSpace.personal(locale: .init(identifier: "en_US"))
    private static var wrappingName: ShellSpace {
        get throws { try acceptedSnapshotSpace() }
    }
    private static let russianName = ShellSpace.personal(locale: .init(identifier: "ru_RU"))

    /// The two text sizes of the cases, each with the matching SwiftUI and UIKit value.
    enum TextSize {
        case large
        case largest

        var dynamicTypeSize: DynamicTypeSize { self == .large ? .large : .accessibility5 }
        var contentSizeCategory: UIContentSizeCategory {
            self == .large ? .large : .accessibilityExtraExtraExtraLarge
        }
    }

    /// The device, appearance, text size, and locale of one visual render.
    struct Render {
        var configuration: ViewImageConfig = .iPhone13Pro
        var scale: CGFloat = 3
        var colorScheme: ColorScheme = .light
        var textSize: TextSize = .large
        var locale = Locale(identifier: "en_US_POSIX")

        var userInterfaceStyle: UIUserInterfaceStyle { colorScheme == .dark ? .dark : .light }
        var dynamicTypeSize: DynamicTypeSize { textSize.dynamicTypeSize }
        var contentSizeCategory: UIContentSizeCategory { textSize.contentSizeCategory }

        /// The largest accessibility text size.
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
            text.contains("Overview") && text.contains("Personal"),
            "The title and the space name must be readable at the largest text size. OCR: \(text)")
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
        // "two" has no descender and sits slightly higher than "one" and "three", but all three share one line.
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
    func testShellPhoneAccessibility5() throws {
        assertShellSnapshot(overview, state: shellState(try Self.wrappingName), render: .largestText)
    }

    @MainActor
    func testShellPhoneRussian() {
        let render = Render(locale: Locale(identifier: "ru_RU"))
        assertShellSnapshot(planning, state: shellState(Self.russianName), render: render)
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
    private func shellState(_ space: ShellSpace = ShellSnapshotTests.personal) -> ShellState {
        ShellState(space: space)
    }

    /// Hosts the content with the environment that `AppShell` gives: the state, the Hide amounts flag, and the tint.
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
            .environment(\.layoutDirection, .leftToRight)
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
            traits.layoutDirection = .leftToRight
            traits.accessibilityContrast = .normal
        }
        verifyReviewedSnapshot(
            of: hostingController(content, state: state, render: render),
            as: .image(on: render.configuration, precision: 1, perceptualPrecision: 1, traits: traits),
            file: file, testName: testName, line: line)
    }
}

struct RecognizedLine {
    let text: String
    let boundingBox: CGRect
}

enum RecognizedText {
    /// Vision gives no order guarantee. Its boxes have a bottom-left origin. A line whose vertical centre falls
    /// inside the range of the current row belongs to that row, so descenders and mixed heights do not split a
    /// visual line. Rows read from top to bottom and the lines of a row from left to right.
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

private func acceptedSnapshotSpace() throws -> ShellSpace {
    let space = SpaceID(), owner = EntityID<LocalIdentity>(), storeID = UUID()
    let source = try FinancialEngineRead(
        ledger: LedgerBook(spaceID: space),
        basis: .init(
            spaceID: space, principal: owner, storeID: storeID, storeGeneration: .initial,
            accessRevision: .init(spaceID: space, generation: .initial)))
    let descriptor = try NativeLocalBook(
        spaceID: space, storeID: storeID, name: "Household budget", location: .restored(directoryID: UUID()))
    let registry = try NativeLocalRegistryRead(
        basis: .init(storeID: UUID(), principal: owner, revision: .initial), books: [descriptor], selectedSpaceID: space
    )
    return try .accepted(registry: registry, source: source, locale: .init(identifier: "en_US"))
}
