import CoreGraphics
import Foundation
import XCTest

/// Binds the existing Goal picker and selection actions to settled native input geometry.
@MainActor
final class NativeGoalInputReflow {
    private var previous: [CGRect]?
    private var observedFrames: [CGRect]?
    private var lastGate = "not observed"
    private var snapshotError: (any Error)?

    static func selectEuros(name: String, in app: XCUIApplication, test: XCTestCase) async -> Bool {
        guard
            await wait(
                field: "native.goal.name", raw: name, control: "native.goal.currency", title: "New goal",
                in: app, test: test)
        else { return false }
        app.shellElement("native.goal.currency").tap()
        let exactEUR = NSPredicate(format: "label == %@", "EUR")
        let options = app.buttons.matching(exactEUR)
        let appeared = options.firstMatch.waitForExistence(timeout: shellTimeout)
        let windows = app.windows.containing(
            NSPredicate(format: "elementType == %lu AND label == %@", XCUIElement.ElementType.button.rawValue, "EUR"))
        let menus = currencyMenus(in: app)
        guard appeared, options.count == 1, windows.count == 1, menus.count == 1 else {
            captureCurrency(
                in: app, test: test,
                facts: "appeared/global EUR/window/menu: \(appeared)/\(options.count)/\(windows.count)/\(menus.count)")
            XCTFail("One exact native EUR Button must belong to one current currency menu and app window.")
            return false
        }
        let window = windows.firstMatch, menu = menus.firstMatch
        let windowMenus = currencyMenus(in: window), windowOptions = window.buttons.matching(exactEUR)
        let owned = menu.buttons.matching(exactEUR)
        guard windowMenus.count == 1, windowOptions.count == 1, owned.count == 1 else {
            captureCurrency(
                in: app, test: test,
                facts: "window menu/EUR/menu-owned EUR: \(windowMenus.count)/\(windowOptions.count)/\(owned.count)")
            XCTFail("The same native currency menu must own exactly one EUR choice.")
            return false
        }
        let option = owned.firstMatch, frame = option.frame
        let frames = [window.frame, menu.frame, frame]
        let ready =
            option.isEnabled && option.isHittable
            && frames.allSatisfy {
                !$0.isNull && !$0.isEmpty && !$0.isInfinite
                    && [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite)
            }
            && menus.firstMatch.frame == windowMenus.firstMatch.frame
            && options.firstMatch.frame == frame && windowOptions.firstMatch.frame == frame
            && menu.frame.intersection(window.frame).contains(frame)
        captureCurrency(
            in: app, test: test, facts: "window/menu/EUR: \(frames); same exact native option ready: \(ready)")
        XCTAssertTrue(ready, "One complete native EUR option must belong to its actual app window.")
        guard ready else { return false }
        option.tap()
        return true
    }

    private static func currencyMenus(in owner: XCUIElement) -> XCUIElementQuery {
        ["Choose currency", "EUR", "GEL", "RUB", "USD"].reduce(owner.collectionViews) { query, label in
            query.containing(
                NSPredicate(
                    format: "elementType == %lu AND label == %@", XCUIElement.ElementType.button.rawValue, label))
        }
    }

    private static func captureCurrency(in app: XCUIApplication, test: XCTestCase, facts: String) {
        let tree = XCTAttachment(string: facts + "\n\n" + app.debugDescription)
        tree.name = "Original native Goal currency menu before EUR"
        tree.lifetime = .keepAlways; test.add(tree)
        let pixels = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        pixels.name = "Original native Goal currency menu before EUR window"
        pixels.lifetime = .keepAlways; test.add(pixels)
    }

    static func wait(
        field: String, raw: String, control: String, title: String, in app: XCUIApplication, test: XCTestCase
    ) async -> Bool {
        let observation = NativeGoalInputReflow()
        let predicate = NSPredicate { _, _ in
            MainActor.assumeIsolated {
                observation.evaluate(field: field, raw: raw, control: control, title: title, in: app)
            }
        }
        let result = await XCTWaiter.fulfillment(
            of: [XCTNSPredicateExpectation(predicate: predicate, object: nil)], timeout: shellTimeout)
        let facts = XCTAttachment(
            string: "field/control: \(field)/\(control); expected raw: \(raw); waiter: \(result); "
                + "last complete frames: \(String(describing: observation.previous)); "
                + "observed frames: \(String(describing: observation.observedFrames)); gate: \(observation.lastGate); "
                + "snapshot error: \(String(reflecting: observation.snapshotError))\n\n" + app.debugDescription)
        facts.name = "Original Goal input reflow before one action"
        facts.lifetime = .keepAlways; test.add(facts)
        let pixels = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        pixels.name = "Original Goal input reflow before one action · " + control
        pixels.lifetime = .keepAlways; test.add(pixels)
        XCTAssertNil(observation.snapshotError, "An actual snapshot error must not qualify Goal input readiness.")
        XCTAssertEqual(result, .completed, "The exact Goal input must complete keyboard reflow before its one action.")
        return result == .completed && observation.snapshotError == nil
    }

