import Foundation
import XCTest

@MainActor
final class ShellSheetTests: XCTestCase {
    private static let englishFooter =
        "Hides amounts and the digits in names. The setting stays after the app restarts."
    private static let russianFooter =
        "Скрывает суммы и цифры в названиях. Настройка сохраняется после перезапуска приложения."

    func testAddAndSettingsCloseRetainOriginAndReturnVoiceOverFocusWhenAvailable() async throws {
        let app = await launchAcceptedShell(ShellLaunch.english)
        let voiceOver = XCUIDevice.shared.voiceOverService
        let wasEnabled = voiceOver.isEnabled
        addTeardownBlock { @MainActor in
            do {
                if voiceOver.isEnabled != wasEnabled {
                    if wasEnabled { try voiceOver.enable() } else { try voiceOver.disable() }
                }
                XCTAssertEqual(voiceOver.isEnabled, wasEnabled, "Restore the initial VoiceOver state.")
                let state = XCTAttachment(
                    string: "Initial VoiceOver enabled: \(wasEnabled); restored: \(voiceOver.isEnabled)")
                state.name = "VoiceOver state restored before app termination"
                state.lifetime = .keepAlways
                self.add(state)
            } catch {
                XCTFail("Restoring the original VoiceOver state failed: \(error)")
            }
        }
        if !wasEnabled { try voiceOver.enable() }
        XCTAssertTrue(voiceOver.isEnabled)
        for (identifier, label, modal, closeID, closeLabel) in [
            ("shell.toolbar.add", "Add", "native.entry.form", "native.entry.cancel", "Cancel"),
            ("shell.toolbar.avatar", "Settings · Personal", "shell.settings.amounts", "shell.sheet.close", "Close"),
        ] {
            let origins = app.buttons.matching(identifier: identifier)
            XCTAssertTrue(origins.firstMatch.waitForExistence(timeout: shellTimeout))
            XCTAssertEqual(origins.count, 1)
            let origin = origins.firstMatch
            XCTAssertEqual(origin.label, label)
            XCTAssertTrue(origin.isEnabled)
            XCTAssertTrue(origin.isHittable)
            origin.tap()
            try await assertCurrentVoiceOverSpeech(label, in: app, checkpoint: "origin selected")
            origin.doubleTap()
            let presented = app.shellElement(modal)
            XCTAssertTrue(presented.waitForExistence(timeout: shellTimeout))
            let closes = app.buttons.matching(identifier: closeID)
            XCTAssertTrue(closes.firstMatch.waitForExistence(timeout: shellTimeout))
            XCTAssertEqual(closes.count, 1)
            try await assertCurrentVoiceOverSpeech(
                label, in: app, expectingOrigin: false, checkpoint: "before Close")
            let close = closes.firstMatch
            XCTAssertEqual(close.label, closeLabel)
            close.tap()
            try await assertCurrentVoiceOverSpeech(closeLabel, in: app, checkpoint: "Close selected")
            close.doubleTap()
            XCTAssertTrue(close.waitForNonExistence(timeout: shellTimeout), "The modal must close.")
            XCTAssertTrue(presented.waitForNonExistence(timeout: shellTimeout))
            XCTAssertTrue(shellTabButton(.overview, in: app).isSelected)
            XCTAssertEqual(origins.count, 1)
            XCTAssertTrue(origin.isEnabled)
            XCTAssertTrue(origin.isHittable)
            try await assertCurrentVoiceOverSpeech(label, in: app)
        }
    }

    func testAddOpensManualChooserOnEveryRoot() async {
        let app = await launchAcceptedShell(ShellLaunch.english)

        for root in ShellRoot.allCases {
            selectShellRoot(root, in: app)
            openShellSheet(from: "shell.toolbar.add", in: app)

            app.openEntryMethods()
            let message = app.buttons["native.entry.manual"]
            XCTAssertTrue(
                message.waitForExistence(timeout: shellTimeout), "The actual Manual chooser must show on \(root).")
            XCTAssertEqual(message.label, "Full form")
            XCTAssertFalse(app.buttons["Save"].exists, "The Add sheet must offer no Save on \(root).")

            closeShellSheet(in: app)
            XCTAssertTrue(shellTabButton(root, in: app).isSelected, "Closing Add must keep \(root) selected.")
        }
    }

