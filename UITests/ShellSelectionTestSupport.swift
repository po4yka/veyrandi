import UIKit
import XCTest

@MainActor
extension XCTestCase {
    func assertNativeSelectionActions(russian: Bool, in app: XCUIApplication) {
        let actions = app.buttons.matching(identifier: "native.transactions.select")
        let button = actions.firstMatch
        var movements = 0
        guard positionNativeSelection(button, russian: russian, in: app, movements: &movements) else { return }
        XCTAssertEqual(actions.count, 1, "Transactions must have one native selection action.")
        let (normal, done) = russian ? ("Выбрать", "Готово") : ("Select", "Done")
        for (index, title) in [normal, done, normal].enumerated() {
            guard positionNativeSelection(button, russian: russian, in: app, movements: &movements) else { return }
            XCTAssertTrue(button.waitForExistence(timeout: shellTimeout))
            XCTAssertEqual(button.label, title)
            XCTAssertTrue(button.isHittable)
            XCTAssertTrue(app.windows.firstMatch.frame.contains(button.frame), "The complete action must fit.")
            captureNativeSelection(
                button, russian: russian, in: app, movements: movements,
                name: "Native Transactions selection \(index) \(title)")
            if index < 2 { button.tap() }
        }
        XCTAssertTrue(shellTabButton(.transactions, in: app).isSelected, "Selection must keep Transactions open.")
    }

    private func positionNativeSelection(
        _ action: XCUIElement, russian: Bool, in app: XCUIApplication, movements: inout Int
    ) -> Bool {
        let scale = XCUIScreen.main.screenshot().image.scale
        var previousMovementMadeNoProgress = false
        while scale.isFinite, scale > 0, let viewport = nativeSelectionViewport(russian: russian, in: app) {
            let window = app.windows.firstMatch
            let targetBefore = action.exists ? action.frame : nil
            let viewportPixels = ShellTextReading.pixelFrame(viewport, scale: scale)
            let targetPixels = targetBefore.flatMap { nativeSelectionPixels($0, scale: scale) }
            let contained =
                targetPixels.map {
                    viewportPixels.contains($0) && ShellTextReading.pixelFrame(window.frame, scale: scale).contains($0)
                } ?? false
            if contained && action.isHittable { return true }
            guard movements < 8, viewport.height > 88 else { break }
            guard let overflow = nativeSelectionOverflow(targetBefore, viewport: viewport, scale: scale) else { break }
            let upward = overflow > 0
            let maximumDistance = viewport.height - 22 - 1 / scale
            let distance =
                previousMovementMadeNoProgress && targetBefore != nil
                ? maximumDistance : min(abs(overflow), maximumDistance)
            let startY = upward ? viewport.maxY - 22 : viewport.minY + 22
            let startTarget = CGRect(x: viewport.midX - 22, y: startY - 22, width: 44, height: 44)
            let endPoint = CGPoint(x: viewport.midX, y: startY + (upward ? -distance : distance))
            guard distance > 0, viewport.contains(startTarget), viewport.contains(endPoint),
                window.frame.contains(startTarget), window.frame.contains(endPoint)
            else { break }
            let start = window.coordinate(withNormalizedOffset: .zero).withOffset(
                CGVector(dx: viewport.midX - window.frame.minX, dy: startY - window.frame.minY))
            start.press(
                forDuration: 0.1,
                thenDragTo: start.withOffset(CGVector(dx: 0, dy: upward ? -distance : distance)),
                withVelocity: .slow, thenHoldForDuration: 0.1)
            movements += 1
            let targetAfter = action.exists ? action.frame : nil
            let viewportAfter = nativeSelectionViewport(russian: russian, in: app)
            previousMovementMadeNoProgress =
                targetBefore != nil
                && targetBefore.flatMap { nativeSelectionPixels($0, scale: scale) }
                    == targetAfter.flatMap { nativeSelectionPixels($0, scale: scale) }
                && viewportAfter.map { ShellTextReading.pixelFrame($0, scale: scale) } == viewportPixels
        }
        captureNativeSelection(
            action, russian: russian, in: app, movements: movements,
            name: "Unpositioned native Transactions selection")
        XCTFail("The complete native selection action must be reachable clear of visible navigation and tab bars.")
        return false
    }

    private func nativeSelectionPixels(_ frame: CGRect, scale: CGFloat) -> CGRect? {
        guard !frame.isNull, !frame.isEmpty, !frame.isInfinite,
            [frame.minX, frame.minY, frame.maxX, frame.maxY].allSatisfy(\.isFinite)
        else { return nil }
        return ShellTextReading.pixelFrame(frame, scale: scale)
    }

    private func nativeSelectionOverflow(_ frame: CGRect?, viewport: CGRect, scale: CGFloat) -> CGFloat? {
        // Select is the first body action, after the optional native space header.
        guard let frame else { return -viewport.height * 0.5 }
        guard let pixels = nativeSelectionPixels(frame, scale: scale) else { return nil }
        let visible = ShellTextReading.pixelFrame(viewport, scale: scale)
        guard pixels.width <= visible.width, pixels.height <= visible.height,
            pixels.minX >= visible.minX, pixels.maxX <= visible.maxX
        else { return nil }
        if pixels.maxY > visible.maxY { return (pixels.maxY - visible.maxY) / scale }
        if pixels.minY < visible.minY { return (pixels.minY - visible.minY) / scale }
        return nil
    }

    private func nativeSelectionViewport(russian: Bool, in app: XCUIApplication) -> CGRect? {
        let scroll = app.shellElement("native.transactions.results")
        let navigation = app.navigationBars[russian ? "Операции" : "Transactions"]
        guard scroll.exists, navigation.exists else { return nil }
        let window = app.windows.firstMatch.frame
        let content = scroll.frame.intersection(window)
        guard !content.isEmpty, !content.isNull else { return nil }
        var (left, right) = (content.minX, content.maxX)
        var top = max(content.minY, navigation.frame.maxY)
        var bottom = content.maxY
        for bar in app.tabBars.allElementsBoundByIndex where bar.exists && content.intersects(bar.frame) {
            let frame = bar.frame.intersection(window)
            guard !frame.isEmpty, !frame.isNull else { continue }
            if frame.width >= frame.height {
                if frame.midY >= content.midY { bottom = min(bottom, frame.minY) } else { top = max(top, frame.maxY) }
            } else if frame.midX < content.midX {
                left = max(left, frame.maxX)
            } else {
                right = min(right, frame.minX)
            }
        }
        guard right - left > 16, bottom - top > 16 else { return nil }
        return CGRect(x: left, y: top, width: right - left, height: bottom - top)
    }

    private func captureNativeSelection(
        _ action: XCUIElement, russian: Bool, in app: XCUIApplication, movements: Int, name: String
    ) {
        let viewport = String(describing: nativeSelectionViewport(russian: russian, in: app))
        let leaf =
            action.exists
            ? "identifier: \(action.identifier); label: \(action.label); frame: \(action.frame)" : "absent"
        let metadata = XCTAttachment(
            string: "action: \(leaf); viewport: \(viewport); movements: \(movements)/8; "
                + "window: \(app.windows.firstMatch.frame)\n\n\(app.debugDescription)")
        metadata.name = name + " geometry"; metadata.lifetime = .keepAlways; add(metadata)
        let full = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        full.name = name; full.lifetime = .keepAlways; add(full)
        if action.exists && app.windows.firstMatch.frame.intersects(action.frame) {
            let leaf = XCTAttachment(screenshot: action.screenshot())
            leaf.name = name + " title"; leaf.lifetime = .keepAlways; add(leaf)
        }
    }
}
