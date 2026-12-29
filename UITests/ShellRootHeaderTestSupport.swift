import UIKit
import XCTest

enum ShellPeriodMove {
    case earlier(fromIndex: Int)
    case current(label: String = "Current month")
    case month(year: String, name: String)
}

extension ShellRoot {
    var periodIdentifier: String? {
        switch self {
        case .overview: "native.overview.period"
        case .transactions: "native.transactions.month"
        case .analytics: "native.analytics.period"
        case .planning, .capital: nil
        }
    }
}

@MainActor
extension XCTestCase {
    @discardableResult
    func movePeriod(
        _ identifier: String, _ move: ShellPeriodMove, expecting value: String? = nil, in app: XCUIApplication
    ) -> Bool {
        let selected = app.buttons[identifier]
        guard selected.waitForExistence(timeout: shellTimeout) else {
            XCTFail("The selected period \(identifier) must exist.")
            return false
        }
        let before = selected.value as? String ?? ""
        switch move {
        case .earlier(let index):
            let earlier = app.buttons["\(identifier).\(index + 1)"]
            guard earlier.waitForExistence(timeout: shellTimeout) else {
                XCTFail("The earlier period \(identifier).\(index + 1) must exist.")
                return false
            }
            earlier.tap()
        case .current(let label):
            selected.tap()
            guard tapPeriodMenuEntry(label, in: app) else { return false }
        case .month(let year, let name):
            selected.tap()
            guard tapPeriodMenuEntry(year, in: app), tapPeriodMenuEntry(name, in: app) else { return false }
        }
        let predicate =
            value.map { NSPredicate(format: "value == %@", $0) } ?? NSPredicate(format: "value != %@", before)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: selected)
        let changed = XCTWaiter.wait(for: [expectation], timeout: shellTimeout) == .completed
        XCTAssertTrue(changed, "The value of \(identifier) must change after \(move); it was \(before).")
        return changed
    }

    func menuEntry(_ label: String, in app: XCUIApplication) -> XCUIElement? {
        let entry = app.buttons.matching(
            NSPredicate(
                format: "label == %@ AND NOT (identifier MATCHES %@)", label,
                #"native\.(overview\.period|transactions\.month|analytics\.period)\.[0-9]+"#)
        ).firstMatch
        return entry.waitForExistence(timeout: shellTimeout) ? entry : nil
    }

    private func tapPeriodMenuEntry(_ label: String, in app: XCUIApplication) -> Bool {
        guard let entry = menuEntry(label, in: app) else {
            XCTFail("The period menu must show \"\(label)\".")
            return false
        }
        entry.tap()
        return true
    }

    func assertNativeAvatarOpensSettings(_ root: ShellRoot, russian: Bool, in app: XCUIApplication) -> Bool {
        let avatars = app.buttons.matching(identifier: "shell.toolbar.avatar")
        let avatar = revealRootTop(in: app)
        guard avatar.waitForExistence(timeout: shellTimeout) else {
            captureNativeHeader(avatar, root: root, in: app, name: "Avatar absent on \(root)")
            XCTFail("The avatar must show in the navigation bar of \(root).")
            return false
        }
        XCTAssertEqual(avatars.count, 1, "Each selected root must have one avatar.")
        XCTAssertTrue(app.windows.firstMatch.frame.contains(avatar.frame))
        XCTAssertTrue(avatar.isHittable)
        XCTAssertEqual(avatar.label, russian ? "Настройки · Личное" : "Settings · Personal")
        XCTAssertFalse(
            app.shellElement("shell.space.menu").exists, "No root shows a space menu below its large title.")
        captureNativeHeader(avatar, root: root, in: app, name: "Avatar on \(root)")
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        XCTAssertTrue(app.shellElement("shell.settings.amounts").waitForExistence(timeout: shellTimeout))
        closeShellSheet(in: app)
        XCTAssertTrue(shellTabButton(root, in: app).isSelected, "Settings must preserve the selected root.")
        XCTAssertTrue(app.shellElement(root.containerIdentifier).exists)
        return true
    }

    func positionNativeRootControl(
        _ header: XCUIElement, root: ShellRoot, in app: XCUIApplication, towardEndWhenAbsent: Bool = false
    ) -> Bool {
        let scale = XCUIScreen.main.screenshot().image.scale
        var previousMovementMadeNoProgress = false
        var lostTravel: CGFloat?
        var feedbackViewport: CGRect?
        var feedbackTarget: CGRect?
        for movement in 0...12 {
            guard scale.isFinite, scale > 0, let viewport = nativeHeaderViewport(root, in: app) else { break }
            let window = app.windows.firstMatch
            let viewportPixels = ShellTextReading.pixelFrame(viewport, scale: scale)
            let windowPixels = ShellTextReading.pixelFrame(window.frame, scale: scale)
            let positioned = nativeRootControlIsPositioned(
                header, viewport: viewport, window: window.frame,
                windowPixels: windowPixels, scale: scale)
            if positioned { return true }
            guard movement < 12, viewport.height > 88 else { break }
            let maximumDistance = viewport.height - 22 - 1 / scale
            let periodRow = root.periodIdentifier.map { app.buttons[$0].firstMatch }
            let atStart =
                periodRow.map {
                    $0.exists && $0.frame.minY >= viewport.minY - 1 / scale && $0.frame.minY < viewport.maxY
                } ?? false
            var upward = towardEndWhenAbsent || (!header.exists && atStart)
            var targetBefore: CGRect?
            var overflow = maximumDistance
            if header.exists {
                let observed = header.frame
                targetBefore = observed
                guard let correction = ShellRootPanGeometry.verticalCorrection(target: observed, in: viewport)
                else { break }
                upward = correction.upward
                overflow = correction.overflow
            }
            let targetBeforePixels = targetBefore.map { ShellTextReading.pixelFrame($0, scale: scale) }
            let calibrationMatches =
                feedbackViewport == viewportPixels && nativeRootPanTargetsMatch(feedbackTarget, targetBeforePixels)
            let calibratedLoss = calibrationMatches ? lostTravel : nil
            let distance =
                calibrationMatches && previousMovementMadeNoProgress
                ? maximumDistance : min(calibratedLoss.map { overflow + $0 } ?? max(overflow, 44), maximumDistance)
            guard overflow > 0,
                let startTarget = ShellRootPanGeometry.startTarget(viewport: viewport, upward: upward)
            else { break }
            let startY = startTarget.midY
            let endPoint = CGPoint(x: viewport.midX, y: startY + (upward ? -distance : distance))
            guard distance > 0, viewport.contains(startTarget), viewport.contains(endPoint),
                window.frame.contains(startTarget), window.frame.contains(endPoint)
            else { break }
            let start = window.coordinate(withNormalizedOffset: .zero).withOffset(
                CGVector(dx: viewport.midX - window.frame.minX, dy: startY - window.frame.minY))
            let started = ProcessInfo.processInfo.systemUptime
            start.press(
                forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: upward ? -distance : distance)),
                withVelocity: .slow, thenHoldForDuration: 0.1)
            let returned = ProcessInfo.processInfo.systemUptime
            let targetAfter = header.exists ? header.frame : nil
            let viewportAfter = nativeHeaderViewport(root, in: app)
            let targetAfterPixels = targetAfter.map { ShellTextReading.pixelFrame($0, scale: scale) }
            let viewportAfterPixels = viewportAfter.map { ShellTextReading.pixelFrame($0, scale: scale) }
            let feedback = nativeRootPanFeedback(
                before: targetBeforePixels, after: targetAfterPixels,
                viewportStable: viewportAfterPixels == viewportPixels,
                upward: upward, requested: distance, scale: scale)
            lostTravel = feedback.lostTravel
            previousMovementMadeNoProgress = feedback.noProgress
            feedbackViewport = viewportAfterPixels
            feedbackTarget = targetAfterPixels
            let targetIdentifier = header.exists ? header.identifier : "unrealized control"
            let observation = XCTAttachment(
                string: "root: \(root); movement: \(movement + 1)/12; target: \(targetIdentifier)\n"
                    + "target before: \(String(describing: targetBefore)); viewport before: \(viewport)\n"
                    + "start: (\(viewport.midX), \(startY)); signed distance: \(upward ? -distance : distance)\n"
                    + "actual distance: \(String(describing: feedback.actualDistance)); "
                    + "measured lost travel: \(String(describing: lostTravel)); "
                    + "used lost travel: \(String(describing: calibratedLoss))\n"
                    + "uptime before: \(started); command returned: \(returned); elapsed: \(returned - started)\n"
                    + "target after: \(String(describing: targetAfter)); "
                    + "viewport after: \(String(describing: viewportAfter)); "
                    + "geometry captured uptime: \(ProcessInfo.processInfo.systemUptime)")
            observation.name = "Native drag observation \(movement + 1)"
            observation.lifetime = .keepAlways
            add(observation)
        }
        captureNativeHeader(header, root: root, in: app, name: "Unpositioned native space header")
        XCTFail("The complete root control must be reachable within twelve native scroll movements.")
        return false
    }

    private func nativeRootPanTargetsMatch(_ before: CGRect?, _ after: CGRect?) -> Bool {
        guard let before, let after else { return false }
        return before.minX == after.minX && before.size == after.size
    }

    private func nativeRootPanFeedback(
        before: CGRect?, after: CGRect?, viewportStable: Bool, upward: Bool, requested: CGFloat, scale: CGFloat
    ) -> (lostTravel: CGFloat?, noProgress: Bool, actualDistance: CGFloat?) {
        guard viewportStable, nativeRootPanTargetsMatch(before, after), let before, let after else {
            return (nil, false, nil)
        }
        let actual = (upward ? before.minY - after.minY : after.minY - before.minY) / scale
        guard actual.isFinite else { return (nil, false, nil) }
        if actual <= 0 { return (nil, true, actual) }
        guard actual <= requested else { return (nil, false, actual) }
        return (requested - actual, false, actual)
    }

    private func nativeRootControlIsPositioned(
        _ header: XCUIElement, viewport: CGRect, window: CGRect,
        windowPixels: CGRect, scale: CGFloat
    ) -> Bool {
        guard header.exists else { return false }
        let frame = header.frame
        guard !frame.isEmpty, !frame.isNull, !frame.isInfinite,
            [frame.minX, frame.minY, frame.maxX, frame.maxY].allSatisfy(\.isFinite)
        else { return false }
        let pixels = ShellTextReading.pixelFrame(frame, scale: scale)
        let barEdge = CGRect(
            x: viewport.minX, y: viewport.minY - 1 / scale, width: viewport.width, height: viewport.height + 1 / scale)
        let barEdgePixels = ShellTextReading.pixelFrame(barEdge, scale: scale)
        return ShellRootPanGeometry.contains(frame, in: barEdge, scale: scale)
            && ShellRootPanGeometry.contains(frame, in: window, scale: scale)
            && barEdgePixels.contains(pixels) && windowPixels.contains(pixels) && header.isHittable
    }

    func nativeHeaderViewport(_ root: ShellRoot, in app: XCUIApplication) -> CGRect? {
        let scroll = app.shellElement(root.containerIdentifier)
        let bars = app.navigationBars.matching(NSPredicate(format: "identifier IN %@", root.titles as NSArray))
        guard scroll.exists, bars.count == 1 else { return nil }
        let content = scroll.frame.intersection(app.windows.firstMatch.frame)
        guard !content.isEmpty, !content.isNull else { return nil }
        var (left, right) = (content.minX, content.maxX)
        var top = max(content.minY, bars.firstMatch.frame.maxY)
        var bottom = content.maxY
        for bar in app.tabBars.allElementsBoundByIndex where content.intersects(bar.frame) {
            let frame = bar.frame.intersection(content)
            if frame.width >= frame.height {
                if frame.midY >= content.midY { bottom = min(bottom, frame.minY) } else { top = max(top, frame.maxY) }
            } else if frame.midX < content.midX {
                left = max(left, frame.maxX)
            } else {
                right = min(right, frame.minX)
            }
        }
        let keyboard = app.keyboards.firstMatch
        if keyboard.exists && content.intersects(keyboard.frame) { bottom = min(bottom, keyboard.frame.minY) }
        guard right - left > 16, bottom - top > 16 else { return nil }
        return CGRect(x: left, y: top, width: right - left, height: bottom - top)
    }

    func captureNativeHeader(_ header: XCUIElement, root: ShellRoot, in app: XCUIApplication, name: String) {
        let facts = XCTAttachment(
            string: "root: \(root); control: \(header.exists ? String(describing: header.frame) : "absent"); "
                + "viewport: \(String(describing: nativeHeaderViewport(root, in: app)))\n\n\(app.debugDescription)")
        facts.name = name + " geometry"; facts.lifetime = .keepAlways; add(facts)
        let screenshot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        screenshot.name = name; screenshot.lifetime = .keepAlways; add(screenshot)
    }

}
@MainActor
final class ShellDemoHeaderTests: XCTestCase {
    func testEnglishExampleHeaderAndSearchPreserveTheExistingExit() async {
        restoreShellPortrait()
        addTeardownBlock { restoreShellPortrait() }
        await assertNativeDemoHeaderSearch(arguments: ShellLaunch.english, russian: false)
    }

