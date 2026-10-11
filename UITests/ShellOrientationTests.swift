import UIKit
import XCTest

/// Rotating fixtures own dedicated devices and leave them in canonical portrait, including after failure.
@MainActor
final class ShellOrientationTests: XCTestCase {
    func testRotationFixturesReturnToPortraitAfterEverySupportedPose() async throws {
        continueAfterFailure = false
        let device = XCUIDevice.shared
        addTeardownBlock { restoreShellPortrait() }
        restoreShellPortrait()
        let app = launchShell(ShellLaunch.english)
        let poses: [(UIDeviceOrientation, UIImage.Orientation)] =
            UIDevice.current.userInterfaceIdiom == .pad
            ? [(.portrait, .up), (.portraitUpsideDown, .up), (.landscapeLeft, .left), (.landscapeRight, .right)]
            : [(.portrait, .up), (.landscapeLeft, .left), (.landscapeRight, .right)]
        for (pose, expected) in poses {
            device.orientation = pose
            let ready = await waitForShellScreenOrientation(expected)
            XCTAssertTrue(ready, "The native capture must reach its observed metadata for the supported pose.")
            XCTAssertEqual(device.orientation, pose)
            // The observed upside-down bitmap carries .up metadata; the concrete setter and full PNG
            // document that physical pose without claiming UIImage metadata distinguishes both portraits.
            let before = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            before.name = "Before portrait cleanup from device pose \(pose.rawValue)"
            before.lifetime = .keepAlways
            add(before)
            XCTAssertTrue(app.shellText(ShellRoot.overview.emptyIdentifier).waitForExistence(timeout: shellTimeout))
            device.orientation = .unknown
            XCTAssertEqual(device.orientation, .unknown)
            XCTAssertEqual(XCUIScreen.main.screenshot().image.imageOrientation, expected)
            restoreShellPortrait()
            let restored = await waitForShellScreenOrientation(.up)
            XCTAssertTrue(restored, "Cleanup must return the dedicated device to canonical portrait.")
            XCTAssertTrue(waitForShellWindow(in: app, landscape: false), "The app window must return to portrait.")
            XCTAssertEqual(device.orientation, .portrait)
            XCTAssertEqual(app.shellText(ShellRoot.overview.emptyIdentifier).label, "Overview is not available yet")
            XCTAssertTrue(shellTabButton(.overview, in: app).isSelected)
            let after = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            after.name = "Canonical portrait after device pose \(pose.rawValue)"
            after.lifetime = .keepAlways
            add(after)
        }
    }
}