    func testAvatarOpensSettingsWithThePrivacySection() async throws {
        let app = await launchAcceptedShell(ShellLaunch.english)

        for root in ShellRoot.allCases {
            selectShellRoot(root, in: app)
            openShellSheet(from: "shell.toolbar.avatar", in: app)

            try assertSettingsRows(
                in: app, root: root, title: "Hide amounts", section: "Privacy", footer: Self.englishFooter)

            closeShellSheet(in: app)
            XCTAssertTrue(shellTabButton(root, in: app).isSelected, "Closing Settings must keep \(root).")
        }
    }

    func testAvatarOpensSettingsOnEveryRoot() {
        let app = launchShell(ShellLaunch.english)
        let skip = app.buttons["native.longevity.offer.skip"]
        let avatar = app.buttons["shell.toolbar.avatar"]
        let ready = pollUntil(holding: 3) { skip.exists || (avatar.exists && avatar.isHittable) }
        XCTAssertEqual(ready, .completed)
        if skip.exists {
            skip.tap()
            XCTAssertTrue(skip.waitForNonExistence(timeout: shellTimeout))
        }
        assertAvatarSettings(in: app)
    }

    func testAvatarOpensSettingsAfterFreshSetupOnEveryRoot() async {
        assertAvatarSettings(in: await launchAcceptedShell(ShellLaunch.english))
    }

    private func assertAvatarSettings(in app: XCUIApplication) {
        for root in ShellRoot.allCases {
            selectShellRoot(root, in: app)
            guard assertNativeAvatarOpensSettings(root, russian: false, in: app) else { return }
        }
    }

    func testRussianSheets() async throws {
        let app = await launchAcceptedShell(ShellLaunch.russian)
        selectShellRoot(.overview, in: app)

        openShellSheet(from: "shell.toolbar.add", in: app)
        app.openEntryMethods()
        let manual = app.buttons["native.entry.manual"]
        XCTAssertTrue(manual.waitForExistence(timeout: shellTimeout), "The actual Manual chooser must show.")
        XCTAssertEqual(manual.label, "Полная форма")
        let space = app.shellElement("native.entry.chooser").staticTexts["Сохранится в «Личное»"].firstMatch
        XCTAssertTrue(space.waitForExistence(timeout: shellTimeout), "The chooser must show the accepted space.")
        XCTAssertEqual(space.label, "Сохранится в «Личное»")
        let quick = app.buttons["native.entry.amountFirst"]
        XCTAssertEqual(quick.label, "Быстрый ввод")
        XCTAssertTrue(quick.isHittable && manual.isHittable)
        XCTAssertLessThanOrEqual(quick.frame.maxX, manual.frame.minX)
        XCTAssertTrue(app.staticTexts["Автозаполнение"].exists)
        XCTAssertFalse(app.staticTexts["С помощью ИИ"].exists)
        XCTAssertFalse(app.buttons["Save"].exists)
        XCTAssertFalse(app.buttons["Сохранить"].exists, "The Add chooser must offer no Save.")
        closeShellSheet(in: app)

        openShellSheet(from: "shell.toolbar.avatar", in: app)
        try assertSettingsRows(
            in: app, root: .overview, title: "Скрыть суммы", section: "Конфиденциальность",
            footer: Self.russianFooter)
        closeShellSheet(in: app)
    }

    func testManualChooserTextStaysInsideTheSheetAtTheLargestTextSize() async throws {
        try await assertAddFits(
            ShellLaunch.english + ShellLaunch.largestText,
            title: "Full form", detail: "Type and account", spaceName: "Saves to Personal",
            language: "en-US")
    }

