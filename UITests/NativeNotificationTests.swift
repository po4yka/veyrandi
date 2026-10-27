import CoreGraphics
import Foundation
import XCTest

/// Real local notification controls, with synthetic isolated app data.
@MainActor
final class NativeNotificationTests: XCTestCase {
    func testDailyLoggingAuthorizationAndPendingReadback() async {
        await verifyAuthorizationRoute(
            arguments: ShellLaunch.english,
            notRequested: "Notification permission has not been requested.",
            authorized: "Notification permission is allowed.",
            pendingLabel: "Daily logging is pending on this device.",
            off: "Daily logging is off.")
    }

    func testRussianDailyLoggingAuthorizationAndPendingReadback() async {
        await verifyAuthorizationRoute(
            arguments: ShellLaunch.russian,
            notRequested: "Разрешение на уведомления ещё не запрашивалось.",
            authorized: "Уведомления разрешены.",
            pendingLabel: "Ежедневное напоминание ожидает в очереди этого устройства.",
            off: "Ежедневное напоминание выключено.")
    }

    private func verifyAuthorizationRoute(
        arguments: [String], notRequested: String, authorized: String, pendingLabel: String, off: String
    ) async {
        let app = launchShell(arguments + ["-native-test-store", UUID().uuidString])
        guard let optIn = await prepareNotificationAccount(in: app) else { return }
        XCTAssertTrue(optIn.waitForExistence(timeout: shellTimeout))
        guard optIn.exists else { return }
        XCTAssertTrue(waitForShell(optIn, property: "value", equals: "0"))
        XCTAssertFalse(XCUIApplication(bundleIdentifier: "com.apple.springboard").alerts.firstMatch.exists)
        guard let firstGrant = captureInitialAuthorization(notRequested: notRequested, authorized: authorized, in: app)
        else { return }
        let permission = app.buttons["native.settings.notificationPermission"]
        captureNotificationPosition(permission, in: app, phase: "before reveal")
        guard positionNotification("native.settings.notificationPermission", in: app, attempts: 8) else { return }
        captureNotificationPosition(permission, in: app, phase: "after reveal")
        XCTAssertTrue(app.buttons["native.settings.notificationPermission"].exists)
        guard positionNotification("native.settings.notificationPermission", in: app, attempts: 4) else { return }
        guard
            await confirmExplicitAuthorization(
                permission, firstGrant: firstGrant, authorized: authorized, in: app)
        else { return }
        guard positionNotification("native.settings.dailyLogging", in: app, attempts: 4, upward: false) else { return }
        setShellSwitch(optIn, to: "1")
        let pending = app.shellElement("native.settings.notificationSchedule")
        guard positionNotification("native.settings.notificationSchedule", in: app, attempts: 4) else { return }
        XCTAssertTrue(waitForShell(pending, property: "label", equals: pendingLabel))
        let recheck = app.buttons["native.settings.notificationReconcile"]
        guard positionNotification("native.settings.notificationReconcile", in: app, attempts: 8) else { return }
        let recheckReady = await waitForNativeAction(recheck, in: app)
        XCTAssertTrue(recheckReady)
        recheck.tap()
        let recheckFinished = await waitForNativeAction(recheck, in: app)
        XCTAssertTrue(recheckFinished)
        guard positionNotification("native.settings.notificationSchedule", in: app, attempts: 8, upward: false) else {
            return
        }
        XCTAssertTrue(waitForShell(pending, property: "label", equals: pendingLabel))
        let rechecked = XCTAttachment(screenshot: app.screenshot())
        rechecked.name = "Actual healthy pending readback after explicit Recheck"
        rechecked.lifetime = .keepAlways
        add(rechecked)
        let queued = XCTAttachment(screenshot: app.screenshot())
        queued.name = "Actual local daily logging pending readback"
        queued.lifetime = .keepAlways
        add(queued)
        verifyRestoredSchedule(in: app, pendingLabel: pendingLabel, off: off)
    }

    private func prepareNotificationAccount(in app: XCUIApplication) async -> XCUIElement? {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Synthetic notification account")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return nil }
        app.textFields["native.setup.opening"].typeText("0")
        let save = app.buttons["native.setup.save"]
        let ready = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("notifications", in: app)
        let optIn = app.switches["native.settings.dailyLogging"]
        guard positionNotification("native.settings.dailyLogging", in: app, attempts: 8) else { return nil }
        return optIn
    }

