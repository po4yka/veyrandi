import XCTest

@MainActor
extension XCTestCase {
    func assertNativeSelectionActions(russian: Bool, in app: XCUIApplication) {
        let id = "native.transactions.select"
        let (normal, done) = russian ? ("Выбрать", "Готово") : ("Select", "Done")
        for (index, title) in [normal, done, normal].enumerated() {
            let button = index == 1 ? app.buttons[id].firstMatch : revealRootMoreItem(id, in: app)
            if index == 1, !(button.waitForExistence(timeout: 2) && button.isHittable) {
                guard positionNativeRootControl(button, root: .transactions, in: app, towardEndWhenAbsent: true)
                else { return }
            }
            XCTAssertTrue(button.waitForExistence(timeout: shellTimeout))
            XCTAssertEqual(
                app.buttons.matching(identifier: id).count, 1, "Transactions must have one selection action.")
            XCTAssertEqual(button.label, title)
            XCTAssertTrue(button.isHittable)
            XCTAssertTrue(app.windows.firstMatch.frame.contains(button.frame), "The complete action must fit.")
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = "Native Transactions selection \(index) \(title)"
            shot.lifetime = .keepAlways; add(shot)
            if index < 2 { button.tap() } else { closeRootMoreMenu(root: .transactions, in: app) }
        }
        XCTAssertTrue(shellTabButton(.transactions, in: app).isSelected, "Selection must keep Transactions open.")
    }
}