    func testRussianLargestExampleHeaderAndSearchPreserveTheExistingExit() async {
        executionTimeAllowance = 1200
        restoreShellPortrait()
        addTeardownBlock { restoreShellPortrait() }
        await assertNativeDemoHeaderSearch(arguments: ShellLaunch.russian + ShellLaunch.largestText, russian: true)
    }

    func testArabicTitleNoticeAndPeriodStartOnOneEdge() {
        let app = launchShell(ShellLaunch.arabic + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        for root in [ShellRoot.overview, .planning, .capital, .analytics, .transactions] {
            selectShellRoot(root, in: app)
            assertHeaderStartsOnTitleEdge(root, in: app)
        }
        let month = "native.transactions.month"
        for index in [1, 3, 4] {
            guard movePeriod(month, .earlier(fromIndex: index), in: app) else { return }
        }
        XCTAssertFalse(app.buttons["\(month).6"].exists, "April must be the oldest month of the example.")
        assertHeaderStartsOnTitleEdge(.transactions, in: app)
        guard UIDevice.current.userInterfaceIdiom == .pad else { return }
        addTeardownBlock { restoreShellPortrait() }
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(waitForShellWindow(in: app, landscape: true))
        if app.shellElement("shell.sidebar.space").exists { app.shellSidebarToggle().tap() }
        selectShellRoot(.overview, in: app)
        assertHeaderStartsOnTitleEdge(.overview, in: app)
    }

    private func assertHeaderStartsOnTitleEdge(_ root: ShellRoot, in app: XCUIApplication) {
        if let identifier = root.periodIdentifier {
            let others = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "\(identifier)."))
            XCTAssertTrue(
                others.firstMatch.waitForExistence(timeout: shellTimeout),
                "The row of \(root) must show the other periods.")
        }
        assertTitleEdge(of: root, notice: app.staticTexts["native.overview.demo.label"].firstMatch, in: app)
    }
}

