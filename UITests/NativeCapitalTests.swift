import CoreGraphics
import Foundation
import XCTest

@MainActor
final class NativeCapitalTests: XCTestCase {
    func testCapitalAccountCorrectionSurvivesRelaunch() async {
        await verifyAccountCorrection(arguments: ShellLaunch.english, largest: false)
    }

    func testLargestAccountCorrectionKeepsRawOpeningAndDoneAcrossRotation() async {
        restoreShellPortrait()
        addTeardownBlock { restoreShellPortrait() }
        await verifyAccountCorrection(arguments: ShellLaunch.english + ShellLaunch.largestText, largest: true)
    }

    func testAccountPageReconcilesLeavesTotalsAndArchives() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Everyday")
        let initial = app.textFields["native.setup.opening"]
        initial.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        initial.typeText("500")
        let setupSave = app.buttons["native.setup.save"]
        let setupReady = await waitForNativeAction(setupSave, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(setupReady); guard setupReady else { return }; setupSave.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        app.shellRootControl(.capital).tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap()

        let more = app.buttons["native.account.more"]
        XCTAssertTrue(more.waitForExistence(timeout: shellTimeout))
        // Menu items inside a section lose their identifiers, so the test taps the English labels.
        more.tap(); app.buttons["Reconcile"].firstMatch.tap()
        let statement = app.textFields["native.account.reconcile.statement"]
        XCTAssertTrue(statement.waitForExistence(timeout: shellTimeout))
        statement.tap(); statement.typeText("480.5")
        let difference = app.staticTexts["native.account.reconcile.difference"]
        XCTAssertTrue(difference.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(difference.label.contains("19.50"), difference.label)
        app.buttons["native.account.reconcile.save"].tap()
        XCTAssertTrue(statement.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["€480.50"].firstMatch.waitForExistence(timeout: shellTimeout))

        more.tap(); app.buttons["Include in totals"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Not in totals"].firstMatch.waitForExistence(timeout: shellTimeout))

        more.tap(); app.buttons["Archive"].firstMatch.tap()
        let confirm = app.buttons["native.account.archive.confirm"]
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout)); confirm.tap()
        XCTAssertTrue(app.buttons["native.account.addRecord"].waitForNonExistence(timeout: shellTimeout))
        more.tap()
        XCTAssertTrue(app.buttons["Restore"].firstMatch.waitForExistence(timeout: shellTimeout))
    }