    private func evaluate(
        field: String, raw: String, control: String, title: String, in app: XCUIApplication
    ) -> Bool {
        guard snapshotError == nil else { previous = nil; return false }
        observedFrames = nil
        do {
            let nodes = try app.snapshot().allDescendants
            guard let frames = completeFrames(in: nodes, field: field, raw: raw, control: control, title: title)
            else { previous = nil; return false }
            lastGate = "live field/control hittability"
            guard app.textFields.matching(identifier: field).firstMatch.isHittable,
                field == control || app.descendants(matching: .any).matching(identifier: control).firstMatch.isHittable
            else { previous = nil; return false }
            let stable = previous == frames
            previous = frames
            lastGate = stable ? "two complete equal observations" : "one complete observation"
            return stable
        } catch {
            snapshotError = error
            previous = nil
            lastGate = "snapshot error latched"
            return false
        }
    }

    private func completeFrames(
        in nodes: [any XCUIElementSnapshot], field: String, raw: String, control: String, title: String
    ) -> [CGRect]? {
        let forms = nodes.filter { $0.elementType == .collectionView && $0.identifier == "native.goal.form" }
        let bars = nodes.filter { $0.elementType == .navigationBar && $0.identifier == title }
        let fields = nodes.filter { $0.elementType == .textField && $0.identifier == field }
        let controls = nodes.filter { $0.identifier == control }
        let keyboards = nodes.filter { $0.elementType == .keyboard }
        lastGate =
            "global Form/bar/field/control/keyboard counts: "
            + "\(forms.count)/\(bars.count)/\(fields.count)/\(controls.count)/\(keyboards.count)"
        guard forms.count == 1, bars.count == 1, fields.count == 1, controls.count == 1, keyboards.count == 1
        else { return nil }
        let windows = owningWindows(in: nodes, title: title)
        lastGate = "common Window/Form/navigation ownership: \(windows.count)"
        guard windows.count == 1 else { return nil }
        let form = forms[0], input = fields[0], target = controls[0], owned = form.allDescendants
        let ownedFields = owned.filter { $0.elementType == .textField && $0.identifier == field }
        let ownedControls = owned.filter { $0.identifier == control }
        let footerID = "native.goal.inputActions"
        let footers = nodes.filter { $0.identifier == footerID }
        let windowFooters = windows[0].allDescendants.filter { $0.identifier == footerID }
        lastGate = "same-window editor footer ownership: \(footers.count)/\(windowFooters.count)"
        guard footers.count == 1, windowFooters.count == 1,
            footers[0].frame == windowFooters[0].frame
        else { return nil }
        let assistants = nodes.filter {
            $0.identifier == "SystemInputAssistantView" && !$0.frame.isEmpty
                && $0.frame.intersects(windows[0].frame)
        }
        let frames =
            [
                windows[0].frame, form.frame, bars[0].frame, keyboards[0].frame, input.frame, target.frame,
                footers[0].frame,
            ] + assistants.map(\.frame)
        observedFrames = frames
        lastGate = "Form-owned field/control counts and frames: \(ownedFields.count)/\(ownedControls.count)"
        guard ownedFields.count == 1, ownedControls.count == 1,
            ownedFields[0].frame == input.frame, ownedControls[0].frame == target.frame,
            field != control || (target.elementType == .textField && target.frame == input.frame)
        else { return nil }
        lastGate = "exact raw/enabled/finite/complete viewport"
        guard input.value as? String == raw, input.isEnabled, target.isEnabled, geometryIsComplete(frames)
        else { return nil }
        return frames
    }

    private func owningWindows(in nodes: [any XCUIElementSnapshot], title: String) -> [any XCUIElementSnapshot] {
        nodes.filter { node in
            node.elementType == .window
                && !node.chain(toFirst: { $0.elementType == .collectionView && $0.identifier == "native.goal.form" })
                    .isEmpty
                && !node.chain(toFirst: { $0.elementType == .navigationBar && $0.identifier == title }).isEmpty
        }
    }

    private func geometryIsComplete(_ frames: [CGRect]) -> Bool {
        let windowFrame = frames[0], formFrame = frames[1], barFrame = frames[2]
        let keyboardFrame = frames[3], inputFrame = frames[4], targetFrame = frames[5]
        let finite = frames.allSatisfy {
            !$0.isNull && !$0.isEmpty && !$0.isInfinite
                && [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite)
        }
        let content = formFrame.intersection(windowFrame)
        let top = max(content.minY, barFrame.maxY)
        let bottom = min(
            content.maxY, keyboardFrame.minY, frames[6].minY,
            frames.dropFirst(7).map(\.minY).min() ?? keyboardFrame.minY)
        let viewport = CGRect(x: content.minX, y: top, width: content.width, height: max(0, bottom - top))
        return finite && !content.isNull && !viewport.isEmpty
            && keyboardFrame.intersects(windowFrame) && ShellFrameContainment.contains(frames[6], in: windowFrame)
            && ShellFrameContainment.contains(frames[6], in: formFrame)
            && viewport.contains(inputFrame) && viewport.contains(targetFrame)
    }
}

@MainActor
final class NativeGoalFundingTests: XCTestCase {
    func testExplicitGoalAssignmentIsRetainedAndDoesNotMoveCash() async throws {
        try await verifyGoalFunding(arguments: ShellLaunch.english, largest: false)
    }

    func testLargestGoalInputsKeepRawAmountsAndActionsAcrossRotation() async throws {
        restoreShellPortrait()
        addTeardownBlock { restoreShellPortrait() }
        try await verifyGoalFunding(arguments: ShellLaunch.english + ShellLaunch.largestText, largest: true)
    }