@MainActor
extension XCTestCase {
    private func largeTitle(of root: ShellRoot, in app: XCUIApplication) -> XCUIElement {
        app.navigationBars.staticTexts.matching(NSPredicate(format: "label IN %@", root.titles)).firstMatch
    }

    func assertOneMarginAtEachSide(_ root: ShellRoot, in app: XCUIApplication) {
        assertTitleEdge(of: root, in: app)
        guard root != .overview else { return }
        let title = largeTitle(of: root, in: app)
        let window = app.windows.firstMatch.frame
        let margin: CGFloat = window.width >= 414 ? 20 : 16
        let isArabic = app.launchArguments.contains(ShellLaunch.arabic[1])
        let column = root == .transactions ? window.width : 720
        let splits = [ShellRoot.planning, .capital, .analytics].contains(root)
        var cards: [CGRect] = []
        var middle: CGFloat = 0
        var twoColumns = false
        let result = pollUntil {
            let header = root.periodIdentifier.map { app.buttons[$0].frame } ?? .null
            cards = app.cells.allElementsBoundByIndex.map(\.frame)
                .filter { $0.width > 300 && window.intersects($0) && !header.intersects($0) }
            let edges = title.frame
            let start = isArabic ? window.minX + margin : edges.minX
            let end = isArabic ? edges.maxX : window.maxX - margin
            middle = (start + end) / 2
            twoColumns = splits && end - start >= 2 * 380 + 20
            guard !cards.isEmpty else { return false }
            guard twoColumns else { return cards.allSatisfy { abs($0.midX - middle) <= 1 && $0.width <= column } }
            let half = (end - start - 20) / 2 + 1
            let secondary = app.descendants(matching: .any)
                .matching(NSPredicate(format: "identifier ENDSWITH %@", ".secondary")).firstMatch
            return secondary.exists && abs(secondary.frame.midX - window.midX) > 1
                && cards.allSatisfy { card in
                    card.width <= half && (abs(card.minX - start) <= 1 || abs(card.maxX - end) <= 1)
                }
        }
        let place = twoColumns ? "fill two columns between the margins" : "have their middle at \(middle)"
        XCTAssertEqual(result, .completed, "\(root): the cards must \(place): \(cards).")
    }

