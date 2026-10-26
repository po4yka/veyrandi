import CoreGraphics
import Foundation
import XCTest

@MainActor
extension XCTestCase {
    func verifiedNativeInputDone(
        in app: XCUIApplication, identifier: String, capturingWindow: Bool
    ) -> XCUIElement? {
        let buttons = app.buttons.matching(identifier: identifier)
        let done = buttons.firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(buttons.count, 1)
        let windows = app.windows.containing(.button, identifier: identifier)
        let bars = app.navigationBars.containing(.button, identifier: identifier)
        XCTAssertEqual(windows.count, 1); XCTAssertEqual(bars.count, 1)
        guard buttons.count == 1, windows.count == 1, bars.count == 1 else { return nil }
        let window = windows.firstMatch, bar = bars.firstMatch, keyboard = app.keyboards.firstMatch
        XCTAssertTrue(keyboard.exists)
        guard keyboard.exists else { return nil }
        let frames = [window.frame, bar.frame, done.frame, keyboard.frame]
        let finite = frames.allSatisfy {
            !$0.isNull && !$0.isEmpty && !$0.isInfinite
                && [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite)
        }
        let privateFieldsClear = window.secureTextFields.allElementsBoundByIndex.allSatisfy {
            !bar.frame.intersects($0.frame)
        }
        XCTAssertTrue(finite); XCTAssertTrue(privateFieldsClear)
        guard finite, privateFieldsClear else { return nil }
        let crop = XCTAttachment(screenshot: bar.screenshot())
        crop.name = identifier + " original focused Done bar"; crop.lifetime = .keepAlways; add(crop)
        if capturingWindow {
            let pixels = XCTAttachment(screenshot: window.screenshot())
            pixels.name = identifier + " original synthetic focused window"
            pixels.lifetime = .keepAlways; add(pixels)
        }
        let clear =
            window.frame.contains(done.frame) && bar.frame.contains(done.frame)
            && !keyboard.frame.intersects(done.frame)
        XCTAssertEqual(done.label, "Done")
        XCTAssertGreaterThanOrEqual(done.frame.width, 44); XCTAssertGreaterThanOrEqual(done.frame.height, 44)
        XCTAssertTrue(done.isEnabled); XCTAssertTrue(done.isHittable); XCTAssertTrue(clear)
        guard done.label == "Done", done.frame.width >= 44, done.frame.height >= 44,
            done.isEnabled, done.isHittable, clear
        else { return nil }
        return done
    }

    func completeSyntheticNativeInput(in app: XCUIApplication, identifier: String) async -> Bool {
        guard let done = verifiedNativeInputDone(in: app, identifier: identifier, capturingWindow: true) else {
            return false
        }
        done.tap()
        let dismissed = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in
                MainActor.assumeIsolated { !app.keyboards.firstMatch.exists && !done.exists }
            }, object: nil)
        let result = await XCTWaiter.fulfillment(of: [dismissed], timeout: shellTimeout)
        XCTAssertEqual(result, .completed, "One Done must dismiss input without leaving the unfinished editor.")
        return result == .completed
    }
}