    private func captureInitialAuthorization(
        notRequested: String, authorized: String, in app: XCUIApplication
    ) -> Bool? {
        let authorization = app.shellElement("native.settings.notificationAuthorization")
        guard positionNotification("native.settings.notificationAuthorization", in: app, attempts: 8) else {
            return nil
        }
        XCTAssertTrue(authorization.waitForExistence(timeout: shellTimeout))
        let initial = authorization.label
        let receipt = XCTAttachment(string: initial)
        receipt.name = "Actual initial notification authorization"
        receipt.lifetime = .keepAlways; add(receipt)
        return observedFirstGrant(initial, notRequested: notRequested, authorized: authorized)
    }

    private func observedFirstGrant(_ initial: String, notRequested: String, authorized: String) -> Bool? {
        let cold = ProcessInfo.processInfo.environment["VEYRANDI_NOTIFICATION_REQUIRE_FIRST_GRANT"]
        guard cold == nil || cold == "1" else {
            XCTFail("The cold notification qualification flag must be absent or exactly 1.")
            return nil
        }
        guard initial == notRequested || initial == authorized else {
            XCTFail("The positive notification route requires actual not-requested or authorized status.")
            return nil
        }
        if cold == "1" {
            XCTAssertEqual(initial, notRequested, "Cold qualification must fail on a previously authorized device.")
            guard initial == notRequested else { return nil }
        }
        return initial == notRequested
    }

    private func confirmExplicitAuthorization(
        _ permission: XCUIElement, firstGrant: Bool, authorized: String, in app: XCUIApplication
    ) async -> Bool {
        let permissionReady = await waitForNativeAction(permission, in: app)
        XCTAssertTrue(permissionReady)
        guard permissionReady else { return false }
        permission.tap()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        if firstGrant {
            let allow = springboard.buttons
                .matching(NSPredicate(format: "label IN %@", ["Allow", "Разрешить"])).firstMatch
            let allowAppeared = allow.waitForExistence(timeout: 3)
            let alertTree = XCTAttachment(string: springboard.debugDescription)
            alertTree.name = "Actual first-grant system alert hierarchy"
            alertTree.lifetime = .keepAlways; add(alertTree)
            let alertImage = XCTAttachment(screenshot: springboard.screenshot())
            alertImage.name = "Actual first-grant system alert before Allow"
            alertImage.lifetime = .keepAlways; add(alertImage)
            XCTAssertTrue(allowAppeared)
            guard allowAppeared && allow.exists else { return false }
            allow.tap()
        } else {
            let alert = XCTNSPredicateExpectation(
                predicate: NSPredicate(format: "exists == true"), object: springboard.alerts.firstMatch)
            alert.isInverted = true
            let result = await XCTWaiter.fulfillment(of: [alert], timeout: 3)
            let observation = XCTAttachment(string: "Actual already-authorized alert-window result: \(result.rawValue)")
            observation.name = "Actual already-authorized permission command prompt window"
            observation.lifetime = .keepAlways; add(observation)
            XCTAssertEqual(result, .completed, "An already-authorized command must not show another system prompt.")
            guard result == .completed else { return false }
        }
        let confirmed = waitForShell(
            app.shellElement("native.settings.notificationAuthorization"), property: "label", equals: authorized)
        XCTAssertTrue(confirmed)
        return confirmed
    }

    private func verifyRestoredSchedule(in app: XCUIApplication, pendingLabel: String, off: String) {
        let optIn = app.shellElement("native.settings.dailyLogging")
        let pending = app.shellElement("native.settings.notificationSchedule")
        app.terminate(); app.launch()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        openSettingsPage("notifications", in: app)
        guard positionNotification("native.settings.dailyLogging", in: app, attempts: 8) else { return }
        XCTAssertTrue(waitForShell(optIn, property: "value", equals: "1"))
        guard positionNotification("native.settings.notificationSchedule", in: app, attempts: 8) else { return }
        XCTAssertTrue(waitForShell(pending, property: "label", equals: pendingLabel))
        guard positionNotification("native.settings.dailyLogging", in: app, attempts: 4, upward: false) else { return }
        setShellSwitch(optIn, to: "0")
        guard positionNotification("native.settings.notificationSchedule", in: app, attempts: 4) else { return }
        XCTAssertTrue(waitForShell(pending, property: "label", equals: off))
    }
    private let notificationRowOrder = [
        "native.settings.dailyLogging", "native.settings.dailyLoggingTime", "native.settings.dailyLoggingZone",
        "native.settings.saveDailyLogging", "native.settings.notificationAuthorization",
        "native.settings.notificationSchedule", "native.settings.pendingDailyTime", "native.settings.pendingDailyZone",
        "native.settings.notificationPermission", "native.settings.notificationReconcile",
    ]

