import CoreGraphics
import UIKit
import XCTest

@MainActor
extension XCTestCase {
    /// Spoken currency names and visible currency symbols are independent exact native boundaries.
    func assertNativeGoalReadout(
        _ identifier: String, spoken: String, visible: String, in app: XCUIApplication
    ) throws {
        let row = app.shellElement(identifier)
        guard row.waitForExistence(timeout: shellTimeout) else {
            let hierarchy = XCTAttachment(string: app.debugDescription)
            hierarchy.name = identifier + " absent goal readout hierarchy"
            hierarchy.lifetime = .keepAlways; add(hierarchy)
            XCTFail("The original native Goal readout must exist.")
            return
        }
        let original = row.screenshot()
        let metadata = XCTAttachment(
            string: "frame: \(row.frame); label: \(row.label); value: \(String(describing: row.value)); "
                + "image orientation: \(original.image.imageOrientation.rawValue)\n" + row.debugDescription)
        metadata.name = identifier + " original native row accessibility and geometry"
        metadata.lifetime = .keepAlways; add(metadata)
        let capture = XCTAttachment(screenshot: original)
        capture.name = identifier + " original complete native row pixels"
        capture.lifetime = .keepAlways; add(capture)
        let window = app.windows.firstMatch.frame
        let top = max(window.minY, app.navigationBars.allElementsBoundByIndex.map(\.frame.maxY).max() ?? window.minY)
        let bottom = min(window.maxY, app.tabBars.allElementsBoundByIndex.map(\.frame.minY).min() ?? window.maxY)
        let viewport = CGRect(x: window.minX, y: top, width: window.width, height: bottom - top)
        XCTAssertGreaterThan(bottom, top)
        XCTAssertTrue(
            !row.frame.isEmpty && row.isHittable && window.contains(row.frame) && viewport.contains(row.frame))
        XCTAssertEqual(row.label, spoken)
        XCTAssertEqual(original.image.imageOrientation, .up)
        guard original.image.imageOrientation == .up else { return }
        let pixels = try XCTUnwrap(original.image.cgImage)
        let glyphs = try NativeExactValuePixels.exactValue(visible, in: pixels)
        let measured = XCTAttachment(image: UIImage(cgImage: glyphs))
        measured.name = identifier + " exact visible native amount glyphs"
        measured.lifetime = .keepAlways; add(measured)
    }
}