    func assertTitleEdge(of root: ShellRoot, notice: XCUIElement? = nil, in app: XCUIApplication) {
        let title = largeTitle(of: root, in: app)
        let period = root.periodIdentifier.map { app.buttons[$0].staticTexts.firstMatch }
        let header = [notice, period].compactMap(\.self)
        XCTAssertTrue(title.waitForExistence(timeout: shellTimeout), "\(root) must show its large title.")
        let isArabic = app.launchArguments.contains(ShellLaunch.arabic[1])
        let edge = { (element: XCUIElement) in isArabic ? element.frame.maxX : element.frame.minX }
        let aligned = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in
                header.allSatisfy { $0.exists && abs(edge($0) - edge(title)) <= 1 }
            }, object: nil)
        XCTAssertEqual(
            XCTWaiter.wait(for: [aligned], timeout: shellTimeout), .completed,
            "\(root): title \(title.frame), notice and period \(header.map(\.frame)).")
    }

    func assertNativeDemoHeaderSearch(arguments: [String], russian: Bool) async {
        let arguments = arguments + ["-native-test-store", UUID().uuidString, "-native-test-demo"]
        let app = launchShell(arguments)
        let banner = app.staticTexts["native.overview.demo.label"]
        XCTAssertTrue(banner.waitForExistence(timeout: shellTimeout), "The isolated real example must load.")
        for landscape in [false, true] {
            if landscape {
                restartShell(app, arguments)
                XCTAssertTrue(banner.waitForExistence(timeout: shellTimeout), "The same isolated example must reload.")
            }
            XCUIDevice.shared.orientation = landscape ? .landscapeLeft : .portrait
            XCTAssertTrue(waitForShellWindow(in: app, landscape: landscape))
            guard assertDemoRoots(app, banner: banner, russian: russian) else { return }
            guard
                await assertDemoSearch(
                    app, banner: banner, russian: russian,
                    largest: arguments.contains("UICTContentSizeCategoryAccessibilityXXXL"))
            else { return }
        }
        await assertDemoActualExitAndRelaunch(app, banner: banner, arguments: arguments)
    }
}