    private func verifyGoalFunding(arguments: [String], largest: Bool) async throws {
        let args = arguments + ["-native-test-store", UUID().uuidString]
        let app = launchShell(args)
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let account = app.textFields["native.setup.account"]
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap(); account.typeText("Goal backing")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return }
        app.textFields["native.setup.opening"].typeText("500")
        let setupReady = await waitForNativeAction(
            app.buttons["native.setup.save"], in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(setupReady); guard setupReady else { return }
        app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        shellTabButton(.planning, in: app).tap()
        guard await openNamedGoal(aligningName: largest, in: app) else { return }
        let target = app.textFields["native.goal.amount"]
        let targetCompleted = await fillGoalAmount(
            target, prefix: "native.goal", caption: "Target amount", raw: "300", largest: largest,
            preparationMovements: 0, in: app)
        XCTAssertTrue(targetCompleted)
        guard targetCompleted else { return }
        let goalReady = await waitForNativeAction(app.buttons["native.goal.save"], in: app)
        XCTAssertTrue(goalReady); guard goalReady else { return }
        app.buttons["native.goal.save"].tap()
        XCTAssertTrue(app.shellElement("native.goal.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.goal.done"].tap()
        let row = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@ AND label == %@", "native.goal.row.", "Trip")
        ).firstMatch
        guard let savedGoalIdentifier = openSavedGoalRow(row, expectedIdentifier: nil, in: app),
            revealGoalDetailControl("native.goal.assign", matching: .button, in: app),
            let sourceMovements = await openGoalAssignmentSource(in: app)
        else { return }
        let amount = app.textFields["native.goal.assignment.amount"]
        let amountCompleted = await fillGoalAmount(
            amount, prefix: "native.goal.assignment", caption: "Assignment amount", raw: "100", largest: largest,
            preparationMovements: sourceMovements, in: app)
        XCTAssertTrue(amountCompleted)
        guard amountCompleted else { return }
        let assignmentReady = await waitForNativeAction(app.buttons["native.goal.assignment.save"], in: app)
        XCTAssertTrue(assignmentReady); guard assignmentReady else { return }
        app.buttons["native.goal.assignment.save"].tap()
        XCTAssertTrue(app.shellElement("native.goal.assignment.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.goal.assignment.done"].tap()
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.planning, in: app).tap()
        guard openSavedGoalRow(row, expectedIdentifier: savedGoalIdentifier, in: app) != nil else { return }
        try assertRetainedGoalFunding(in: app)
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = "Retained Core goal funding100 and need200 EN"
        screen.lifetime = .keepAlways; add(screen)
        shellTabButton(.overview, in: app).tap()
        let retained = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(retained, in: app)
        XCTAssertTrue(retained.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(retained.label.contains("500.00"))
    }

    private func assertRetainedGoalFunding(in app: XCUIApplication) throws {
        guard revealGoalDetailControl("native.goal.funded", matching: .any, in: app) else { return }
        try assertNativeGoalReadout(
            "native.goal.funded", spoken: "Funded, 100.00 euros", spokenValue: "100.00 euros", visible: "€100.00",
            in: app)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "native.goal.funded").count, 1)
        guard revealGoalDetailControl("native.goal.needed", matching: .any, in: app) else { return }
        try assertNativeGoalReadout(
            "native.goal.needed", spoken: "Still needed, 200.00 euros", spokenValue: "200.00 euros", visible: "€200.00",
            in: app)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "native.goal.needed").count, 1)
        guard revealGoalDetailControl("native.goal.unassigned", matching: .any, in: app) else { return }
        try assertNativeGoalReadout(
            "native.goal.unassigned", spoken: "Unassigned pool, 400.00 euros", spokenValue: "400.00 euros",
            visible: "€400.00", in: app)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "native.goal.unassigned").count, 1)
    }

    private func openNamedGoal(aligningName: Bool, in app: XCUIApplication) async -> Bool {
        let planning = app.collectionViews["shell.root.planning"]
        let planningAppeared = planning.waitForExistence(timeout: shellTimeout)
        XCTAssertTrue(planningAppeared)
        guard planningAppeared else { return false }
        let creates = app.buttons.matching(identifier: "native.goal.new")
        let create = creates.firstMatch
        let arranged = positionNativeRootControl(create, root: .planning, in: app, towardEndWhenAbsent: true)
        let geometry = XCTAttachment(
            string: "New goal count: \(creates.count); arranged: \(arranged); "
                + "target: \(create.exists ? String(describing: create.frame) : "absent"); "
                + "viewport: \(String(describing: nativeHeaderViewport(.planning, in: app)))\n"
                + app.debugDescription)
        geometry.name = "Planning New goal before activation full AX"
        geometry.lifetime = .keepAlways; add(geometry)
        let image = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        image.name = "Planning New goal before activation original window"
        image.lifetime = .keepAlways; add(image)
        XCTAssertEqual(creates.count, 1)
        XCTAssertTrue(arranged)
        guard arranged && creates.count == 1 else { return false }
        create.tap()
        let name = app.textFields["native.goal.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        guard NativeGoalInputArrangement.prepareName(aligningName: aligningName, in: app, test: self) else {
            return false
        }
        name.tap(); name.typeText("Trip")
        return await NativeGoalInputReflow.selectEuros(name: "Trip", in: app, test: self)
    }

    private func openSavedGoalRow(
        _ row: XCUIElement, expectedIdentifier: String?, in app: XCUIApplication
    ) -> String? {
        let arranged = positionNativeRootControl(row, root: .planning, in: app, towardEndWhenAbsent: true)
        let forms = app.collectionViews.matching(identifier: "shell.root.planning")
        let predicate = NSPredicate(format: "identifier BEGINSWITH %@ AND label == %@", "native.goal.row.", "Trip")
        let rows = app.buttons.matching(predicate)
        let allGoals = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.goal.row."))
        let scoped = forms.firstMatch.buttons.matching(predicate)
        let scopedCount = forms.count == 1 ? scoped.count : 0
        let identifier = row.exists ? row.identifier : "absent"
        let frame = row.exists ? row.frame : CGRect.null
        let viewport = nativeHeaderViewport(.planning, in: app)
        let clear =
            !frame.isNull && !frame.isEmpty && !frame.isInfinite
            && [frame.minX, frame.minY, frame.width, frame.height].allSatisfy(\.isFinite)
            && viewport.map { ShellFrameContainment.contains(frame, in: $0) } == true
        let owned = scopedCount == 1 && scoped.firstMatch.identifier == identifier && scoped.firstMatch.frame == frame
        let sameGoal = expectedIdentifier == nil || identifier == expectedIdentifier
        let validID =
            identifier.hasPrefix("native.goal.row.")
            && UUID(uuidString: String(identifier.dropFirst("native.goal.row.".count))) != nil
        let ready =
            arranged && forms.count == 1 && rows.count == 1 && allGoals.count == 1
            && owned && sameGoal && validID && clear && row.isEnabled && row.isHittable && row.label == "Trip"
        let facts = XCTAttachment(
            string: "arranged: \(arranged); form/Trip/all-goal/scoped counts: "
                + "\(forms.count)/\(rows.count)/\(allGoals.count)/\(scopedCount); "
                + "goal: \(identifier); expected: \(String(describing: expectedIdentifier)); frame: \(frame); "
                + "viewport: \(String(describing: viewport))\n\n" + app.debugDescription
        )
        facts.name = "Saved Trip row before original selection full AX"
        facts.lifetime = .keepAlways; add(facts)
        let pixels = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        pixels.name = "Saved Trip row before original selection original window"
        pixels.lifetime = .keepAlways; add(pixels)
        XCTAssertTrue(ready, "The unique saved Trip goal row must be complete in its own Planning viewport.")
        guard ready else { return nil }
        XCTAssertTrue(row.waitForExistence(timeout: shellTimeout)); row.tap()
        return identifier
    }

    private func openGoalAssignmentSource(in app: XCUIApplication) async -> Int? {
        let assign = app.buttons["native.goal.assign"]
        XCTAssertTrue(assign.waitForExistence(timeout: shellTimeout))
        guard assign.exists else { return nil }
        assign.tap()
        guard let movements = NativeGoalInputArrangement.prepareAssignmentSource(in: app, test: self) else {
            return nil
        }
        app.buttons["native.goal.assignment.source"].tap()
        guard await NativeGoalInputArrangement.waitForAssignmentPool(in: app, test: self) else { return nil }
        app.buttons["native.goal.assignment.source.pool"].tap()
        return movements
    }

    private func fillGoalAmount(
        _ amount: XCUIElement, prefix: String, caption: String, raw: String, largest: Bool,
        preparationMovements: Int, in app: XCUIApplication
    ) async -> Bool {
        if largest {
            let arranged = revealGoalAmount(prefix, preparationMovements: preparationMovements, in: app)
            XCTAssertTrue(arranged, "The real amount must be reachable before beginning focused-input qualification.")
            guard arranged else { return false }
        }
        amount.tap(); amount.typeText(raw)
        if !largest { return true }
        let completed = await completeGoalInput(prefix, caption: caption, raw: raw, in: app)
        XCTAssertTrue(completed)
        return completed
    }

    private func completeGoalInput(
        _ prefix: String, caption: String, raw: String, in app: XCUIApplication
    ) async -> Bool {
        let portrait = await inspectGoalInput(prefix, caption: caption, raw: raw, in: app, landscape: false)
        XCTAssertTrue(portrait)
        guard portrait else { return false }
        XCUIDevice.shared.orientation = .landscapeLeft
        let rotated = waitForShellWindow(in: app, landscape: true)
        XCTAssertTrue(rotated)
        guard rotated else { return false }
        let landscape = await inspectGoalInput(prefix, caption: caption, raw: raw, in: app, landscape: true)
        XCTAssertTrue(landscape)
        guard landscape else { return false }
        let done = app.buttons[prefix + ".inputDone"]
        done.tap()
        let ended = done.waitForNonExistence(timeout: shellTimeout)
        let keyboardGone = app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout)
        XCTAssertTrue(ended)
        XCTAssertTrue(keyboardGone)
        XCTAssertEqual(app.textFields[prefix + ".amount"].value as? String, raw)
        XCTAssertFalse(app.shellElement(prefix + ".saved").exists, "Done must not save either financial command.")
        restoreShellPortrait()
        return ended && keyboardGone && app.textFields[prefix + ".amount"].value as? String == raw
    }

    private func inspectGoalInput(
        _ prefix: String, caption: String, raw: String, in app: XCUIApplication, landscape: Bool
    ) async -> Bool {
        let dones = app.buttons.matching(identifier: prefix + ".inputDone")
        let saves = app.buttons.matching(identifier: prefix + ".save")
        let appeared = dones.firstMatch.waitForExistence(timeout: shellTimeout)
        var ready = false
        if appeared && dones.count == 1 { ready = await waitForNativeAction(dones.firstMatch, in: app) }
        let window = app.windows.firstMatch
        let pixels = window.screenshot()
        let frame = window.frame
        let keyboard = app.keyboards.firstMatch
        let keyboardFrame = keyboard.exists ? keyboard.frame : .zero
        let bars = app.navigationBars.containing(.button, identifier: "Cancel")
        let amounts = app.textFields.matching(identifier: prefix + ".amount")
        let cells = app.cells.containing(.textField, identifier: prefix + ".amount")
        let captions = cells.firstMatch.staticTexts.matching(NSPredicate(format: "label == %@", caption))
        let predictions = app.otherElements.matching(
            NSPredicate(
                format: "identifier == %@ OR label == %@ OR label == %@",
                "SystemInputAssistantView", "Typing Predictions", "Варианты ввода"))
        let suggestionFrames = predictions.allElementsBoundByIndex.map(\.frame)
        let geometry = XCTAttachment(
            string:
                "prefix: \(prefix); landscape: \(landscape); window: \(frame); keyboard: \(keyboardFrame); "
                + "assistant: \(suggestionFrames); Done: \(dones.allElementsBoundByIndex.map(\.frame)); "
                + "Save: \(saves.allElementsBoundByIndex.map(\.frame)); "
                + "amount: \(amounts.allElementsBoundByIndex.map(\.frame)); "
                + "captions: \(captions.allElementsBoundByIndex.map(\.frame)); "
                + "ready: \(ready); scale: \(pixels.image.scale)\n"
                + app.debugDescription)
        geometry.name = "Largest Goal focused input full AX · \(prefix) · \(landscape ? "landscape" : "portrait")"
        geometry.lifetime = .keepAlways
        add(geometry)
        let image = XCTAttachment(screenshot: pixels)
        image.name = "Largest Goal focused input original window · \(prefix) · \(landscape ? "landscape" : "portrait")"
        image.lifetime = .keepAlways
        add(image)
        XCTAssertEqual(dones.count, 1); XCTAssertEqual(saves.count, 1); XCTAssertEqual(amounts.count, 1)
        XCTAssertEqual(bars.count, 1); XCTAssertEqual(cells.count, 1); XCTAssertEqual(captions.count, 1)
        guard
            dones.count == 1 && saves.count == 1 && amounts.count == 1 && bars.count == 1
                && cells.count == 1 && captions.count == 1
        else { return false }
        let done = dones.firstMatch, save = saves.firstMatch, amount = amounts.firstMatch
        let frames =
            [
                frame, keyboardFrame, bars.firstMatch.frame, done.frame, save.frame, amount.frame,
                captions.firstMatch.frame,
            ] + suggestionFrames
        let finite = frames.allSatisfy { [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite) }
        let scale = pixels.image.scale
        XCTAssertTrue(finite); XCTAssertTrue(scale.isFinite && scale > 0)
        guard finite && scale.isFinite && scale > 0 else { return false }
        let labelsFit = goalActionLabelsFit(done: done, save: save, prefix: prefix, landscape: landscape)
        let assistant = suggestionFrames.filter { !$0.isEmpty && $0.intersects(frame) }.map { $0.intersection(frame) }
        let keyboardTop = min(frame.maxY, assistant.reduce(keyboardFrame.minY) { min($0, $1.minY) })
        let top = max(frame.minY, bars.firstMatch.frame.maxY)
        let viewport = CGRect(x: frame.minX, y: top, width: frame.width, height: max(0, keyboardTop - top))
        let fieldClear = goalFieldIsClear(
            amount, caption: captions.firstMatch.frame, in: frame,
            viewport: viewport, actions: [done.frame, save.frame], scale: scale)
        let actionClear = goalActionsAreClear(
            [done.frame, save.frame], in: frame,
            bar: bars.firstMatch.frame, viewport: viewport, scale: scale)
        let commandsClear = goalCommandsAreClear(in: bars.firstMatch, actions: [done.frame, save.frame], scale: scale)
        XCTAssertTrue(keyboard.exists && !keyboardFrame.isEmpty && keyboardFrame.intersects(frame))
        XCTAssertEqual(frame.width > frame.height, landscape)
        XCTAssertEqual(done.label, "Done"); XCTAssertEqual(save.label, "Save")
        XCTAssertEqual(amount.value as? String, raw)
        XCTAssertTrue(ready && done.isEnabled && done.isHittable && save.isEnabled && save.isHittable)
        XCTAssertFalse(app.shellElement(prefix + ".saved").exists)
        let valid =
            labelsFit && fieldClear && actionClear && commandsClear && keyboard.exists && !keyboardFrame.isEmpty
            && (frame.width > frame.height) == landscape && done.label == "Done" && save.label == "Save"
            && amount.value as? String == raw && ready && done.isEnabled && done.isHittable && save.isEnabled
            && save.isHittable
            && !app.shellElement(prefix + ".saved").exists
        XCTAssertTrue(valid, "Every focused-input condition must pass before the one ordinary Done tap.")
        return valid
    }

    private func goalActionLabelsFit(
        done: XCUIElement, save: XCUIElement, prefix: String, landscape: Bool
    ) -> Bool {
        let captures = [(done.screenshot(), "Done"), (save.screenshot(), "Save")]
        for (screenshot, expected) in captures {
            let attachment = XCTAttachment(screenshot: screenshot)
            attachment.name = "Original Goal exact action target · \(prefix) · \(landscape) · \(expected)"
            attachment.lifetime = .keepAlways; add(attachment)
        }
        var complete = true
        for (screenshot, expected) in captures {
            do {
                let pixels = try XCTUnwrap(
                    screenshot.image.cgImage, "The actual action target must have native pixels.")
                _ = try NativeExactValuePixels.exactValue(expected, in: pixels)
            } catch {
                XCTFail("The complete Goal action label must fit its original target: \(expected); \(error)")
                complete = false
            }
        }
        return complete
    }

    private func goalFieldIsClear(
        _ amount: XCUIElement, caption: CGRect, in window: CGRect, viewport: CGRect, actions: [CGRect], scale: CGFloat
    ) -> Bool {
        let field = amount.frame
        let projection = { (frame: CGRect) in ShellTextReading.pixelFrame(frame, scale: scale) }
        let fieldPixels = projection(field), captionPixels = projection(caption)
        let clear =
            !fieldPixels.intersects(captionPixels)
            && actions.allSatisfy {
                !fieldPixels.intersects(projection($0)) && !captionPixels.intersects(projection($0))
            }
        let valid =
            amount.isEnabled && amount.isHittable && field.width >= 44 && field.height >= 44
            && !caption.isEmpty && projection(window).contains(fieldPixels)
            && projection(viewport).contains(fieldPixels)
            && projection(window).contains(captionPixels) && projection(viewport).contains(captionPixels) && clear
        XCTAssertTrue(valid, "The complete focused amount and its separate caption must be visible and clear.")
        return valid
    }

    private func goalActionsAreClear(
        _ actions: [CGRect], in window: CGRect, bar: CGRect, viewport: CGRect, scale: CGFloat
    ) -> Bool {
        let projection = { (frame: CGRect) in ShellTextReading.pixelFrame(frame, scale: scale) }
        let contained = actions.allSatisfy {
            $0.width >= 44 && $0.height >= 44 && projection(window).contains(projection($0))
                && (projection(bar).contains(projection($0)) || projection(viewport).contains(projection($0)))
        }
        let valid = contained && !projection(actions[0]).intersects(projection(actions[1]))
        XCTAssertTrue(
            valid, "Done and Save must be complete 44-point targets in the bar or viewport and must not overlap.")
        return valid
    }

    private func goalCommandsAreClear(in bar: XCUIElement, actions: [CGRect], scale: CGFloat) -> Bool {
        let queries = [
            bar.buttons.matching(identifier: "Cancel"), bar.buttons.matching(identifier: "native.planning.pause"),
        ]
        var valid = true
        for query in queries {
            XCTAssertEqual(query.count, 1)
            guard query.count == 1 else { return false }
            let command = query.firstMatch, frame = command.frame
            let finite = [frame.minX, frame.minY, frame.width, frame.height].allSatisfy(\.isFinite)
            XCTAssertTrue(finite)
            guard finite else { return false }
            let pixels = ShellTextReading.pixelFrame(frame, scale: scale)
            let clear = actions.allSatisfy { !pixels.intersects(ShellTextReading.pixelFrame($0, scale: scale)) }
            let ready =
                command.isEnabled && command.isHittable && !frame.isEmpty
                && ShellTextReading.pixelFrame(bar.frame, scale: scale).contains(pixels) && clear
            XCTAssertTrue(ready, "Existing Cancel and Pause must remain actionable and separate from Done/Save.")
            valid = valid && ready
        }
        return valid
    }

}

