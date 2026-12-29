import CoreGraphics
import UIKit
import XCTest

@MainActor
extension XCTestCase {
    func assertNativeGoalReadout(
        _ identifier: String, spoken: String, spokenValue: String, visible: String, in app: XCUIApplication
    ) throws {
        let row = app.shellElement(identifier)
        guard row.waitForExistence(timeout: shellTimeout) else {
            let hierarchy = XCTAttachment(string: app.debugDescription)
            hierarchy.name = identifier + " absent goal readout hierarchy"
            hierarchy.lifetime = .keepAlways; add(hierarchy)
            XCTFail("The original native Goal readout must exist.")
            return
        }
        let rows = app.descendants(matching: .any).matching(identifier: identifier)
        _ = try XCTUnwrap(rows.count == 1 ? true : nil, "The original Goal readout must have one native owner.")
        for _ in 0..<6 {
            let window = app.windows.firstMatch.frame
            let floor = min(window.maxY, app.tabBars.allElementsBoundByIndex.map(\.frame.minY).min() ?? window.maxY)
            guard row.frame.maxY > floor - 8 else { break }
            let start = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
            let distance = min(window.height * 0.3, row.frame.maxY - floor + 48)
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -distance)))
        }
        let values = row.children(matching: .staticText).matching(NSPredicate(format: "label == %@", spokenValue))
        let valueCount = values.count
        let value = try XCTUnwrap(
            valueCount == 1 ? values.firstMatch : nil,
            "The original Goal row must directly own one exact spoken amount; count: \(valueCount).")
        let rowFrame = row.frame, valueFrame = value.frame
        let original = row.screenshot()
        let metadata = XCTAttachment(
            string: "frame: \(row.frame); label: \(row.label); value: \(String(describing: row.value)); "
                + "image orientation: \(original.image.imageOrientation.rawValue); "
                + "spoken amount: \(value.label); amount frame: \(valueFrame)\n" + row.debugDescription)
        metadata.name = identifier + " original native row accessibility and geometry"
        metadata.lifetime = .keepAlways; add(metadata)
        let capture = XCTAttachment(screenshot: original)
        capture.name = identifier + " original complete native row pixels"
        capture.lifetime = .keepAlways; add(capture)
        let window = app.windows.firstMatch.frame
        let navigation = try XCTUnwrap(
            app.visibleNavigationBarBottom(),
            "A visible navigation bar must bound the goal row: \(app.navigationBarFacts)")
        let top = max(window.minY, navigation)
        let bottom = min(window.maxY, app.tabBars.allElementsBoundByIndex.map(\.frame.minY).min() ?? window.maxY)
        let viewport = CGRect(x: window.minX, y: top, width: window.width, height: bottom - top)
        XCTAssertGreaterThan(bottom, top)
        XCTAssertTrue(
            !row.frame.isEmpty && row.isHittable && window.contains(row.frame) && viewport.contains(row.frame))
        XCTAssertEqual(row.label, spoken)
        XCTAssertEqual(original.image.imageOrientation, .up)
        guard original.image.imageOrientation == .up else { return }
        let pixels = try XCTUnwrap(original.image.cgImage)
        let frames = [rowFrame, valueFrame, window, viewport]
        let finite = frames.allSatisfy {
            [$0.origin.x, $0.origin.y, $0.size.width, $0.size.height, $0.maxX, $0.maxY].allSatisfy(\.isFinite)
                && $0.size.width > 0 && $0.size.height > 0
        }
        _ = try XCTUnwrap(
            finite ? true : nil, "The native row, amount, window and viewport must be finite and positive.")
        XCTAssertEqual(value.label, spokenValue)
        let bound = rowFrame.contains(valueFrame) && window.contains(valueFrame) && viewport.contains(valueFrame)
        _ = try XCTUnwrap(
            bound ? true : nil, "The entire native amount must remain inside its original row and viewport.")
        let stable =
            ShellFrameContainment.equivalentFrame(rowFrame, row.frame)
            && ShellFrameContainment.equivalentFrame(valueFrame, value.frame)
        _ = try XCTUnwrap(stable ? true : nil, "The native row and amount must retain their measured capture frames.")
        let region = try XCTUnwrap(
            ShellTextReading.visibleRegion(framePixels: rowFrame, viewportPixels: valueFrame),
            "The complete native amount must define its own region inside the original row raster.")
        let crop = try XCTUnwrap(
            ShellTextReading.observedTextCrop(
                [region], rasterSize: CGSize(width: pixels.width, height: pixels.height), orientation: .up),
            "The actual amount frame needs an outward crop with two original pixels of margin.")
        let amountPixels = try XCTUnwrap(pixels.cropping(to: crop))
        let geometry = XCTAttachment(
            string:
                "Original row frame: \(rowFrame); unique spoken amount: \(spokenValue); amount frame: \(valueFrame); "
                + "original raster: \(pixels.width)×\(pixels.height); normalized amount region: \(region); "
                + "outward amount crop with fixed two-pixel margin: \(crop)")
        geometry.name = identifier + " native amount owner and original row crop"
        geometry.lifetime = .keepAlways; add(geometry)
        let amountCapture = XCTAttachment(image: UIImage(cgImage: amountPixels))
        amountCapture.name = identifier + " original native amount owner pixels"
        amountCapture.lifetime = .keepAlways; add(amountCapture)
        let glyphs = try NativeExactValuePixels.exactValue(visible, in: amountPixels)
        let measured = XCTAttachment(image: UIImage(cgImage: glyphs))
        measured.name = identifier + " exact visible native amount glyphs"
        measured.lifetime = .keepAlways; add(measured)
    }
}