@MainActor
private extension XCTestCase {
    func assertDemoActualExitAndRelaunch(_ app: XCUIApplication, banner: XCUIElement, arguments: [String]) async {
        selectShellRoot(.overview, in: app)
        let scroll = app.scrollViews["native.accounts"].firstMatch
        revealExampleNotice(banner, in: scroll, of: app)
        guard exampleNoticeIsAvailable(banner, in: app) else { return }
        let startOwn = app.buttons["native.overview.demo.startOwn"]
        if !startOwn.exists {
            let details = nativeDemoDisclosure(in: app)
            details.tap()
            XCTAssertTrue(startOwn.waitForExistence(timeout: shellTimeout))
            guard exampleNoticeIsAvailable(startOwn, in: app) else { return }
            captureNativeHeader(startOwn, root: .overview, in: app, name: "Example notice shows the existing exit")
            dismissExampleNoticeMenu(in: app)
            XCTAssertTrue(startOwn.waitForNonExistence(timeout: shellTimeout))
            guard exampleNoticeIsAvailable(banner, in: app) else { return }
            details.tap()
        }
        XCTAssertTrue(startOwn.waitForExistence(timeout: shellTimeout))
        guard exampleNoticeIsAvailable(startOwn, in: app) else { return }
        let ready = await waitForNativeAction(startOwn, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        captureNativeHeader(startOwn, root: .overview, in: app, name: "Existing example exit remains actionable")
        startOwn.tap()
        XCTAssertTrue(app.buttons["native.setup.color.slate"].waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(banner.waitForNonExistence(timeout: shellTimeout))
        restartShell(app, arguments)
        XCTAssertTrue(app.buttons["native.setup.color.slate"].waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(banner.exists, "The real personal-setup exit must survive relaunch.")
        restoreShellPortrait()
        XCTAssertTrue(waitForShellWindow(in: app, landscape: false))
    }

    func assertDemoRoots(_ app: XCUIApplication, banner: XCUIElement, russian: Bool) -> Bool {
        for root in ShellRoot.allCases {
            selectShellRoot(root, in: app)
            XCTAssertTrue(app.shellElement(root.containerIdentifier).waitForExistence(timeout: shellTimeout))
            guard materializeNativeBodyElement(app.shellElement(root.acceptedContentIdentifier), root: root, in: app)
            else { return false }
            XCTAssertTrue(app.shellElement(root.acceptedContentIdentifier).waitForExistence(timeout: shellTimeout))
            guard assertNativeAvatarOpensSettings(root, russian: russian, in: app) else { return false }
            if let periodIdentifier = root.periodIdentifier {
                let periods = app.buttons.matching(identifier: periodIdentifier)
                guard positionNativeRootControl(periods.firstMatch, root: root, in: app) else { return false }
                XCTAssertEqual(periods.count, 1, "The example must keep exactly one period row on \(root).")
            }
            let container = app.shellElement(root.containerIdentifier)
            revealExampleNotice(banner, in: container, of: app)
            guard exampleNoticeIsAvailable(banner, in: app) else { return false }
            let notices = app.staticTexts.matching(identifier: "native.overview.demo.label").count
            XCTAssertEqual(notices, 1, "Each root holds one example notice: \(root).")
            captureNativeHeader(banner, root: root, in: app, name: "Example notice and period row on \(root)")
        }
        return true
    }

    func assertDemoSearch(_ app: XCUIApplication, banner: XCUIElement, russian: Bool, largest: Bool) async -> Bool {
        selectShellRoot(.transactions, in: app)
        let period = app.shellElement("native.transactions.month")
        XCTAssertTrue(period.waitForExistence(timeout: shellTimeout))
        guard positionNativeRootControl(period, root: .transactions, in: app) else { return false }
        XCTAssertTrue(period.isHittable)
        app.shellElement("shell.toolbar.search").tap()
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(period.waitForNonExistence(timeout: shellTimeout), "The period row hides during Search.")
        XCTAssertFalse(banner.exists, "The example notice hides during Search.")
        let query = russian ? "30,80" : "30.80"
        let field = app.searchFields.firstMatch
        let closeLabel = russian ? "Закрыть" : "close"
        let close = app.navigationBars.buttons.matching(NSPredicate(format: "label ==[c] %@", closeLabel))
        XCTAssertEqual(close.count, 1)
        let activeCloseReady = await waitForNativeAction(close.firstMatch, in: app)
        XCTAssertTrue(activeCloseReady); guard activeCloseReady else { return false }
        XCTAssertTrue(close.firstMatch.isHittable)
        field.typeText(query)
        XCTAssertEqual(field.value as? String, query)
        captureNativeHeader(field, root: .transactions, in: app, name: "Typed example query before native submission")
        field.typeText("\n")
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        guard assertDemoSearchContext(app, query: query, captureFacts: true) else { return false }
        guard await assertDemoRecordOpens(app, query: query, russian: russian) else { return false }
        if largest {
            captureNativeHeader(
                app.recordRows.firstMatch, root: .transactions, in: app,
                name: "Complete native Search result readout")
        }
        XCTAssertTrue(app.searchFields.firstMatch.exists, "The submitted Search query must remain available.")
        guard assertDemoSearchContext(app, query: query) else { return false }
        return await assertDemoCloseAndReopen(app, query: query, russian: russian)
    }

    func assertDemoSearchContext(_ app: XCUIApplication, query: String, captureFacts: Bool = false) -> Bool {
        let identifier = "native.transaction.76657972-616E-4469-8076-000000000084"
        let record = app.buttons[identifier]
        guard positionNativeRootControl(record, root: .transactions, in: app, towardEndWhenAbsent: true) else {
            return false
        }
        let facts = record.staticTexts.allElementsBoundByIndex
        XCTAssertEqual(facts.count, 3, "The sample row must retain its purpose, amount and complete date.")
        guard facts.count == 3 else { return false }
        for fact in facts {
            guard positionNativeRootControl(fact, root: .transactions, in: app) else { return false }
            XCTAssertFalse(fact.label.isEmpty)
            if captureFacts {
                captureNativeHeader(
                    fact, root: .transactions, in: app, name: "Complete matching record fact: " + fact.label)
            }
        }
        XCTAssertTrue(facts[1].label.contains(query), "The matching row must retain the searched amount.")
        let exists = record.waitForExistence(timeout: shellTimeout)
        let actualQuery = app.searchFields.firstMatch.value as? String
        let count = app.recordRows.count
        let selected = shellTabButton(.transactions, in: app).isSelected
        let retained = exists && actualQuery == query && count == 1 && selected
        if !retained {
            captureNativeHeader(record, root: .transactions, in: app, name: "Submitted example Search context mismatch")
        }
        XCTAssertTrue(exists, "The same real sample record must remain in the query result.")
        XCTAssertEqual(actualQuery, query, "Native interaction must retain the exact submitted query.")
        XCTAssertEqual(count, 1, "The unique amount query must retain exactly one real record.")
        XCTAssertTrue(selected, "Native interaction must keep Transactions selected.")
        return retained
    }

    func assertDemoRecordOpens(_ app: XCUIApplication, query: String, russian: Bool) async -> Bool {
        let record = app.buttons["native.transaction.76657972-616E-4469-8076-000000000084"]
        guard positionNativeRootControl(record, root: .transactions, in: app, towardEndWhenAbsent: true) else {
            return false
        }
        let original = record.staticTexts.allElementsBoundByIndex.map(\.label)
        XCTAssertTrue(record.isEnabled)
        guard record.isEnabled else { return false }
        let detail = app.collectionViews["native.transaction.detail"]
        let besideList = detail.exists
        record.tap()
        XCTAssertTrue(detail.waitForExistence(timeout: shellTimeout))
        guard detail.exists else { return false }
        let summary = app.shellElement("native.transaction.summary")
        for _ in 0..<8 {
            guard !summary.exists else { break }
            detail.swipeUp()
        }
        XCTAssertTrue(summary.exists)
        let opened = summary.staticTexts.allElementsBoundByIndex.map(\.label)
        XCTAssertEqual(opened.count, original.count, "Opening the matching record must retain all three facts.")
        XCTAssertEqual(Array(opened.prefix(2)), Array(original.prefix(2)), "The purpose and the amount must stay.")
        if let line = opened.last, let account = original.last {
            XCTAssertTrue(
                line.hasPrefix(account + " · ") && line.contains("2026"),
                "The record page must keep the account and add the date: \(line)")
        }
        captureNativeHeader(summary, root: .transactions, in: app, name: "Opened matching native record")
        let bar = app.navigationBars[russian ? "Запись" : "Record"]
        let back = bar.buttons.matching(
            NSPredicate(
                format: "label IN %@", russian ? ["Операции", "Назад"] : ["Transactions", "Back"]))
        if besideList {
            XCTAssertEqual(back.count, 0, "A record beside the list has no Back command.")
            XCTAssertTrue(record.isSelected, "The list must show which record is open beside it.")
            return assertDemoSearchContext(app, query: query)
        }
        XCTAssertEqual(back.count, 1)
        guard back.count == 1 else { return false }
        let ready = await waitForNativeAction(back.firstMatch, in: app)
        XCTAssertTrue(ready); guard ready else { return false }
        back.firstMatch.tap()
        XCTAssertTrue(detail.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(app.searchFields.firstMatch.value as? String, query)
        XCTAssertTrue(shellTabButton(.transactions, in: app).isSelected)
        return assertDemoSearchContext(app, query: query)
    }

    func revealExampleNotice(_ label: XCUIElement, in container: XCUIElement, of app: XCUIApplication) {
        let control = app.buttons.containing(.staticText, identifier: "native.overview.demo.label").firstMatch
        for _ in 0..<8 where ![label, control].contains(where: { $0.exists && $0.isHittable }) { container.swipeDown() }
    }

    func exampleNoticeIsAvailable(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        let present = element.waitForExistence(timeout: shellTimeout)
        let accessory = app.shellElement("shell.rootNotice")
        XCTAssertTrue(accessory.exists, "The root must hold the example notice.")
        let label = element.identifier == "native.overview.demo.label"
        let control = app.buttons.containing(.staticText, identifier: "native.overview.demo.label").firstMatch
        let available =
            present && accessory.exists && app.windows.firstMatch.frame.contains(element.frame)
            && (!label || accessory.frame.intersects(element.frame))
            && (element.isHittable || (label && control.exists && control.isHittable))
        XCTAssertTrue(available, "The example notice must be available at the top of the root.")
        return available
    }

    func nativeDemoDisclosure(in app: XCUIApplication) -> XCUIElement {
        let controls = app.buttons.containing(.staticText, identifier: "native.overview.demo.label")
        let frames = controls.allElementsBoundByIndex.map(\.frame)
        XCTAssertTrue(
            !frames.isEmpty && frames.allSatisfy { $0.intersects(frames[0]) },
            "The example notice must be one control: \(frames)")
        let control = controls.firstMatch
        XCTAssertTrue(control.exists)
        XCTAssertTrue(control.isEnabled)
        XCTAssertTrue(control.isHittable)
        XCTAssertTrue(app.windows.firstMatch.frame.contains(control.frame))
        return control
    }

    func dismissExampleNoticeMenu(in app: XCUIApplication) {
        guard app.buttons["native.overview.demo.startOwn"].exists else { return }
        app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)).tap()
    }

    func focusDemoSearchForClose(_ app: XCUIApplication, query: String) -> Bool {
        let field = app.searchFields.firstMatch
        guard field.exists && field.isHittable else {
            captureNativeHeader(
                field, root: .transactions, in: app, name: "Search field unavailable after context checks")
            XCTFail("The native Search field must remain reachable for the separate Close contract.")
            return false
        }
        XCTContext.runActivity(named: "Restore native Search focus only after query and exit checks") { _ in field.tap()
        }
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement("native.transactions.month").waitForNonExistence(timeout: shellTimeout))
        let actualQuery = field.value as? String
        let selected = shellTabButton(.transactions, in: app).isSelected
        if actualQuery != query || !selected {
            captureNativeHeader(field, root: .transactions, in: app, name: "Focused Search context mismatch")
        }
        XCTAssertEqual(actualQuery, query, "Restoring native focus must retain the submitted query.")
        XCTAssertTrue(selected, "Restoring native focus must keep Transactions selected.")
        return actualQuery == query && selected
    }

    func assertDemoCloseAndReopen(
        _ app: XCUIApplication, query: String, russian: Bool
    ) async -> Bool {
        let period = app.shellElement("native.transactions.month")
        let field = app.searchFields.firstMatch
        let closeLabel = russian ? "Закрыть" : "close"
        let clearLabel = russian ? "Очистить поиск и фильтры" : "Clear search and filters"
        let close = app.navigationBars.buttons.matching(NSPredicate(format: "label ==[c] %@", closeLabel))
        guard assertDemoSearchContext(app, query: query) else { return false }
        guard focusDemoSearchForClose(app, query: query) else { return false }
        captureNativeHeader(
            close.firstMatch, root: .transactions, in: app, name: "Native Search Close before activation")
        XCTAssertEqual(close.count, 1)
        let closeReady = await waitForNativeAction(close.firstMatch, in: app)
        XCTAssertTrue(closeReady); guard closeReady else { return false }
        XCTAssertTrue(close.firstMatch.isHittable)
        close.firstMatch.tap()
        guard positionNativeRootControl(period, root: .transactions, in: app) else { return false }
        XCTAssertTrue(period.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(app.buttons.matching(identifier: "native.transactions.month").count, 1)
        XCTAssertEqual(app.staticTexts.matching(identifier: "native.overview.demo.label").count, 1)
        XCTAssertTrue(shellTabButton(.transactions, in: app).isSelected)
        captureNativeHeader(period, root: .transactions, in: app, name: "Period row restored after Search")
        let closedValue = field.exists ? field.value as? String : nil
        XCTAssertNotEqual(closedValue, query)
        XCTAssertFalse(app.buttons[clearLabel].exists)
        app.shellElement("shell.toolbar.search").tap()
        XCTAssertTrue(field.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(period.waitForNonExistence(timeout: shellTimeout), "The period row hides during Search.")
        XCTAssertNotEqual(field.value as? String, query)
        XCTAssertFalse(app.buttons[clearLabel].exists)
        field.typeText(query)
        field.typeText("\n")
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        guard assertDemoSearchContext(app, query: query) else { return false }
        guard focusDemoSearchForClose(app, query: query) else { return false }
        captureNativeHeader(
            close.firstMatch, root: .transactions, in: app, name: "Native Search Close before activation")
        XCTAssertEqual(close.count, 1)
        let reopenedCloseReady = await waitForNativeAction(close.firstMatch, in: app)
        XCTAssertTrue(reopenedCloseReady); guard reopenedCloseReady else { return false }
        XCTAssertTrue(close.firstMatch.isHittable)
        close.firstMatch.tap()
        guard positionNativeRootControl(period, root: .transactions, in: app) else { return false }
        XCTAssertTrue(period.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(app.buttons.matching(identifier: "native.transactions.month").count, 1)
        XCTAssertEqual(app.staticTexts.matching(identifier: "native.overview.demo.label").count, 1)
        XCTAssertTrue(shellTabButton(.transactions, in: app).isSelected)
        captureNativeHeader(
            period, root: .transactions, in: app, name: "Close and reopened-empty Search preserve example")
        return true
    }
}

@MainActor
extension XCTestCase {
    func materializeNativeBodyElement(_ element: XCUIElement, root: ShellRoot, in app: XCUIApplication) -> Bool {
        let scale = XCUIScreen.main.screenshot().image.scale
        guard scale.isFinite, scale > 0 else {
            XCTFail("Native scrolling requires the actual screenshot scale.")
            return false
        }
        for movement in 0...8 {
            if element.exists { return true }
            guard movement < 8, let viewport = nativeHeaderViewport(root, in: app), viewport.height > 88 else {
                break
            }
            let window = app.windows.firstMatch
            let distance = viewport.height - 22 - 1 / scale
            guard let startTarget = ShellRootPanGeometry.startTarget(viewport: viewport, upward: true) else {
                break
            }
            let startY = startTarget.midY
            let endPoint = CGPoint(x: viewport.midX, y: startY - distance)
            guard distance > 0, viewport.contains(startTarget), viewport.contains(endPoint),
                window.frame.contains(startTarget), window.frame.contains(endPoint)
            else { break }
            let start = window.coordinate(withNormalizedOffset: .zero).withOffset(
                CGVector(dx: viewport.midX - window.frame.minX, dy: startY - window.frame.minY))
            start.press(
                forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: -distance)),
                withVelocity: .slow, thenHoldForDuration: 0.1)
        }
        captureNativeHeader(element, root: root, in: app, name: "Unmaterialized original native body element")
        XCTFail("The original native body element must materialize within eight native List movements.")
        return false
    }
}

@MainActor
extension XCTestCase {
    func revealRootMoreItem(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        let item = app.buttons[identifier].firstMatch
        if item.exists { return item }
        let more = app.shellElement("shell.toolbar.more")
        XCTAssertTrue(more.waitForExistence(timeout: shellTimeout), "More must exist on the root.")
        recordShellMenuOrigin(in: app)
        more.tap()
        ShellMoreMenu.isScrolled = false
        let first = app.shellElement("shell.more.amounts")
        guard first.waitForExistence(timeout: shellTimeout) else { return item }
        ShellMoreMenu.anchor = first.frame
        for _ in 0..<30 {
            guard !isInRootMoreMenu(item, in: app), hasRootMoreRowBelow(in: app) else { break }
            guard dragRootMoreMenu(by: 24 - ShellMoreMenu.anchor.height, from: 1, in: app) else {
                XCTFail("The More menu must stay open while it scrolls; a drag would move the root list instead.")
                break
            }
            ShellMoreMenu.isScrolled = true
        }
        return item
    }

    private func dragRootMoreMenu(by distance: CGFloat, from fraction: CGFloat, in app: XCUIApplication) -> Bool {
        let anchor = ShellMoreMenu.anchor
        guard !anchor.isEmpty, !app.shellElement("shell.toolbar.more").exists,
            app.collectionViews.containing(ShellMoreMenu.rows).firstMatch.exists
        else { return false }
        let window = app.windows.firstMatch
        let point = CGPoint(x: anchor.midX, y: anchor.minY + anchor.height * fraction - 12 * (fraction * 2 - 1))
        let start = window.coordinate(withNormalizedOffset: .zero).withOffset(
            CGVector(dx: point.x - window.frame.minX, dy: point.y - window.frame.minY))
        start.press(
            forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance)),
            withVelocity: .slow, thenHoldForDuration: 0.2)
        return true
    }