extension NativeGoalFundingTests {
    private func revealGoalAmount(_ prefix: String, preparationMovements: Int, in app: XCUIApplication) -> Bool {
        var facts = ["source movements used: \(preparationMovements); amount remaining: \(8 - preparationMovements)"]
        var ready = false
        var discovery = NativeGoalAmountDiscovery()
        let capture = { NativeGoalInputArrangement.captureAmount(prefix, in: app, test: self, facts: facts) }
        let title = ["native.goal": "New goal", "native.goal.assignment": "Assign cash"][prefix]
        let caption = ["native.goal": "Target amount", "native.goal.assignment": "Assignment amount"][prefix]
        let form = app.collectionViews[prefix + ".form"]
        guard let title, let caption, (0...1).contains(preparationMovements),
            prefix == "native.goal.assignment" || preparationMovements == 0,
            form.waitForExistence(timeout: shellTimeout)
        else {
            facts.append("Missing exact current editor title, caption or Form."); capture()
            XCTFail("The amount arrangement needs its original native editor."); return false
        }
        for movement in preparationMovements...8 {
            do {
                let nodes = try app.snapshot().allDescendants
                let forms = nodes.filter { $0.elementType == .collectionView && $0.identifier == prefix + ".form" }
                let bars = nodes.filter { $0.elementType == .navigationBar && $0.identifier == title }
                let footers = nodes.filter { $0.identifier == prefix + ".inputActions" }
                let amounts = nodes.filter { $0.elementType == .textField && $0.identifier == prefix + ".amount" }
                let windows = nodes.filter {
                    $0.elementType == .window
                        && !$0.chain(toFirst: { $0.elementType == .collectionView && $0.identifier == prefix + ".form" }
                        ).isEmpty
                        && !$0.chain(toFirst: { $0.elementType == .navigationBar && $0.identifier == title }).isEmpty
                }
                let hosts = [forms, bars, footers, windows]
                facts.append(
                    "movement \(movement)/8; host counts: \(hosts.map(\.count)); "
                        + "host frames: \(hosts.map { $0.map(\.frame) }); amount frames: \(amounts.map(\.frame))"
                )
                guard hosts.allSatisfy({ $0.count == 1 }), amounts.count <= 1 else { break }
                let full = windows[0].frame, body = forms[0].frame, bar = bars[0].frame, footer = footers[0].frame
                let owned = windows[0].allDescendants, fields = forms[0].allDescendants
                let hostOwners = hosts.prefix(3).map { group in
                    owned.filter { $0.elementType == group[0].elementType && $0.identifier == group[0].identifier }
                }
                let inputs = fields.filter { $0.elementType == .textField && $0.identifier == prefix + ".amount" }
                let cells = fields.filter {
                    $0.elementType == .cell
                        && !$0.chain(toFirst: { $0.elementType == .textField && $0.identifier == prefix + ".amount" })
                            .isEmpty
                }
                let captions =
                    cells.first?.allDescendants.filter { $0.elementType == .staticText && $0.label == caption } ?? []
                let keyboards = nodes.filter { $0.elementType == .keyboard }
                let assistants = nodes.filter {
                    ($0.identifier == "SystemInputAssistantView"
                        || ["Typing Predictions", "Варианты ввода"].contains($0.label))
                        && !$0.frame.isEmpty && $0.frame.intersects(full)
                }
                let obstructions = (keyboards + assistants).map(\.frame)
                let content = body.intersection(full), top = max(content.minY, bar.maxY)
                let bottom = obstructions.reduce(min(content.maxY, footer.minY)) { min($0, $1.minY) }
                let viewport = CGRect(x: content.minX, y: top, width: content.width, height: max(0, bottom - top))
                let frames =
                    [full, body, bar, footer, viewport] + obstructions + inputs.map(\.frame) + captions.map(\.frame)
                let finite = frames.allSatisfy(NativeGoalInputArrangement.finite)
                let owners =
                    hostOwners.allSatisfy { $0.count == 1 }
                    && zip(hostOwners, hosts).allSatisfy { $0.0.first?.frame == $0.1.first?.frame }
                let valid =
                    finite && owners && keyboards.count <= 1 && keyboards.allSatisfy { $0.frame.intersects(full) }
                    && [body, bar, footer].allSatisfy { ShellFrameContainment.contains($0, in: full) }
                    && amounts.count == inputs.count && cells.count <= 1 && captions.count <= 1
                    && discovery.matches(app, hosts: [full, body, bar, footer], facts: &facts)
                let complete =
                    inputs.count == 1 && cells.count == 1 && captions.count == 1
                    && inputs.first?.frame == amounts.first?.frame
                    && (inputs + captions).allSatisfy { ShellFrameContainment.contains($0.frame, in: viewport) }
                let amount = app.textFields[prefix + ".amount"], observeLive = valid && complete
                let enabled = observeLive && amount.isEnabled, hittable = observeLive && amount.isHittable
                let liveFrame = observeLive ? amount.frame : nil
                ready =
                    observeLive && inputs[0].isEnabled && enabled && hittable
                    && liveFrame.map({ ShellFrameContainment.equivalentFrame($0, inputs[0].frame) }) == true
                facts.append(
                    "observed at: \(Date()); scoped host/input/cell/caption counts: "
                        + "\(hostOwners.map(\.count))/\(inputs.count)/\(cells.count)/\(captions.count); "
                        + "frames: \(frames); viewport: \(viewport); "
                        + "keyboard/assistant frames: \(keyboards.map(\.frame))/\(assistants.map(\.frame)); "
                        + "live checked/enabled/hittable: \(observeLive)/\(enabled)/\(hittable); "
                        + "live frame: \(String(describing: liveFrame)); "
                        + "snapshot enabled: \(String(describing: inputs.first?.isEnabled)); "
                        + "finite/owners/valid/complete/ready: \(finite)/\(owners)/\(valid)/\(complete)/\(ready)"
                )
                if ready || !valid || movement == 8 { break }
                guard
                    discovery.pan(
                        (inputs + captions).map(\.frame), in: viewport, form: form, snapshot: forms[0],
                        nodes: nodes, hosts: [full, body, bar, footer], app: app, facts: &facts)
                else { break }
            } catch {
                facts.append("Current snapshot error: \(String(reflecting: error))"); break
            }
        }
        capture()
        XCTAssertTrue(ready, "The complete amount and its own caption must be clear before the original single focus.")
        return ready
    }

