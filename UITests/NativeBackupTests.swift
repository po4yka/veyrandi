import XCTest

@MainActor
final class NativeBackupTests: XCTestCase {
    private var originalRecoveryCode = ""
    private var originalBackupFilename = ""
    private static let systemFileDestinationTimeout = 60.0
    func testLocalEncryptedBackupCanBeReviewedWithoutCloudConfiguration() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createVerifiedLocalBackup(in: app)
    }

    func testVerifiedEncryptedBackupHasAReviewedRestoreRoute() async {
        let identity = UUID().uuidString
        let arguments = ShellLaunch.english + ["-native-test-store", identity]
        let app = launchShell(arguments)
        await createVerifiedLocalBackup(in: app)
        guard app.shellElement("native.data.export.verified").exists else { return }
        let restore = app.buttons["native.data.restore.open"]
        for _ in 0..<8 where !restore.exists || !restore.isHittable { app.swipeDown() }
        XCTAssertTrue(restore.waitForExistence(timeout: shellTimeout))
        let ready = await waitForNativeAction(restore, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        restore.tap()
        XCTAssertTrue(app.buttons["native.data.restore.file"].waitForExistence(timeout: shellTimeout))
        guard await prepareOriginalRestore(in: app, name: "Recovered backup") else { return }
        XCTAssertTrue(app.shellElement("native.data.restore.scope").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Recovered backup"].exists)
        XCTAssertTrue(app.shellElement("native.data.restore.capturedAt").exists)
        for family in ["accepted", "current", "trash", "drafts", "pending", "analysis", "attachments"] {
            let count = app.shellElement("native.data.restore.count." + family)
            for _ in 0..<8 where !count.exists { app.swipeUp() }
            XCTAssertTrue(count.exists)
            XCTAssertTrue(count.label.contains("0"))
        }
        let originalOpening = app.staticTexts["€500.00"]
        for _ in 0..<8 where !originalOpening.exists { app.swipeUp() }
        XCTAssertTrue(originalOpening.exists)
        let scope = XCTAttachment(screenshot: app.screenshot())
        scope.name = "Reviewed synthetic private restore scope"; scope.lifetime = .keepAlways; add(scope)
        let confirm = app.buttons["native.data.restore.confirm"]
        for _ in 0..<8 where !confirm.isHittable { app.swipeUp() }
        let confirmReady = await waitForNativeAction(confirm, in: app)
        XCTAssertTrue(confirmReady)
        guard confirmReady else { return }
        confirm.tap()
        XCTAssertTrue(app.shellElement("native.data.restore.saved").waitForExistence(timeout: shellTimeout))
        let saved = XCTAttachment(screenshot: app.screenshot())
        saved.name = "Actual synthetic private restore result"
        saved.lifetime = .keepAlways
        add(saved)
        let open = app.buttons["native.data.restore.openAccepted"]
        let openReady = await waitForNativeAction(open, in: app)
        XCTAssertTrue(openReady)
        guard openReady else { return }
        open.tap()
        assertRestoredContext(in: app)
        app.terminate()
        let relaunched = launchShell(arguments)
        assertRestoredContext(in: relaunched)
    }

    func testBeforeSaveRestorePreparationCanDiscardItsOriginal() async {
        await exerciseFailedPreparation(stage: "before-save", retry: false)
    }

    func testLostAcknowledgementRestorePreparationCanDiscardItsOriginal() async {
        await exerciseFailedPreparation(stage: "lost-ack", retry: false)
    }

    func testLostAcknowledgementRestorePreparationCanReviewOriginalAgain() async {
        await exerciseFailedPreparation(stage: "lost-ack", retry: true)
    }

    func testHiddenRestoreMasksFinancialSourceAndDestinationNames() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await createVerifiedLocalBackup(in: app, accountName: "Secret 500 outgoing")
        let restore = app.buttons["native.data.restore.open"]
        recordRestorePosition(in: app, phase: "before original readiness wait")
        for _ in 0..<8 where !restore.exists || !restore.isHittable { app.swipeDown() }
        let ready = await waitForNativeAction(restore, in: app)
        recordRestorePosition(in: app, phase: "after original readiness wait")
        XCTAssertTrue(ready)
        guard ready else { return }
        restore.tap()
        guard await prepareOriginalRestore(in: app, name: "Recovered 500 owed") else { return }
        XCTAssertTrue(app.shellElement("native.data.restore.scope").waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()
        let hidden = app.shellElement("shell.settings.amounts")
        let settingsNavigation = app.navigationBars["Settings"]
        XCTAssertTrue(settingsNavigation.exists)
        for _ in 0..<6 {
            if hidden.exists && hidden.isHittable && hidden.frame.minY >= settingsNavigation.frame.maxY { break }
            app.swipeDown()
        }
        XCTAssertTrue(hidden.isHittable)
        XCTAssertGreaterThanOrEqual(
            hidden.frame.minY, settingsNavigation.frame.maxY, "The complete switch must be below Settings navigation.")
        guard hidden.isHittable, hidden.frame.minY >= settingsNavigation.frame.maxY else { return }
        recordRestorePosition(in: app, phase: "before hidden restore privacy switch tap")
        setShellSwitch(hidden, to: "1")
        let data = app.buttons["native.settings.data"]
        for _ in 0..<6 where !data.isHittable { app.swipeUp() }
        XCTAssertTrue(data.isHittable)
        guard data.isHittable else { return }
        data.tap()
        XCTAssertFalse(app.staticTexts["Secret 500 outgoing"].exists)
        let returning = app.buttons["native.data.restore.open"]
        XCTAssertTrue(returning.waitForExistence(timeout: shellTimeout))
        returning.tap()
        XCTAssertTrue(app.shellElement("native.data.restore.scope").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.staticTexts["Secret 500 outgoing"].exists)
        XCTAssertFalse(app.staticTexts["Recovered 500 owed"].exists)
        XCTAssertFalse(app.staticTexts["€500.00"].exists)
        let projection = XCTAttachment(screenshot: app.screenshot())
        projection.name = "Hidden adversarial synthetic restore review"
        projection.lifetime = .keepAlways
        add(projection)
    }

    private func recordRestorePosition(in app: XCUIApplication, phase: String) {
        let hierarchy = app.debugDescription
        let geometry = XCTAttachment(string: "phase: \(phase)\n\n" + hierarchy)
        let name = "Original hidden restore readiness · \(phase)"
        geometry.name = name
        geometry.lifetime = .keepAlways
        add(geometry)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name + " screenshot"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }

    func testHiddenRestoredSpaceUsesAcceptedOrdinalAcrossChromeAndEntry() async {
        let arguments = ShellLaunch.english + ["-native-test-store", UUID().uuidString]
        let app = launchShell(arguments)
        let savedName = "€500 household private"
        await createVerifiedLocalBackup(in: app)
        let restore = app.buttons["native.data.restore.open"]
        for _ in 0..<8 where !restore.isHittable { app.swipeDown() }
        let restoreReady = await waitForNativeAction(restore, in: app)
        XCTAssertTrue(restoreReady); guard restoreReady else { return }; restore.tap()
        guard await prepareOriginalRestore(in: app, name: savedName) else { return }
        let confirm = app.buttons["native.data.restore.confirm"]
        for _ in 0..<8 where !confirm.isHittable { app.swipeUp() }
        let confirmReady = await waitForNativeAction(confirm, in: app)
        XCTAssertTrue(confirmReady); guard confirmReady else { return }; confirm.tap()
        XCTAssertTrue(app.shellElement("native.data.restore.saved").waitForExistence(timeout: shellTimeout))
        let open = app.buttons["native.data.restore.openAccepted"]
        let openReady = await waitForNativeAction(open, in: app)
        XCTAssertTrue(openReady); guard openReady else { return }; open.tap()
        let avatar = app.buttons["shell.toolbar.avatar"]
        XCTAssertTrue(avatar.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(avatar.label.contains(savedName))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let hide = app.switches["shell.settings.amounts"]
        XCTAssertTrue(hide.waitForExistence(timeout: shellTimeout)); setShellSwitch(hide, to: "1")
        XCTAssertEqual(hide.value as? String, "1"); app.buttons["shell.sheet.close"].tap()
        XCTAssertTrue(avatar.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(avatar.label, "Space: Local space 2")
        XCTAssertFalse(app.staticTexts[savedName].exists)
        let root = XCTAttachment(screenshot: app.screenshot())
        root.name = "Hidden actual restored-space root and neutral ordinal avatar"
        root.lifetime = .keepAlways; add(root)
        app.buttons["shell.toolbar.add"].tap()
        XCTAssertTrue(app.shellElement("native.entry.chooser").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Local space 2"].firstMatch.exists)
        XCTAssertFalse(app.staticTexts[savedName].exists)
        app.buttons["native.entry.manual"].tap()
        XCTAssertTrue(app.shellElement("native.entry.form").waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(app.shellElement("native.entry.space").label, "Local space 2")
        app.buttons["native.entry.cancel"].tap()
        app.buttons["Discard draft"].tap()
        let returned = await waitForNativeAction(avatar, in: app)
        XCTAssertTrue(returned); guard returned else { return }
        XCTAssertFalse(app.shellElement("native.entry.form").exists)
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        XCTAssertFalse(app.staticTexts[savedName].exists)
        XCTAssertTrue(hide.waitForExistence(timeout: shellTimeout)); setShellSwitch(hide, to: "0")
        XCTAssertEqual(hide.value as? String, "0"); app.buttons["shell.sheet.close"].tap()
        XCTAssertTrue(avatar.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(avatar.label.contains(savedName))
        app.terminate(); app.launchArguments = arguments; app.launch()
        XCTAssertTrue(avatar.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(avatar.label.contains(savedName))
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(account.label.contains("€500.00"))
    }

    func prepareOriginalRestore(in app: XCUIApplication, name destinationName: String) async -> Bool {
        guard chooseOriginalBackup(in: app) else { return false }
        let name = app.textFields["native.data.restore.name"]
        let nameReady = await waitForNativeAction(name, in: app)
        if !nameReady {
            recordRestorePosition(in: app, phase: "after sole file tap and original name readiness failure")
        }
        XCTAssertTrue(nameReady)
        guard nameReady else { return false }
        name.tap(); name.typeText(destinationName)
        let enteredDestination = name.value as? String
        XCTAssertEqual(enteredDestination, destinationName)
        guard enteredDestination == destinationName else { return false }
        let code = app.secureTextFields["native.data.restore.code"]
        code.tap(); code.typeText(originalRecoveryCode)
        guard await dismissRestoreInput(in: app) else { return false }
        let retainedDestination = name.value as? String
        XCTAssertEqual(retainedDestination, destinationName, "Done must retain the new destination.")
        guard retainedDestination == destinationName else { return false }
        let review = app.buttons["native.data.restore.review"]
        let reviewReady = await waitForNativeAction(review, in: app)
        XCTAssertTrue(reviewReady)
        guard reviewReady else { return false }
        review.tap()
        return true
    }

    private func dismissRestoreInput(in app: XCUIApplication) async -> Bool {
        let code = app.secureTextFields["native.data.restore.code"]
        let secureValue = code.value as? String
        let codePresent = secureValue?.isEmpty == false
        XCTAssertTrue(codePresent, "Restore must have secure input before Done.")
        guard codePresent,
            let done = verifiedNativeInputDone(
                in: app, identifier: "native.data.restore.inputDone", capturingWindow: false)
        else { return false }
        done.tap()
        let dismissed = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in
                MainActor.assumeIsolated { !app.keyboards.firstMatch.exists && !done.exists }
            }, object: nil)
        let result = await XCTWaiter.fulfillment(of: [dismissed], timeout: shellTimeout)
        XCTAssertEqual(result, .completed, "Restore input and its accessory must dismiss before Review.")
        let codeRetained = code.value as? String == secureValue
        XCTAssertTrue(codeRetained, "Done must retain secure input until the original Review.")
        XCTAssertTrue(code.exists); XCTAssertTrue(app.buttons["native.data.restore.review"].exists)
        XCTAssertFalse(app.shellElement("native.data.restore.scope").exists)
        XCTAssertFalse(app.shellElement("native.data.restore.saved").exists)
        return result == .completed && codeRetained
    }

    private func chooseOriginalBackup(in app: XCUIApplication) -> Bool {
        app.buttons["native.data.restore.file"].tap()
        let browse = app.buttons["Browse"].firstMatch
        XCTAssertTrue(browse.waitForExistence(timeout: shellTimeout))
        guard browse.exists else { return false }
        browse.tap()
        let local = app.staticTexts["On My iPhone"].firstMatch
        XCTAssertTrue(local.waitForExistence(timeout: shellTimeout))
        guard local.exists else { return false }
        local.tap()
        let picker = XCTAttachment(screenshot: app.screenshot())
        picker.name = "Actual local backup import location"; picker.lifetime = .keepAlways; add(picker)
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = "Actual local backup import hierarchy"; hierarchy.lifetime = .keepAlways; add(hierarchy)
        let files = app.collectionViews["File View"].firstMatch
        XCTAssertTrue(files.waitForExistence(timeout: shellTimeout))
        guard files.exists else { return false }
        let stem = (originalBackupFilename as NSString).deletingPathExtension
        let original = files.cells.matching(
            NSPredicate(
                format: "identifier == %@ OR identifier == %@", originalBackupFilename + ", backup", stem + ", backup")
        ).firstMatch
        for _ in 0..<8 {
            if original.exists && original.isHittable { break }
            files.swipeUp()
        }
        let exists = original.waitForExistence(timeout: shellTimeout)
        let reachable = exists && original.isHittable
        if !reachable {
            let missing = XCTAttachment(string: app.debugDescription)
            missing.name = "Exact original backup unavailable after bounded File View navigation"
            missing.lifetime = .keepAlways; add(missing)
        }
        XCTAssertTrue(exists, "The exact original backup must be present in the observed local file grid.")
        XCTAssertTrue(reachable, "The exact original backup must be reachable before selecting it.")
        guard reachable else { return false }
        recordRestorePosition(in: app, phase: "exact original backup before sole file tap")
        original.tap()
        return true
    }

    private func assertRestoredContext(in app: XCUIApplication) {
        let avatar = app.shellElement("shell.toolbar.avatar")
        XCTAssertTrue(avatar.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(avatar.label.contains("Recovered backup"), "The avatar must name the restored space.")
        let account = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: app)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(account.label.contains("€500.00"))
        XCTAssertTrue(account.label.contains("Backup source"))
    }

    private func openBackupSettings(_ identifier: String, in app: XCUIApplication, accountName: String) async {
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        app.buttons["EUR"].firstMatch.tap()
        app.shellElement("native.setup.continue").tap()
        let name = app.textFields["native.setup.account"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        name.tap(); name.typeText(accountName)
        let opening = app.textFields["native.setup.opening"]
        opening.tap()
        guard waitForNativeKeyboard(in: app) else { return }
        opening.typeText("500")
        let ready = await waitForNativeAction(app.buttons["native.setup.save"], in: app, requiresVisibleKeyboard: true)
        XCTAssertTrue(ready)
        guard ready else { return }
        app.buttons["native.setup.save"].tap()
        XCTAssertTrue(app.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let destination = app.buttons[identifier]
        for _ in 0..<5 where !destination.isHittable { app.swipeUp() }
        XCTAssertTrue(destination.waitForExistence(timeout: shellTimeout))
        guard destination.exists else { return }
        destination.tap()
    }

    func createVerifiedLocalBackup(in app: XCUIApplication, accountName: String = "Backup source") async {
        await openBackupSettings("native.settings.data", in: app, accountName: accountName)
        XCTAssertTrue(app.buttons["native.data.backup.new"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.data.backup.new"].tap()
        XCTAssertTrue(app.shellElement("native.data.backup.scope").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.shellElement(accountName).exists)
        originalBackupFilename = app.shellElement("native.data.export.filename").label
        let scope = XCTAttachment(screenshot: app.screenshot())
        scope.name = "Reviewed synthetic backup scope"
        scope.lifetime = .keepAlways
        add(scope)
        let attachments = app.shellElement("native.data.export.attachments")
        for _ in 0..<5 where !attachments.exists { app.swipeUp() }
        XCTAssertTrue(attachments.exists)
        XCTAssertTrue(attachments.label.contains("0"))
        await reviewRecoveryAndPresentDestination(in: app)
    }

    private func reviewRecoveryAndPresentDestination(in app: XCUIApplication) async {
        let review = app.buttons["native.data.backup.confirm"]
        for _ in 0..<8 where !review.exists || !review.isHittable { app.swipeUp() }
        XCTAssertTrue(review.waitForExistence(timeout: shellTimeout))
        let reviewReady = await waitForNativeAction(review, in: app)
        XCTAssertTrue(reviewReady)
        guard reviewReady else { return }
        review.tap()
        XCTAssertTrue(app.shellElement("native.data.backup.recoveryCode").waitForExistence(timeout: shellTimeout))
        originalRecoveryCode = app.shellElement("native.data.backup.recoveryCode").label
        let kept = app.shellElement("native.data.backup.codeKept")
        for _ in 0..<5 where !kept.isHittable { app.swipeUp() }
        XCTAssertTrue(kept.isHittable)
        guard kept.isHittable else { return }
        setShellSwitch(kept, to: "1")
        let confirm = app.buttons["native.data.backup.recovery.confirm"]
        for _ in 0..<5 where !confirm.isHittable { app.swipeUp() }
        let confirmReady = await waitForNativeAction(confirm, in: app)
        XCTAssertTrue(confirmReady)
        guard confirmReady else { return }
        confirm.tap()
        let save = app.buttons["native.data.export.save"]
        for _ in 0..<5 where !save.exists || !save.isHittable { app.swipeUp() }
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout))
        let saveReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(saveReady)
        guard saveReady else { return }
        save.tap()
        let systemSave = app.buttons["Save"].firstMatch
        let presented = systemSave.waitForExistence(timeout: Self.systemFileDestinationTimeout)
        let hierarchy = XCTAttachment(string: app.debugDescription)
        hierarchy.name = "Synthetic backup destination hierarchy"
        hierarchy.lifetime = .keepAlways
        add(hierarchy)
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = "Synthetic backup destination"
        screen.lifetime = .keepAlways
        add(screen)
        XCTAssertTrue(presented, "The real file exporter must present a destination before any delivery claim")
        guard presented else { return }
        await saveToObservedLocalDestination(in: app)
    }

    private func saveToObservedLocalDestination(in app: XCUIApplication) async {
        XCTAssertTrue(app.staticTexts["On My iPhone"].firstMatch.exists)
        guard app.staticTexts["On My iPhone"].firstMatch.exists else { return }
        let save = app.buttons["Save"].firstMatch
        let ready = await waitForNativeAction(save, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        save.tap()
        XCTAssertTrue(app.shellElement("native.data.export.verified").waitForExistence(timeout: shellTimeout))
        let result = XCTAttachment(screenshot: app.screenshot())
        result.name = "Verified synthetic local backup"
        result.lifetime = .keepAlways
        add(result)

    }
}

extension NativeBackupTests {
    private func exerciseFailedPreparation(stage: String, retry: Bool) async {
        let arguments =
            ShellLaunch.english + [
                "-native-test-store", UUID().uuidString, "-native-test-restore-retain", stage,
            ]
        let app = launchShell(arguments)
        await createVerifiedLocalBackup(in: app)
        guard app.shellElement("native.data.export.verified").exists else { return }
        let restore = app.buttons["native.data.restore.open"]
        for _ in 0..<8 where !restore.isHittable { app.swipeDown() }
        let ready = await waitForNativeAction(restore, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        restore.tap()
        guard await prepareOriginalRestore(in: app, name: "Original failed copy") else { return }
        let discard = app.buttons["native.data.restore.discardOriginal"]
        XCTAssertTrue(discard.waitForExistence(timeout: shellTimeout))
        let file = app.buttons["native.data.restore.file"]
        let name = app.textFields["native.data.restore.name"]
        XCTAssertFalse(file.isEnabled)
        XCTAssertFalse(name.isEnabled)
        XCTAssertFalse(app.shellElement("native.data.restore.scope").exists)
        XCTAssertFalse(app.shellElement("native.data.restore.saved").exists)
        let failed = XCTAttachment(screenshot: app.screenshot())
        failed.name = "Actual synthetic failed restore retention " + stage
        failed.lifetime = .keepAlways; add(failed)
        if retry {
            let review = app.buttons["native.data.restore.review"]
            let retryReady = await waitForNativeAction(review, in: app)
            XCTAssertTrue(retryReady)
            guard retryReady else { return }
            review.tap()
            XCTAssertTrue(app.shellElement("native.data.restore.scope").waitForExistence(timeout: shellTimeout))
            XCTAssertTrue(app.staticTexts["Original failed copy"].exists)
            XCTAssertFalse(app.shellElement("native.data.restore.saved").exists)
        } else {
            await discardFailedOriginal(in: app)
        }
        app.terminate()
        let reopened = launchShell(arguments)
        XCTAssertTrue(reopened.shellElement("shell.toolbar.avatar").waitForExistence(timeout: shellTimeout))
        let account = reopened.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .firstMatch
        revealNativeOverview(account, in: reopened)
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(account.label.contains("€500.00") && account.label.contains("Backup source"))
        if retry { await resumeFailedOriginalAfterRelaunch(in: reopened) }
    }

    private func discardFailedOriginal(in app: XCUIApplication) async {
        let discard = app.buttons["native.data.restore.discardOriginal"]
        let file = app.buttons["native.data.restore.file"], name = app.textFields["native.data.restore.name"]
        let discardReady = await waitForNativeAction(discard, in: app)
        XCTAssertTrue(discardReady)
        guard discardReady else { return }
        discard.tap()
        let confirm = app.buttons["native.data.restore.discard.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        confirm.tap()
        let restoredInputs = NSPredicate(format: "isEnabled == true")
        let completed = XCTNSPredicateExpectation(predicate: restoredInputs, object: file)
        let discarded = await XCTWaiter.fulfillment(of: [completed], timeout: shellTimeout)
        XCTAssertEqual(discarded, .completed)
        XCTAssertTrue(name.isEnabled)
        XCTAssertFalse(discard.exists)
        XCTAssertFalse(app.shellElement("native.data.restore.saved").exists)
    }

    private func resumeFailedOriginalAfterRelaunch(in app: XCUIApplication) async {
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        let data = app.buttons["native.settings.data"]
        for _ in 0..<8 where !data.isHittable { app.swipeUp() }
        let dataReady = await waitForNativeAction(data, in: app)
        XCTAssertTrue(dataReady)
        guard dataReady else { return }
        data.tap()
        let restore = app.buttons["native.data.restore.open"]
        let restoreReady = await waitForNativeAction(restore, in: app)
        XCTAssertTrue(restoreReady)
        guard restoreReady else { return }
        restore.tap()
        let pending = app.buttons.matching(
            NSPredicate(format: "identifier BEGINSWITH %@", "native.data.restore.resume.")
        ).firstMatch
        for _ in 0..<8 where !pending.isHittable { app.swipeUp() }
        let pendingReady = await waitForNativeAction(pending, in: app)
        XCTAssertTrue(pendingReady)
        guard pendingReady else { return }
        pending.tap()
        let code = app.secureTextFields["native.data.restore.code"]
        for _ in 0..<8 where !code.isHittable { app.swipeDown() }
        let codeReady = await waitForNativeAction(code, in: app)
        XCTAssertTrue(codeReady)
        guard codeReady else { return }
        code.tap(); code.typeText(originalRecoveryCode)
        XCTAssertFalse(app.textFields["native.data.restore.name"].exists)
        guard await dismissRestoreInput(in: app) else { return }
        XCTAssertFalse(app.textFields["native.data.restore.name"].exists)
        let review = app.buttons["native.data.restore.review"]
        let reviewReady = await waitForNativeAction(review, in: app)
        XCTAssertTrue(reviewReady)
        guard reviewReady else { return }
        review.tap()
        XCTAssertTrue(app.shellElement("native.data.restore.scope").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Original failed copy"].exists)
        XCTAssertFalse(app.shellElement("native.data.restore.saved").exists)
    }
}

extension NativeBackupTests {
    func testDeletingAManagedBackupRequiresConfirmationForItsFile() async {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        await openBackupSettings("native.settings.backup", in: app, accountName: "Synthetic backup")
        let create = app.buttons["native.backup.now"]
        XCTAssertTrue(create.waitForExistence(timeout: shellTimeout))
        create.tap()
        let entry = app.buttons["native.backup.delete.open"]
        let ready = await waitForNativeAction(entry, in: app)
        XCTAssertTrue(ready)
        guard ready else { return }
        entry.tap()
        let copy = app.buttons["native.backup.delete.managed"].firstMatch
        XCTAssertTrue(copy.waitForExistence(timeout: shellTimeout))
        copy.tap()
        let alert = app.alerts.firstMatch
        let confirm = alert.buttons["native.backup.delete.confirm"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(
            alert.staticTexts.matching(NSPredicate(format: "label ENDSWITH %@", ".backup")).firstMatch.exists)
        alert.buttons["native.backup.delete.cancel"].firstMatch.tap()
        XCTAssertTrue(alert.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(copy.exists)
        copy.tap()
        confirm.tap()
        XCTAssertTrue(copy.waitForNonExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["native.backup.delete.choose"].exists)
    }
}
