import CoreGraphics
import UIKit
import XCTest

@MainActor
final class NativeAnalysisContrastTests: XCTestCase {
    func testEnglishReadOnlyAnalysisTextMeetsNormalContrast() async throws {
        try await assertReadOnlyContrast(arguments: ShellLaunch.english, opening: "100.25")
    }
    func testRussianLargestReadOnlyAnalysisTextMeetsNormalContrast() async throws {
        try await assertReadOnlyContrast(arguments: ShellLaunch.russian + ShellLaunch.largestText, opening: "100,25")
    }

    private func assertReadOnlyContrast(arguments: [String], opening: String) async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer { systemAppearance.restore() }
        try systemAppearance.set(.light)
        let app = launchShell(arguments + ["-native-test-store", UUID().uuidString, "-native-test-analysis", "ready"])
        await createAccount(app, opening: opening)
        app.shellRootControl(.analytics).tap()
        app.shellElement("shell.toolbar.askAI").tap()
        show(app.shellElement("native.analysis.scope"), in: app)
        XCTAssertTrue(app.shellElement("native.analysis.scope").waitForExistence(timeout: shellTimeout))
        for identifier in [
            "native.analysis.deviceOnly", "native.analysis.modelRuntime", "native.analysis.authorityCaption",
        ] {
            try assertContrast(app.shellElement(identifier), in: app)
        }
        askNativeQuestion("How much is left?", in: app)
        let sentence = app.staticTexts.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.turn.sentence.")
        ).firstMatch
        XCTAssertTrue(sentence.waitForExistence(timeout: shellTimeout))
        try assertContrast(sentence, in: app)
        openAnalysisRuns(app)
        let date = app.staticTexts.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.history.capturedAt.")
        ).firstMatch
        show(date, in: app)
        try assertContrast(date, in: app)
        let history = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.analysis.history.run.")
        ).firstMatch
        show(history, in: app); history.tap()
        let header = app.shellElement("native.analysis.history.detail")
        XCTAssertTrue(header.waitForExistence(timeout: shellTimeout))
        try assertContrast(header, in: app)
        let expectedHeader = arguments.contains("ru_RU") ? "Спросить ИИ" : "Ask AI"
        XCTAssertEqual(
            app.staticTexts.matching(NSPredicate(format: "label == %@", expectedHeader)).count, 1,
            "Contrast correction must not introduce a marker-only row.")
    }

    private func showSwitch(_ control: XCUIElement, in app: XCUIApplication) {
        let visible = app.windows.firstMatch.frame.insetBy(dx: 0, dy: 140)
        for _ in 0..<12 {
            if control.exists && visible.contains(CGPoint(x: control.frame.maxX - 30, y: control.frame.midY)) {
                break
            }
            if control.exists && control.frame.midY < visible.midY {
                app.swipeDown(velocity: .slow)
            } else {
                app.swipeUp(velocity: .slow)
            }
        }
        XCTAssertTrue(control.exists)
        XCTAssertTrue(visible.contains(CGPoint(x: control.frame.maxX - 30, y: control.frame.midY)))
    }

    private func show(_ text: XCUIElement, in app: XCUIApplication) {
        if !text.exists {
            for index in 0..<8 {
                recordPosition(text, in: app, phase: "missing target before down \(index)")
                app.swipeDown()
            }
        }
        for index in 0..<8 {
            let visible = app.windows.firstMatch.frame.insetBy(dx: 0, dy: 100)
            if text.exists && visible.contains(text.frame) { break }
            recordPosition(text, in: app, phase: "before positioning swipe \(index)")
            guard text.exists else { app.swipeUp(); continue }
            let scroll = app.collectionViews.containing(.any, identifier: text.identifier).firstMatch
            guard scroll.exists else { break }
            let viewport = scroll.frame.intersection(visible)
            guard !viewport.isEmpty else { break }
            let frame = text.frame
            let moveUp = frame.maxY > visible.maxY
            let overflow = moveUp ? frame.maxY - visible.maxY : visible.minY - frame.minY
            let distance = min(viewport.height * 0.35, max(viewport.height * 0.15, overflow))
            let window = app.windows.firstMatch
            let origin = window.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(
                CGVector(dx: viewport.midX - window.frame.minX, dy: viewport.midY - window.frame.minY))
            let end = origin.withOffset(
                CGVector(
                    dx: viewport.midX - window.frame.minX,
                    dy: viewport.midY - window.frame.minY + (moveUp ? -distance : distance)))
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        recordPosition(text, in: app, phase: "positioning boundary")
        XCTAssertTrue(text.exists)
        XCTAssertTrue(
            app.windows.firstMatch.frame.insetBy(dx: 0, dy: 100).contains(text.frame), "Measure complete visible text.")
    }

    private func recordPosition(_ text: XCUIElement, in app: XCUIApplication, phase: String) {
        let exists = text.exists
        let identifier = exists ? text.identifier : "unresolved target"
        let targetFrame = exists ? String(describing: text.frame) : "absent"
        let windows = app.windows.allElementsBoundByIndex.map { String(describing: $0.frame) }
        let scrolls = app.scrollViews.allElementsBoundByIndex.map { String(describing: $0.frame) }
        let tables = app.tables.allElementsBoundByIndex.map { String(describing: $0.frame) }
        let collections = app.collectionViews.allElementsBoundByIndex.map { String(describing: $0.frame) }
        let geometry = XCTAttachment(
            string: "target: \(identifier); phase: \(phase); exists: \(exists); frame: \(targetFrame); "
                + "window: \(windows); viewport: \(app.windows.firstMatch.frame.insetBy(dx: 0, dy: 100)); "
                + "scrolls: \(scrolls); tables: \(tables); collections: \(collections)\n\n\(app.debugDescription)")
        let name = "Analysis positioning · \(identifier) · \(phase)"
        geometry.name = name
        geometry.lifetime = .keepAlways
        add(geometry)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name + " screenshot"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    private func assertContrast(_ text: XCUIElement, in app: XCUIApplication) throws {
        show(text, in: app)
        let screenshot = text.screenshot()
        let capture = XCTAttachment(screenshot: screenshot)
        capture.name = "Read-only analysis contrast · \(text.identifier)"
        capture.lifetime = .keepAlways
        add(capture)
        let image = try XCTUnwrap(screenshot.image.cgImage)
        let glyphs = try XCTUnwrap(image.cropping(to: CGRect(x: 0, y: 0, width: image.width, height: image.height - 8)))
        let ratio = try NativeExactValuePixels.veilContrast(glyphs)
        XCTAssertGreaterThanOrEqual(ratio, 4.5, "Regular read-only text must meet the DESIGN.md floor.")
    }

    private func createAccount(_ app: XCUIApplication, opening: String) async {
        guard await chooseSetupCurrency("EUR", in: app) else { return }
        let account = app.textFields["native.setup.account"]
        account.tap(); account.typeText("Synthetic contrast account")
        guard await typeSetupOpening(opening, in: app) else { return }
        let save = app.buttons["native.setup.save"]
        for _ in 0..<6 { if save.exists && save.isHittable { break }; app.swipeUp() }
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        let accountRow = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(accountRow, in: app)
        XCTAssertTrue(
            accountRow.label.contains(opening) && accountRow.label.contains("€"),
            "The accepted opening is exactly EUR 100.25 in the selected locale.")
    }
}