    func testHiddenAccountDoneAndFailedSaveKeepOriginalOpening() async {
        let base = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let savedName = "Salary500more"
        let app = launchShell(base + ["-native-test-review-save-failure"])
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText(savedName)
        let initial = app.textFields["native.setup.opening"]
        initial.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        initial.typeText("500")
        let setupSave = app.buttons["native.setup.save"]
        let setupReady = await waitForNativeAction(setupSave, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(setupReady); guard setupReady else { return }; setupSave.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let hidden = app.switches["shell.settings.amounts"]
        XCTAssertTrue(hidden.waitForExistence(timeout: shellTimeout)); setShellSwitch(hidden, to: "1")
        XCTAssertEqual(hidden.value as? String, "1")
        closeShellSheet(in: app)
        app.shellRootControl(.capital).tap()
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        let identity = account.identifier
        XCTAssertTrue(revealLazyRow(account, in: app))
        account.tap()
        XCTAssertTrue(app.buttons["native.account.edit"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.account.edit"].tap()
        let retainedName = app.textFields["Account name"]
        let nameReady = retainedName.waitForExistence(timeout: shellTimeout)
        let originalNamePixels = XCTAttachment(screenshot: app.screenshot())
        originalNamePixels.name = "Hidden Account original retained name before focus"
        originalNamePixels.lifetime = .keepAlways; add(originalNamePixels)
        let originalNameTree = XCTAttachment(string: app.debugDescription)
        originalNameTree.name = "Hidden Account original retained name full AX before focus"
        originalNameTree.lifetime = .keepAlways; add(originalNameTree)
        XCTAssertTrue(nameReady)
        XCTAssertFalse(
            (retainedName.value as? String ?? "").contains(savedName), "Hidden Edit must not show the saved name.")
        retainedName.tap()
        XCTAssertFalse(
            (retainedName.value as? String ?? "").contains(savedName), "Focus alone must not show the saved name.")
        let opening = app.textFields["native.accountCorrection.opening"]
        XCTAssertTrue(opening.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(opening.label, "Opening balance")
        XCTAssertEqual(opening.value as? String, "••••")
        opening.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(opening.label, "Opening balance")
        XCTAssertEqual(opening.value as? String, "••••", "Focus alone must not reveal the saved opening.")
        opening.typeText("400")
        XCTAssertEqual(opening.label, "Opening balance")
        XCTAssertEqual(opening.value as? String, "400")
        let done = app.buttons["native.accountCorrection.inputDone"]
        XCTAssertTrue(done.waitForExistence(timeout: shellTimeout)); done.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(done.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(opening.label, "Opening balance")
        XCTAssertEqual(opening.value as? String, "••••")
        XCTAssertFalse(app.shellElement("native.accountCorrection.saved").exists)
        let masked = XCTAttachment(screenshot: app.screenshot())
        masked.name = "Hidden Account input after one Done without Save"
        masked.lifetime = .keepAlways; add(masked)
        let save = app.buttons["native.accountCorrection.save"]
        let saveReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(saveReady); guard saveReady else { return }; save.tap()
        let failed = app.staticTexts["Check the account fields and current source. Your entries remain available."]
        XCTAssertTrue(failed.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(opening.label, "Opening balance")
        XCTAssertEqual(opening.value as? String, "••••")
        XCTAssertFalse(opening.isEnabled)
        XCTAssertFalse(done.exists); XCTAssertFalse(app.keyboards.firstMatch.exists)
        XCTAssertFalse(app.shellElement("native.accountCorrection.saved").exists)
        let failure = XCTAttachment(screenshot: app.screenshot())
        failure.name = "Hidden Account known Save failure without disclosure or acknowledgement"
        failure.lifetime = .keepAlways; add(failure)
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = "Hidden Account known Save failure full AX"
        hierarchy.lifetime = .keepAlways; add(hierarchy)
        app.buttons["Cancel"].tap()
        let discard = app.buttons["Discard changes"]
        XCTAssertTrue(discard.waitForExistence(timeout: shellTimeout)); discard.tap()
        XCTAssertTrue(opening.waitForNonExistence(timeout: shellTimeout))
        app.terminate(); app.launchArguments = base; app.launch()
        app.shellRootControl(.capital).tap()
        let retained = app.buttons[identity]
        XCTAssertTrue(retained.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(retained.label.contains(savedName), "Discard must preserve the original account name.")
        XCTAssertNotNil(
            retained.label.range(
                of: #"(?<![\p{N}\p{Sc}.,+−-])€500\.00(?![\p{N}\p{Sc}.,+−-])"#, options: .regularExpression),
            "The same account must retain its complete original positive500 opening.")
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let reviews = app.buttons["native.settings.reviews"]
        for _ in 0..<5 where !reviews.exists || !reviews.isHittable { app.swipeUp() }
        XCTAssertTrue(reviews.waitForExistence(timeout: shellTimeout)); reviews.tap()
        XCTAssertTrue(app.staticTexts["No unfinished changes"].waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.review.")).count, 0)
    }

    private func verifyAccountCorrection(arguments: [String], largest: Bool) async {
        let arguments = arguments + ["-native-test-store", UUID().uuidString]
        let app = launchShell(arguments)
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap(); app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText("Capital source")
        app.textFields["native.setup.opening"].tap()
        guard waitForNativeKeyboard(in: app) else { return }
        app.textFields["native.setup.opening"].typeText("500")
        let save = app.buttons["native.setup.save"]
        let setupReady = await waitForNativeAction(save, in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(setupReady); save.tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.add").waitForExistence(timeout: shellTimeout))
        app.shellRootControl(.capital).tap()
        XCTAssertTrue(app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout))
        guard app.shellElement("native.accounts").exists else { return }
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        XCTAssertTrue(revealLazyRow(account, in: app)); account.tap()
        XCTAssertTrue(app.buttons["native.account.edit"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.account.edit"].tap()
        let opening = app.textFields["native.accountCorrection.opening"]
        guard revealAccountControl(in: app, saving: false) else { return }
        XCTAssertTrue(opening.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(opening.label, "Opening balance")
        opening.tap(); opening.press(forDuration: 1)
        let menuPixels = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        menuPixels.name = "Original Account edit menu after single press"
        menuPixels.lifetime = .keepAlways; add(menuPixels)
        let menuHierarchy = XCTAttachment(string: app.debugDescription)
        menuHierarchy.name = "Original Account edit menu full AX before Select All wait"
        menuHierarchy.lifetime = .keepAlways; add(menuHierarchy)
        guard let selectAll = accountSelectAll(in: app) else { return }
        selectAll.tap()
        opening.typeText("450.25")
        let inputDone = app.buttons["native.accountCorrection.inputDone"]
        XCTAssertTrue(inputDone.waitForExistence(timeout: shellTimeout))
        let observed = await inspectAccountInput(in: app, largest: largest)
        XCTAssertTrue(observed, "Every original Account input observation must pass before the one Done tap.")
        guard observed else { return }
        inputDone.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(inputDone.waitForNonExistence(timeout: shellTimeout))
        XCTAssertEqual(opening.label, "Opening balance")
        XCTAssertEqual(opening.value as? String, "450.25")
        XCTAssertFalse(app.shellElement("native.accountCorrection.saved").exists)
        if largest {
            restoreShellPortrait()
            XCTAssertTrue(waitForShellWindow(in: app, landscape: false))
        }
        guard revealAccountControl(in: app, saving: true) else { return }
        let correct = app.buttons["native.accountCorrection.save"]
        let ready = await waitForNativeAction(correct, in: app)
        XCTAssertTrue(ready); correct.tap()
        XCTAssertTrue(app.shellElement("native.accountCorrection.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.accountCorrection.done"].tap()
        app.terminate(); app.launchArguments = arguments; app.launch()
        app.shellRootControl(.capital).tap()
        XCTAssertTrue(revealLazyRow(account, in: app))
        XCTAssertTrue(account.label.contains("450.25"))
        let capture = XCTAttachment(screenshot: app.screenshot())
        capture.name = "Native Capital accepted opening correction EN"; capture.lifetime = .keepAlways; add(capture)
    }

    private func accountSelectAll(in app: XCUIApplication) -> XCUIElement? {
        let inline = app.menuItems["Select All"]
        if inline.exists {
            let available = inline.waitForExistence(timeout: shellTimeout)
            XCTAssertTrue(available)
            return available ? inline : nil
        }
        guard revealAccountSelectionPage(in: app) else { return nil }
        return expandedAccountSelectAll(in: app)
    }

    private func expandedAccountSelectAll(in app: XCUIApplication) -> XCUIElement? {
        let exactLabel = NSPredicate(format: "label == %@", "Select All")
        let global = app.buttons.matching(exactLabel)
        let appeared = global.firstMatch.waitForExistence(timeout: shellTimeout)
        XCTAssertTrue(appeared)
        let windows = app.windows.containing(.button, identifier: "Select All")
        guard appeared, global.count == 1, windows.count == 1 else {
            captureAccountSelectionPage(
                in: app, checkpoint: "Expanded Select All",
                facts: "appeared/global Button/window counts: \(appeared)/\(global.count)/\(windows.count)")
            XCTFail("The expanded Select All Button must belong to one native app window.")
            return nil
        }
        let window = windows.firstMatch
        let collections = window.collectionViews.containing(.button, identifier: "Select All")
        let windowButtons = window.buttons.matching(exactLabel)
        let keyboards = app.keyboards
        guard collections.count == 1, windowButtons.count == 1, keyboards.count == 1 else {
            captureAccountSelectionPage(
                in: app, checkpoint: "Expanded Select All",
                facts: "CollectionView/window Button/keyboard counts: "
                    + "\(collections.count)/\(windowButtons.count)/\(keyboards.count)")
            XCTFail("One expanded CollectionView must own the exact action above one native keyboard.")
            return nil
        }
        let collection = collections.firstMatch, owned = collection.buttons.matching(exactLabel)
        guard owned.count == 1 else {
            captureAccountSelectionPage(
                in: app, checkpoint: "Expanded Select All", facts: "owned Button count: \(owned.count)")
            XCTFail("The expanded collection must own exactly one Select All Button.")
            return nil
        }
        let target = owned.firstMatch, frame = target.frame, windowFrame = window.frame
        let assistants = app.otherElements.matching(identifier: "SystemInputAssistantView")
            .allElementsBoundByIndex.map(\.frame).filter { !$0.isEmpty && $0.intersects(windowFrame) }
        let keyboard = keyboards.firstMatch.frame
        let frames = [windowFrame, collection.frame, frame, keyboard] + assistants
        let finite = frames.allSatisfy {
            !$0.isNull && !$0.isEmpty && !$0.isInfinite
                && [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite)
        }
        let sameAction =
            global.firstMatch.frame == frame && windowButtons.firstMatch.frame == frame
            && global.firstMatch.identifier == target.identifier
            && windowButtons.firstMatch.identifier == target.identifier
        let clearBottom = min(keyboard.minY, assistants.map(\.minY).min() ?? keyboard.minY)
        let ready =
            finite && sameAction && windowFrame.contains(frame) && collection.frame.contains(frame)
            && keyboard.intersects(windowFrame) && frame.maxY <= clearBottom
            && frame.width >= 44 && frame.height >= 44 && target.isEnabled && target.isHittable
        captureAccountSelectionPage(
            in: app, checkpoint: "Expanded Select All",
            facts: "global/window/collection/owned/keyboard counts: "
                + "\(global.count)/\(windowButtons.count)/\(collections.count)/\(owned.count)/\(keyboards.count); "
                + "same action: \(sameAction); window/collection/Button/keyboard/assistants: \(frames); "
                + "complete above clear bottom: \(ready)/\(clearBottom)")
        XCTAssertTrue(ready, "The complete unique expanded Select All must be enabled, hittable and at least44points.")
        return ready ? target : nil
    }

    private func revealAccountSelectionPage(in app: XCUIApplication) -> Bool {
        if app.menuItems["Select All"].exists { return true }
        let nextLabel = NSPredicate(format: "label == %@", "Next Page")
        let globalNext = app.buttons.matching(nextLabel)
        let globalNextCount = globalNext.count
        let windows = app.windows.containing(.button, identifier: "Next Page")
        let windowCount = windows.count
        guard windowCount == 1, globalNextCount == 1 else {
            captureAccountSelectionPage(
                in: app, checkpoint: "Before Next Page",
                facts: "menu window/global Next counts: \(windowCount)/\(globalNextCount)")
            XCTFail("The native Account edit menu must belong to one app window.")
            return false
        }
        let window = windows.firstMatch
        let owners = window.otherElements.containing(.button, identifier: "Next Page").allElementsBoundByIndex.filter {
            $0.descendants(matching: .menuItem).count >= 1
                && $0.children(matching: .button).matching(nextLabel).count == 1
        }
        guard owners.count == 1 else {
            captureAccountSelectionPage(
                in: app, checkpoint: "Before Next Page", facts: "menu owner count: \(owners.count)")
            XCTFail("One native edit-menu Other must own MenuItems and a direct-child Next Page Button.")
            return false
        }
        let owner = owners[0]
        let next = owner.children(matching: .button).matching(nextLabel)
        let menuItemCount = owner.descendants(matching: .menuItem).count
        let nextCount = next.count
        let windowFrame = window.frame, ownerFrame = owner.frame
        let nextFrame = nextCount == 1 ? next.firstMatch.frame : .null
        let samePager =
            nextCount == 1 && globalNextCount == 1 && globalNext.firstMatch.frame == nextFrame
            && globalNext.firstMatch.identifier == next.firstMatch.identifier
        let ownerEnabled = owner.isEnabled, ownerHittable = owner.isHittable
        let nextEnabled = nextCount == 1 && next.firstMatch.isEnabled
        let nextHittable = nextCount == 1 && next.firstMatch.isHittable
        let frames = [windowFrame, ownerFrame, nextFrame]
        captureAccountSelectionPage(
            in: app, checkpoint: "Before Next Page",
            facts: "window/owner/MenuItem/Next/global Next counts: "
                + "\(windowCount)/\(owners.count)/\(menuItemCount)/\(nextCount)/\(globalNextCount); "
                + "same pager: \(samePager); "
                + "window/owner/Next frames: \(frames); owner enabled/hittable: \(ownerEnabled)/\(ownerHittable); "
                + "Next enabled/hittable: \(nextEnabled)/\(nextHittable)")
        let finite = frames.allSatisfy {
            !$0.isNull && !$0.isEmpty && !$0.isInfinite
                && [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite)
        }
        let ready =
            menuItemCount >= 1 && nextCount == 1 && samePager && finite
            && windowFrame.contains(ownerFrame) && windowFrame.contains(nextFrame) && ownerFrame.contains(nextFrame)
            && ownerFrame.width >= 44 && ownerFrame.height >= 44 && nextFrame.width >= 44 && nextFrame.height >= 44
            && ownerEnabled && ownerHittable && nextEnabled && nextHittable
        XCTAssertTrue(
            ready, "The complete owned native edit-menu pager must be enabled, hittable and at least44points.")
        guard ready else { return false }
        next.firstMatch.tap()
        captureAccountSelectionPage(
            in: app, checkpoint: "After one Next Page", facts: "One native Next Page tap completed.")
        return true
    }

    private func captureAccountSelectionPage(in app: XCUIApplication, checkpoint: String, facts: String) {
        let pixels = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        pixels.name = "Original Account native selection page · " + checkpoint
        pixels.lifetime = .keepAlways; add(pixels)
        let tree = XCTAttachment(string: facts + "\n\n" + app.debugDescription)
        tree.name = "Original Account native selection page full AX · " + checkpoint
        tree.lifetime = .keepAlways; add(tree)
    }

    private func inspectAccountInput(in app: XCUIApplication, largest: Bool) async -> Bool {
        for landscape in largest ? [false, true] : [false] {
            if largest { XCUIDevice.shared.orientation = landscape ? .landscapeLeft : .portrait }
            let pose = waitForShellWindow(in: app, landscape: landscape)
            let keyboard = app.keyboards.firstMatch
            let keyboardExists = keyboard.waitForExistence(timeout: shellTimeout)
            let actions = app.buttons.matching(identifier: "native.accountCorrection.inputDone")
            let fields = app.textFields.matching(identifier: "native.accountCorrection.opening")
            let bars = app.navigationBars.matching(identifier: "Edit account")
            let ready = await waitForNativeAction(actions.firstMatch, in: app)
            let screen = app.windows.firstMatch.screenshot()
            let window = app.windows.firstMatch.frame
            let assistants = app.otherElements.matching(
                NSPredicate(
                    format: "identifier == %@ OR label IN %@", "SystemInputAssistantView",
                    ["Typing Predictions", "Варианты ввода"])
            ).allElementsBoundByIndex.map(\.frame).filter { !$0.isEmpty && $0.intersects(window) }
            let obstructions = [keyboard.frame] + assistants
            let frames =
                [window] + obstructions + actions.allElementsBoundByIndex.map(\.frame)
                + fields.allElementsBoundByIndex.map(\.frame) + bars.allElementsBoundByIndex.map(\.frame)
            let raw = fields.count == 1 ? String(describing: fields.firstMatch.value) : "absent or ambiguous"
            let label = fields.count == 1 ? fields.firstMatch.label : "absent or ambiguous"
            let data = XCTAttachment(
                string: "largest/landscape: \(largest)/\(landscape); pose: \(pose); keyboard: \(keyboardExists); "
                    + "Done ready: \(ready); Done/field/bar counts: \(actions.count)/\(fields.count)/\(bars.count); "
                    + "label: \(label); raw: \(raw); window/keyboard/Done/input/bar: \(frames)\n\n"
                    + app.debugDescription)
            data.name = "Original Account focused input geometry and full AX"
            data.lifetime = .keepAlways; add(data)
            let pixels = XCTAttachment(screenshot: screen)
            pixels.name = "Original Account focused input window · \(largest) · \(landscape)"
            pixels.lifetime = .keepAlways; add(pixels)
            XCTAssertTrue(pose); XCTAssertTrue(keyboardExists); XCTAssertTrue(ready)
            XCTAssertEqual(actions.count, 1); XCTAssertEqual(fields.count, 1); XCTAssertEqual(bars.count, 1)
            let finite = frames.allSatisfy {
                !$0.isNull && !$0.isEmpty && !$0.isInfinite
                    && [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite)
            }
            XCTAssertTrue(finite)
            guard pose, keyboardExists, ready, finite, actions.count == 1, fields.count == 1, bars.count == 1 else {
                return false
            }
            let complete = accountInputIsClear(
                action: actions.firstMatch, field: fields.firstMatch, bar: bars.firstMatch,
                window: window, keyboard: keyboard.frame, obstructions: obstructions)
            XCTAssertTrue(complete)
            guard complete else { return false }
        }
        return true
    }

    private func accountInputIsClear(
        action: XCUIElement, field: XCUIElement, bar: XCUIElement, window: CGRect, keyboard: CGRect,
        obstructions: [CGRect]
    ) -> Bool {
        let done = action.frame, input = field.frame, navigation = bar.frame
        let cancel = bar.buttons.matching(NSPredicate(format: "label == %@", "Cancel"))
        XCTAssertEqual(cancel.count, 1)
        guard cancel.count == 1 else { return false }
        let originalCancel = cancel.firstMatch
        let clear = CGRect(
            x: window.minX, y: max(window.minY, navigation.maxY), width: window.width,
            height: max(
                0,
                min(window.maxY, obstructions.map(\.minY).min() ?? keyboard.minY)
                    - max(window.minY, navigation.maxY)))
        let complete =
            keyboard.intersects(window) && navigation.contains(done) && window.contains(done)
            && clear.contains(input) && window.contains(input) && !done.intersects(input)
            && obstructions.allSatisfy { !done.intersects($0) && !input.intersects($0) }
            && navigation.contains(originalCancel.frame) && !done.intersects(originalCancel.frame)
        XCTAssertGreaterThanOrEqual(done.width, 44); XCTAssertGreaterThanOrEqual(done.height, 44)
        XCTAssertTrue(complete, "The native Done, Cancel and complete active opening must remain separate and clear.")
        XCTAssertEqual(action.label, "Done"); XCTAssertEqual(field.label, "Opening balance")
        XCTAssertEqual(field.value as? String, "450.25")
        XCTAssertTrue(action.isEnabled); XCTAssertTrue(action.isHittable); XCTAssertTrue(field.isHittable)
        XCTAssertTrue(originalCancel.isEnabled); XCTAssertTrue(originalCancel.isHittable)
        return complete && done.width >= 44 && done.height >= 44 && action.label == "Done"
            && field.label == "Opening balance" && field.value as? String == "450.25"
            && action.isEnabled && action.isHittable && field.isHittable
            && originalCancel.isEnabled && originalCancel.isHittable
    }
}

extension NativeCapitalTests {
    private func revealAccountControl(in app: XCUIApplication, saving: Bool) -> Bool {
        let bars = app.navigationBars.matching(identifier: "Edit account")
        let windows = app.windows.containing(.navigationBar, identifier: "Edit account")
        let appeared = bars.firstMatch.waitForExistence(timeout: shellTimeout)
        guard appeared, bars.count == 1, windows.count == 1 else {
            captureAccountSelectionPage(
                in: app, checkpoint: "Opening owner", facts: "bar/window counts: \(bars.count)/\(windows.count)")
            XCTFail("One Edit account window and bar must own the opening input.")
            return false
        }
        let window = windows.firstMatch
        let forms = window.collectionViews.matching(NSPredicate(format: "identifier == %@", ""))
        let names = forms.firstMatch.textFields.matching(identifier: "Account name")
        guard forms.count == 1,
            saving || (names.count == 1 && names.firstMatch.value as? String == "Capital source")
        else {
            captureAccountSelectionPage(
                in: app, checkpoint: "Opening Form", facts: "Form/name counts: \(forms.count)/\(names.count)")
            XCTFail("One native Account Form must contain the original account name before movement.")
            return false
        }
        let form = forms.firstMatch
        let identifier = saving ? "native.accountCorrection.save" : "native.accountCorrection.opening"
        let global = (saving ? app.buttons : app.textFields).matching(identifier: identifier)
        let owned = (saving ? form.buttons : form.textFields).matching(identifier: identifier)
        var movements: [String] = ["arranging: \(identifier)"]
        for movement in 0...4 {
            let full = window.frame, body = form.frame, navigation = bars.firstMatch.frame
            let content = body.intersection(full)
            let indicators = form.otherElements.matching(
                NSPredicate(format: "label BEGINSWITH %@", "Vertical scroll bar")
            )
            .allElementsBoundByIndex.map(\.frame).filter { !$0.isEmpty && $0.intersects(content) }
            let top = max(content.minY, navigation.maxY), bottom = content.maxY
            let viewport = CGRect(x: content.minX, y: top, width: content.width, height: max(0, bottom - top))
            let cells = form.cells.containing(saving ? .button : .textField, identifier: identifier)
            let original = app.textFields.matching(identifier: "native.accountCorrection.opening")
            let ownedOriginal = form.textFields.matching(identifier: "native.accountCorrection.opening")
            let saveState =
                !saving
                || (original.count == 1 && ownedOriginal.count == 1
                    && original.firstMatch.frame == ownedOriginal.firstMatch.frame
                    && ownedOriginal.firstMatch.value as? String == "450.25"
                    && !app.keyboards.firstMatch.exists && !app.shellElement("native.accountCorrection.saved").exists)
            let frames = [full, body, navigation, viewport]
            let finite = frames.allSatisfy {
                !$0.isNull && !$0.isEmpty && !$0.isInfinite
                    && [$0.minX, $0.minY, $0.width, $0.height].allSatisfy(\.isFinite)
            }
            let owner =
                finite && forms.count == 1 && bars.count == 1 && windows.count == 1
                && ShellFrameContainment.contains(body, in: full)
                && ShellFrameContainment.contains(navigation, in: body) && form.isHittable
            var ready = false
            var arranged = false
            var controlFrames: [CGRect] = []
            if owner && global.count == 1 && owned.count == 1 && cells.count == 1 {
                let target = owned.firstMatch, cell = cells.firstMatch.frame
                let targetFrame = target.frame
                controlFrames = [cell, targetFrame]
                arranged =
                    global.firstMatch.frame == targetFrame
                    && ShellFrameContainment.contains(cell, in: viewport)
                    && ShellFrameContainment.contains(targetFrame, in: cell)
                ready =
                    arranged
                    && target.isEnabled && target.isHittable && saveState
                    && (saving ? target.label == "Save" : target.value as? String == "500.00")
                    && cell.width >= 44 && cell.height >= 44
            }
            movements.append(
                "movement \(movement)/4; window/Form/bar/viewport: \(frames); "
                    + "indicator tracks: \(indicators); cell/target: \(controlFrames); "
                    + "global/owned/cell counts: \(global.count)/\(owned.count)/\(cells.count); ready: \(ready)")
            let ambiguous = global.count > 1 || owned.count > 1 || cells.count > 1
            if ready || !owner || !saveState || arranged || ambiguous || movement == 4 || viewport.height <= 88 {
                captureAccountOpening(in: app, window: window, facts: movements.joined(separator: "\n"))
                XCTAssertTrue(ready, "The exact Account control must be complete in its owning Form before one tap.")
                return ready
            }
            var upward = true
            if cells.count == 1 {
                let frame = cells.firstMatch.frame
                guard let compared = ShellFrameContainment.comparisonFrame(frame, in: viewport),
                    compared.width <= viewport.width, compared.height <= viewport.height
                else {
                    captureAccountOpening(in: app, window: window, facts: movements.joined(separator: "\n"))
                    XCTFail("The Account control cell must fit the measured clear Form body.")
                    return false
                }
                upward = compared.maxY > viewport.maxY
            }
            let startY = viewport.minY + viewport.height * (upward ? 0.75 : 0.25)
            let endY = viewport.minY + viewport.height * (upward ? 0.25 : 0.75)
            let origin = window.coordinate(withNormalizedOffset: .zero)
            let start = origin.withOffset(CGVector(dx: viewport.midX - full.minX, dy: startY - full.minY))
            let end = origin.withOffset(CGVector(dx: viewport.midX - full.minX, dy: endY - full.minY))
            movements.append("native drag start/end: (\(viewport.midX),\(startY))/(\(viewport.midX),\(endY))")
            start.press(forDuration: 0.05, thenDragTo: end)
        }
        return false
    }

    private func captureAccountOpening(in app: XCUIApplication, window: XCUIElement, facts: String) {
        let pixels = XCTAttachment(screenshot: window.screenshot())
        pixels.name = "Original Account control before one action"; pixels.lifetime = .keepAlways; add(pixels)
        let hierarchy = XCTAttachment(string: facts + "\n\n" + app.debugDescription)
        hierarchy.name = "Original Account control full AX and movements"
        hierarchy.lifetime = .keepAlways
        add(hierarchy)
    }
}