    private func hasRootMoreRowBelow(in app: XCUIApplication) -> Bool {
        let window = app.windows.firstMatch.frame
        guard let menu = try? app.collectionViews.containing(ShellMoreMenu.rows).firstMatch.snapshot() else {
            return false
        }
        let bottom = menu.frame.intersection(window).maxY
        return NativeAXNode(menu).all(.button).contains { row in
            (row.identifier.hasPrefix("native.") || row.identifier.hasPrefix("shell.more."))
                && row.frame.maxY > bottom + 1
        }
    }

    private func isInRootMoreMenu(_ row: XCUIElement, in app: XCUIApplication) -> Bool {
        guard row.exists else { return false }
        let popup = app.collectionViews.containing(ShellMoreMenu.rows).firstMatch
        guard popup.exists else { return false }
        let visible = popup.frame.intersection(app.windows.firstMatch.frame)
        return !row.frame.isEmpty && visible.contains(row.frame.insetBy(dx: 0, dy: 4))
    }

    private func scrollRootMoreMenuToTop(in app: XCUIApplication) {
        let first = app.shellElement("shell.more.amounts")
        ShellMoreMenu.isScrolled = false
        for _ in 0..<30 {
            guard !isInRootMoreMenu(first, in: app),
                dragRootMoreMenu(by: ShellMoreMenu.anchor.height - 24, from: 0, in: app)
            else { break }
        }
    }

    func chooseRootMoreItem(
        _ identifier: String, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line
    ) {
        let item = revealRootMoreItem(identifier, in: app)
        XCTAssertTrue(item.exists, "The More menu must have \(identifier).", file: file, line: line)
        guard item.exists else { return }
        item.tap()
        ShellMoreMenu.isScrolled = false
    }

    func rootMoreItemExists(
        _ identifier: String, root: ShellRoot, in app: XCUIApplication
    ) -> Bool {
        let exists = revealRootMoreItem(identifier, in: app).exists
        closeRootMoreMenu(root: root, in: app)
        return exists
    }

    func closeRootMoreMenu(root: ShellRoot, in app: XCUIApplication) {
        if ShellMoreMenu.isScrolled { scrollRootMoreMenuToTop(in: app) }
        let amounts = app.shellElement("shell.more.amounts")
        guard amounts.exists else { return }
        dismissShellMenu(amounts, root: root, in: app)
    }
}

@MainActor
private enum ShellMoreMenu {
    static var isScrolled = false
    static var anchor = CGRect.null
    static let rows = NSPredicate(format: "identifier BEGINSWITH 'native.' OR identifier BEGINSWITH 'shell.more.'")
}