    private func positionNotification(
        _ identifier: String, in app: XCUIApplication, attempts: Int, upward: Bool = true
    ) -> Bool {
        let control = app.shellElement(identifier)
        var positioned = false
        for attempt in 0...attempts {
            guard let viewport = notificationViewport(in: app) else { break }
            let frame = control.exists ? control.frame : .null
            let contained = validNotificationFrame(frame) && viewport.contains(frame)
            let tapContained = contained && viewport.contains(notificationTapPoint(control))
            if tapContained && control.isHittable {
                positioned = true
                break
            }
            guard attempt < attempts else { break }
            let moveUp: Bool
            let distance: CGFloat
            if control.exists {
                moveUp = control.frame.midY > viewport.midY
                let overflow = moveUp ? control.frame.maxY - viewport.maxY : viewport.minY - control.frame.minY
                distance = min(viewport.height * 0.35, max(viewport.height * 0.15, overflow))
            } else {
                let index = notificationRowOrder.firstIndex(of: identifier)
                let later = index.map { Array(notificationRowOrder.dropFirst($0 + 1)) } ?? []
                let anchor = later.map { app.shellElement($0) }.first(where: { $0.exists })
                moveUp = anchor.map { $0.frame.minY > viewport.maxY } ?? upward
                distance = viewport.height * 0.25
            }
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
        captureNotificationPosition(control, in: app, phase: "positioning boundary · \(identifier)")
        if !positioned { XCTFail("The complete notification control and original tap point must be unobscured.") }
        return positioned
    }

    private func notificationViewport(in app: XCUIApplication) -> CGRect? {
        let owners = app.collectionViews.containing(NSPredicate(format: "identifier IN %@", notificationRowOrder))
        let bars = app.navigationBars.containing(.button, identifier: "shell.sheet.close")
        guard owners.count == 1, bars.count == 1 else { return nil }
        let scroll = owners.firstMatch
        guard scroll.exists else { return nil }
        let window = app.windows.firstMatch.frame
        let content = scroll.frame
        let navigation = bars.firstMatch.frame
        guard [window, content, navigation].allSatisfy(validNotificationFrame), window.intersects(navigation) else {
            return nil
        }
        let visible = content.intersection(window)
        guard validNotificationFrame(visible) else { return nil }
        let top = max(visible.minY, navigation.maxY)
        let viewport = CGRect(x: visible.minX, y: top, width: visible.width, height: visible.maxY - top)
        return validNotificationFrame(viewport) ? viewport : nil
    }

    private func validNotificationFrame(_ frame: CGRect) -> Bool {
        !frame.isNull && !frame.isInfinite && frame.size.width > 0 && frame.size.height > 0
            && [frame.minX, frame.minY, frame.maxX, frame.maxY, frame.size.width, frame.size.height].allSatisfy(
                \.isFinite)
    }

    private func notificationTapPoint(_ control: XCUIElement) -> CGPoint {
        CGPoint(
            x: control.frame.minX + control.frame.width * (control.elementType == .switch ? 0.92 : 0.5),
            y: control.frame.midY)
    }

    private func captureNotificationPosition(_ control: XCUIElement, in app: XCUIApplication, phase: String) {
        let exists = control.exists
        let frame = exists ? String(describing: control.frame) : "absent"
        let collections = app.collectionViews.allElementsBoundByIndex.map { String(describing: $0.frame) }
        let viewport = notificationViewport(in: app).map { String(describing: $0) } ?? "absent"
        let tapPoint = exists ? String(describing: notificationTapPoint(control)) : "absent"
        let navigation = app.navigationBars.allElementsBoundByIndex.map { String(describing: $0.frame) }
        let geometry = XCTAttachment(
            string: "phase: \(phase); exists: \(exists); frame: \(frame); "
                + "window: \(app.windows.firstMatch.frame); safe viewport: \(viewport); "
                + "collections: \(collections); navigation: \(navigation); original tap: \(tapPoint)\n\n"
                + app.debugDescription
        )
        let name = "Notification control position · \(phase)"
        geometry.name = name
        geometry.lifetime = .keepAlways
        add(geometry)
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = name + " screenshot"
        screen.lifetime = .keepAlways
        add(screen)
    }

}