    private func revealGoalDetailControl(
        _ identifier: String, matching type: XCUIElement.ElementType, in app: XCUIApplication
    ) -> Bool {
        let details = app.collectionViews.matching(identifier: "native.goal.detail")
        let bars = app.navigationBars.matching(identifier: "Trip")
        let windows = app.windows.containing(.collectionView, identifier: "native.goal.detail")
            .containing(.navigationBar, identifier: "Trip")
        let appeared = details.firstMatch.waitForExistence(timeout: shellTimeout)
        XCTAssertTrue(appeared)
        guard appeared, details.count == 1, bars.count == 1, windows.count == 1 else {
            captureGoalDetail(
                identifier, observations: ["detail/nav/window counts: \(details.count)/\(bars.count)/\(windows.count)"],
                screenshot: XCUIScreen.main.screenshot(), in: app)
            XCTFail("The fresh Trip must own one native Goal detail and navigation bar.")
            return false
        }
        let detail = details.firstMatch, bar = bars.firstMatch
        let window = windows.firstMatch
        let originals = [window.frame, detail.frame, bar.frame] + app.tabBars.allElementsBoundByIndex.map(\.frame)
        let viewport = goalDetailViewport(originals)
        var observations = ["original window/detail/nav/tabs: \(originals); clear viewport: \(viewport)"]
        var clear = false
        for attempt in 0...8 {
            let current = [window.frame, detail.frame, bar.frame] + app.tabBars.allElementsBoundByIndex.map(\.frame)
            let counts = [details.count, bars.count, windows.count]
            let stable = counts == [1, 1, 1] && sameFrames(current, originals)
            let scoped = detail.descendants(matching: type).matching(identifier: identifier)
            let global = app.descendants(matching: type).matching(identifier: identifier)
            let count = scoped.count, globalCount = global.count
            let frame = count == 1 ? scoped.firstMatch.frame : .null
            let finite =
                !frame.isNull && !frame.isEmpty && !frame.isInfinite
                && [frame.minX, frame.minY, frame.width, frame.height].allSatisfy(\.isFinite)
            clear =
                stable && count == 1 && globalCount == 1 && finite && viewport.contains(frame)
                && scoped.firstMatch.identifier == global.firstMatch.identifier
                && scoped.firstMatch.frame == global.firstMatch.frame
                && scoped.firstMatch.isEnabled && scoped.firstMatch.isHittable
            observations.append(
                "attempt: \(attempt); stable owner: \(stable); scoped/global: \(count)/\(globalCount); "
                    + "identifier: \(identifier); frame: \(frame); clear/enabled/hittable: \(clear)"
                    + (stable ? "" : "; detail/nav/window counts: \(counts); frames: \(current)"))
            if clear { break }
            guard attempt < 8, stable, count <= 1, globalCount == count,
                !viewport.isNull, !viewport.isEmpty, !viewport.isInfinite
            else { break }
            if count == 1 && (!finite || frame.width > viewport.width || frame.height > viewport.height) { break }
            detail.swipeUp(velocity: .slow)
        }
        captureGoalDetail(identifier, observations: observations, screenshot: window.screenshot(), in: app)
        XCTAssertTrue(
            clear, "The unique complete element must be clear in its own Goal detail before the original action/read.")
        return clear
    }

