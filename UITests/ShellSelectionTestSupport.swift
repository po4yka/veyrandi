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
        while let viewport = nativeSelectionViewport(russian: russian, in: app) {
            if action.exists && viewport.contains(action.frame) && action.isHittable { return true }
            guard movements < 8, viewport.height > 88 else { break }
            let upward: Bool
            let overflow: CGFloat
            if action.exists {
                let frame = action.frame
                guard !frame.isNull, !frame.isEmpty, !frame.isInfinite,
                    frame.width <= viewport.width, frame.height <= viewport.height,
                    frame.minX >= viewport.minX, frame.maxX <= viewport.maxX
                else { break }
                if frame.maxY > viewport.maxY {
                    upward = true; overflow = frame.maxY - viewport.maxY
                } else if frame.minY < viewport.minY {
                    upward = false; overflow = viewport.minY - frame.minY
                } else {
                    break
                }
            } else {
                // Select is the first body action, after the optional native space header.
                upward = false
                overflow = viewport.height * 0.5
            }
            let distance = min(overflow, viewport.height * 0.8, viewport.height - 88)
            guard distance > 0 else { break }
            let window = app.windows.firstMatch
            let startY = upward ? viewport.maxY - 44 : viewport.minY + 44
            let start = window.coordinate(withNormalizedOffset: .zero).withOffset(
                CGVector(dx: viewport.midX - window.frame.minX, dy: startY - window.frame.minY))
            start.press(
                forDuration: 0.05,
                thenDragTo: start.withOffset(
                    CGVector(dx: 0, dy: upward ? -distance : distance)))
            movements += 1
        }
        captureNativeSelection(
            action, russian: russian, in: app, movements: movements,
            name: "Unpositioned native Transactions selection")
        XCTFail("The complete native selection action must be reachable clear of visible navigation and tab bars.")
        return false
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
        return CGRect(x: left + 8, y: top + 8, width: right - left - 16, height: bottom - top - 16)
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