    func testRussianManualChooserTextStaysInsideTheSheetAtTheLargestTextSize() async throws {
        try await assertAddFits(
            ShellLaunch.russian + ShellLaunch.largestText,
            title: "Полная форма", detail: "Тип и счёт", spaceName: "Сохранится в «Личное»",
            language: "ru-RU")
    }

    private func assertCurrentVoiceOverSpeech(
        _ label: String, in app: XCUIApplication, expectingOrigin: Bool = true,
        checkpoint: String = "after Close"
    ) async throws {
        let voiceOver = XCUIDevice.shared.voiceOverService
        let expectedWords = label.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
        var utterance = ""
        var serviceError: (any Error)?
        var matched = false
        var noSpeechCount = 0
        let focused = XCTNSPredicateExpectation(
            predicate: NSPredicate { _, _ in
                MainActor.assumeIsolated {
                    if matched || serviceError != nil { return true }
                    do {
                        utterance = try voiceOver.currentSpeech().utterance
                        let words = utterance.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted)
                            .filter { !$0.isEmpty }
                        let isOrigin =
                            !expectedWords.isEmpty && words == expectedWords + ["button"]
                        matched =
                            expectingOrigin
                            ? isOrigin : !utterance.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isOrigin
                        return matched
                    } catch let error as XCUIVoiceOverService.Error where error.code == .noSpeech {
                        noSpeechCount += 1
                        return false
                    } catch {
                        serviceError = error
                        return true
                    }
                }
            }, object: nil)
        let result = await XCTWaiter.fulfillment(of: [focused], timeout: shellTimeout)
        let evidence = XCTAttachment(
            string:
                "Expect origin: \(expectingOrigin); complete origin label: \(label); current utterance: \(utterance); "
                + "no-speech observations: \(noSpeechCount); service error: \(String(describing: serviceError))\n"
                + app.debugDescription)
        evidence.name = "Actual VoiceOver focus \(checkpoint) · " + label
        evidence.lifetime = .keepAlways
        add(evidence)
        attachScreen(named: "Actual VoiceOver focus \(checkpoint) · " + label)
        if let serviceError { throw serviceError }
        guard result == .completed else {
            let failure =
                "VoiceOver focus \(checkpoint); complete label: \(label); expect origin: \(expectingOrigin); "
                + "waiter result: \(result); actual utterance: \(utterance.debugDescription); "
                + "no-speech observations: \(noSpeechCount)"
            print(failure)
            throw NSError(
                domain: "VeyrandiUITests.VoiceOverFocus", code: 1,
                userInfo: [NSLocalizedDescriptionKey: failure])
        }
    }

    private func assertAddFits(
        _ arguments: [String], title: String, detail: String, spaceName: String, language: String
    ) async throws {
        let systemAppearance = try ShellSystemAppearance()
        defer {
            restoreShellPortrait()
            systemAppearance.restore()
        }
        restoreShellPortrait()
        for appearance in [XCUIDevice.Appearance.light, .dark] {
            XCUIDevice.shared.orientation = .portrait
            try systemAppearance.set(appearance)
            let app = await launchAcceptedShell(arguments)
            selectShellRoot(.planning, in: app)
            XCTAssertTrue(app.shellElement("shell.root.planning").waitForExistence(timeout: shellTimeout))
            let ready = try await waitForShellCanvas(
                in: app.shellElement("shell.root.planning"), appearance: appearance)
            XCTAssertTrue(ready, "The real foreground Planning canvas must reach the requested appearance.")
            for landscape in [false, true] {
                XCUIDevice.shared.orientation = landscape ? .landscapeLeft : .portrait
                XCTAssertTrue(waitForShellWindow(in: app, landscape: landscape), "The native window must rotate.")
                XCTAssertTrue(
                    shellTabButton(.planning, in: app).isSelected,
                    "Appearance and rotation must keep Planning selected.")
                XCTAssertTrue(app.shellElement("shell.root.planning").waitForExistence(timeout: shellTimeout))
                attachScreen(named: "Largest Add root \(appearance) \(landscape ? "landscape" : "portrait")")
                openShellSheet(from: "shell.toolbar.add", in: app)
                app.openEntryMethods()
                let window = app.windows.firstMatch.frame
                let chooser = app.shellElement("native.entry.chooser")
                let methods = chooser.buttons.matching(identifier: "native.entry.manual")
                let renderedTitle = methods.firstMatch
                XCTAssertTrue(renderedTitle.waitForExistence(timeout: shellTimeout))
                XCTAssertEqual(methods.count, 1)
                XCTAssertEqual(renderedTitle.label, title)
                XCTAssertEqual(renderedTitle.images.count, 0)
                XCTAssertTrue(renderedTitle.isHittable)
                XCTAssertTrue(window.contains(renderedTitle.frame), "The complete card must fit in the window.")
                attachScreen(named: "Largest Add \(appearance) \(landscape ? "landscape" : "portrait")")
                try assertRenderedShellText(
                    renderedTitle, iconFrame: nil, equals: "\(title) \(detail)", language: language,
                    appearance: appearance)
                let space = chooser.staticTexts[spaceName].firstMatch
                XCTAssertTrue(space.waitForExistence(timeout: shellTimeout))
                XCTAssertEqual(space.label, spaceName)
                XCTAssertTrue(window.contains(space.frame), "The actual sheet space must fit.")
                try assertRenderedShellText(
                    space, iconFrame: nil, equals: spaceName, language: language, appearance: appearance)
                closeShellSheet(in: app)
                XCTAssertTrue(shellTabButton(.planning, in: app).isSelected, "Closing Add must keep Planning selected.")
            }
            app.terminate()
        }
    }

    private func attachScreen(named name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func assertSettingsRows(
        in app: XCUIApplication, root: ShellRoot, title: String, section: String, footer: String
    ) throws {
        let toggle = app.shellElement("shell.settings.amounts")
        XCTAssertTrue(toggle.waitForExistence(timeout: shellTimeout), "The switch must exist on \(root).")
        XCTAssertEqual(toggle.label, title)
        XCTAssertEqual(toggle.value as? String, "0", "Amounts must be shown at the start on \(root).")
        XCTAssertTrue(toggle.isEnabled)
        let form = app.collectionViews.containing(.switch, identifier: "shell.settings.amounts").firstMatch
        let nodes = try form.snapshot().allDescendants
        for text in [title, footer] {
            XCTAssertEqual(
                nodes.filter { $0.elementType == .staticText && $0.label == text }.count, 1,
                "The original privacy phrase must appear exactly once in Settings (\(root)).")
        }
        let privacyRows = nodes.filter { cell in
            cell.elementType == .cell && cell.allDescendants.contains { $0.identifier == "shell.settings.amounts" }
        }
        XCTAssertEqual(privacyRows.count, 1, "Settings must hold exactly one amounts privacy row (\(root)).")
        let privacy = try XCTUnwrap(privacyRows.first)
        XCTAssertEqual(
            privacy.allDescendants.filter {
                $0.elementType == .switch && $0.identifier == "shell.settings.amounts"
            }.count, 1, "The Privacy group must contain one identified amounts switch.")
        XCTAssertEqual(privacy.allDescendants.filter { $0.elementType == .button }.count, 0)
        XCTAssertTrue(privacy.isEnabled)
        let privacyLink = app.buttons["native.settings.privacy"]
        showCoreControl(privacyLink, in: app)
        XCTAssertEqual(privacyLink.label, section)
        let appearanceLink = app.buttons["native.settings.appearance"]
        showCoreControl(appearanceLink, in: app)
        XCTAssertTrue(appearanceLink.exists && appearanceLink.isHittable)
    }
}