    /// After a scroll the bars can sit a fraction of a point from their first frames, so equal frames match to half a
    /// point.
    private func sameFrames(_ frames: [CGRect], _ originals: [CGRect]) -> Bool {
        frames.count == originals.count
            && zip(frames, originals).allSatisfy { frame, original in
                [
                    frame.minX - original.minX, frame.minY - original.minY, frame.width - original.width,
                    frame.height - original.height,
                ].allSatisfy { abs($0) < 0.5 }
            }
    }

    private func goalDetailViewport(_ frames: [CGRect]) -> CGRect {
        guard frames.count >= 3,
            frames.allSatisfy({
                !$0.isNull && !$0.isEmpty && !$0.isInfinite
                    && [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite)
            })
        else { return .null }
        let content = frames[1].intersection(frames[0])
        guard !content.isNull, !content.isEmpty else { return .null }
        var left = content.minX, right = content.maxX
        var top = max(content.minY, frames[2].maxY), bottom = content.maxY
        for tab in frames.dropFirst(3) where content.intersects(tab) {
            let obstruction = tab.intersection(content)
            if obstruction.width >= obstruction.height {
                if obstruction.midY >= content.midY {
                    bottom = min(bottom, obstruction.minY)
                } else {
                    top = max(top, obstruction.maxY)
                }
            } else if obstruction.midX < content.midX {
                left = max(left, obstruction.maxX)
            } else {
                right = min(right, obstruction.minX)
            }
        }
        guard right > left, bottom > top else { return .null }
        return CGRect(x: left, y: top, width: right - left, height: bottom - top)
    }

    private func captureGoalDetail(
        _ identifier: String, observations: [String], screenshot: XCUIScreenshot, in app: XCUIApplication
    ) {
        let hierarchy = XCTAttachment(string: observations.joined(separator: "\n") + "\n\n" + app.debugDescription)
        hierarchy.name = "Original Goal detail element full AX · " + identifier
        hierarchy.lifetime = .keepAlways; add(hierarchy)
        let pixels = XCTAttachment(screenshot: screenshot)
        pixels.name = "Original Goal detail element native window · " + identifier
        pixels.lifetime = .keepAlways; add(pixels)
    }
}
