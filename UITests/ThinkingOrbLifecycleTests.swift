import UIKit
import XCTest

/// Checks the rendered orb through screenshots: the orb is hidden from accessibility.
final class ThinkingOrbLifecycleTests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testPauseFreezesThePhaseAndPlayResumesMotion() {
        let app = launch()
        let row = patternRow(in: app)
        XCTAssertTrue(isMoving(row), "An active orb must draw new frames.")
        app.buttons["orb.playback"].tap()
        XCTAssertFalse(isMoving(row), "A paused orb must keep one frame.")
        app.buttons["orb.playback"].tap()
        XCTAssertTrue(isMoving(row), "Play must resume drawing.")
    }

    @MainActor
    func testBackgroundRetainsAPausedPhaseAndForegroundResumesMotion() {
        let app = launch()
        let row = patternRow(in: app)
        app.buttons["orb.playback"].tap()
        let paused = row.screenshot().image
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertEqual(
            changedPixels(paused, row.screenshot().image), 0, "A paused phase must survive the background.")
        app.buttons["orb.playback"].tap()
        XCTAssertTrue(isMoving(row))
        XCUIDevice.shared.press(.home)
        app.activate()
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertTrue(isMoving(row), "An active orb must resume after the scene becomes active.")
    }

    @MainActor
    func testScrollingBackResumesMotion() {
        let app = launch()
        let row = patternRow(in: app)
        app.swipeUp()
        app.swipeUp()
        app.swipeDown()
        app.swipeDown()
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        XCTAssertTrue(isMoving(row), "An orb must resume when it scrolls back into view.")
    }

    @MainActor
    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-show-thinking-orbs", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        return app
    }

    @MainActor
    private func patternRow(in app: XCUIApplication) -> XCUIElement {
        let row = app.descendants(matching: .any)["orb.pattern.working"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        return row
    }

    /// Compares two screenshots taken half a second apart.
    @MainActor
    private func isMoving(_ element: XCUIElement) -> Bool {
        let first = element.screenshot().image
        _ = XCTWaiter.wait(for: [XCTestExpectation(description: "Next frames")], timeout: 0.5)
        return changedPixels(first, element.screenshot().image) > 20
    }

    /// Counts pixels that change by more than 16 levels; smaller changes are rasterization noise.
    private func changedPixels(_ first: UIImage, _ second: UIImage) -> Int {
        let firstBytes = rgba(first)
        let secondBytes = rgba(second)
        guard firstBytes.count == secondBytes.count else { return Int.max }
        return stride(from: 0, to: firstBytes.count, by: 4).filter { index in
            (0..<3).contains { abs(Int(firstBytes[index + $0]) - Int(secondBytes[index + $0])) > 16 }
        }.count
    }

    private func rgba(_ image: UIImage) -> [UInt8] {
        guard let source = image.cgImage else { return [] }
        var bytes = [UInt8](repeating: 0, count: source.width * source.height * 4)
        bytes.withUnsafeMutableBytes { buffer in
            let context = CGContext(
                data: buffer.baseAddress, width: source.width, height: source.height, bitsPerComponent: 8,
                bytesPerRow: source.width * 4, space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            context?.draw(source, in: CGRect(x: 0, y: 0, width: source.width, height: source.height))
        }
        return bytes
    }
}
