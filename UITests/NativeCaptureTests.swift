import Foundation
import XCTest

extension NativeEntryTests {
    func chooseCaptureAccount(_ app: XCUIApplication) {
        let account = app.shellElement("native.capture.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap()
        let source = app.buttons["Entry source · EUR"].firstMatch
        XCTAssertTrue(source.waitForExistence(timeout: shellTimeout))
        source.tap()
    }

    func testManualCorrectionCannotTurnDollarsIntoEuros() {
        let app = launchEntryShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        app.shellElement("shell.toolbar.add").tap()
        app.openEntryMethods()
        let method = app.shellElement("native.entry.capture.text")
        XCTAssertTrue(method.waitForExistence(timeout: shellTimeout))
        method.tap()
        let text = app.shellElement("native.capture.text")
        XCTAssertTrue(text.waitForExistence(timeout: shellTimeout))
        text.tap(); text.typeText("Coffee 12 USD")
        app.buttons["native.capture.analyze"].tap()
        let source = app.buttons["Source and corrections"].firstMatch
        XCTAssertTrue(source.waitForExistence(timeout: shellTimeout))
        source.tap()
        let edit = app.buttons["native.capture.edit"]
        XCTAssertTrue(edit.waitForExistence(timeout: shellTimeout))
        chooseCaptureAccount(app)
        XCTAssertTrue(edit.isEnabled)
        XCTAssertFalse(app.buttons["native.capture.save"].isEnabled)
        edit.tap()
        let amount = app.textFields["native.entry.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse((amount.value as? String ?? "").contains("12"))
        let save = app.shellElement("native.entry.save")
        XCTAssertTrue(save.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(save.isEnabled)
        capture(app, name: "Foreign capture requires a new amount")
    }

    func testHiddenTextReviewConcealsSourceAndAmounts() {
        let app = launchEntryShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        let privacy = openShellMoreMenu(root: .overview, in: app)
        XCTAssertEqual(privacy.label, "Hide amounts")
        chooseShellMenuItem(privacy, root: .overview)
        app.shellElement("shell.toolbar.add").tap()
        app.openEntryMethods()
        let method = app.shellElement("native.entry.capture.text")
        XCTAssertTrue(method.waitForExistence(timeout: shellTimeout))
        method.tap()
        XCTAssertTrue(app.buttons["native.capture.example"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.capture.example"].tap()
        app.buttons["native.capture.analyze"].tap()
        let account = app.shellElement("native.capture.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap()
        app.buttons["Entry source · EUR"].tap()
        XCTAssertEqual(app.buttons["native.capture.save"].value as? String, "Selected 2 of 2")
        let card = app.switches.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.capture.card."))
            .firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(card.label.contains("Amount hidden"))
        app.buttons["Source and corrections"].firstMatch.tap()
        XCTAssertTrue(app.buttons["native.capture.edit"].firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.buttons["native.capture.sourceExcerpt"].firstMatch.exists)
        let exposed = NSPredicate(format: "label CONTAINS %@ OR label CONTAINS %@", "4.50", "12.00")
        XCTAssertFalse(app.descendants(matching: .any).matching(exposed).firstMatch.exists)
    }

    func testTextCardReviewSavesEveryCheckedCard() async {
        let app = launchEntryShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        app.shellElement("shell.toolbar.add").tap()
        app.openEntryMethods()
        let method = app.shellElement("native.entry.capture.text")
        XCTAssertTrue(method.waitForExistence(timeout: shellTimeout))
        method.tap()
        XCTAssertTrue(app.shellElement("native.capture.path.device").waitForExistence(timeout: shellTimeout))
        app.buttons["native.capture.example"].tap()
        app.buttons["native.capture.analyze"].tap()
        let summary = app.shellElement("native.capture.summary")
        XCTAssertTrue(summary.waitForExistence(timeout: shellTimeout))
        chooseCaptureAccount(app)
        XCTAssertEqual(summary.label, "Two expenses: Coffee €4.50 and lunch €12.00.")
        XCTAssertEqual(app.buttons["native.capture.save"].value as? String, "Selected 2 of 2")
        app.buttons["Source and corrections"].firstMatch.tap()
        let source = app.buttons["native.capture.sourceExcerpt"].firstMatch
        XCTAssertTrue(source.waitForExistence(timeout: shellTimeout))
        showCoreControl(source, in: app)
        source.tap()
        XCTAssertTrue(
            app.staticTexts["From: Coffee 4.50, lunch 12.00"].firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(app.buttons["native.capture.save"].value as? String, "Selected 2 of 2")
        source.tap()
        capture(app, name: "Native Capture review drafts EN")
        let save = app.buttons["native.capture.save"]
        XCTAssertEqual(save.label, "Save selected (2)")
        save.tap()
        XCTAssertTrue(app.shellElement("native.capture.saved").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Saved 2 records"].exists)
        capture(app, name: "Native Capture saved EN")
    }

    func testRemainingCaptureDraftsAreNotClosedWithoutAQuestion() {
        let app = launchEntryShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        app.shellElement("shell.toolbar.add").tap()
        app.openEntryMethods()
        let method = app.shellElement("native.entry.capture.text")
        XCTAssertTrue(method.waitForExistence(timeout: shellTimeout))
        method.tap()
        XCTAssertTrue(app.shellElement("native.capture.path.device").waitForExistence(timeout: shellTimeout))
        app.buttons["native.capture.example"].tap()
        app.buttons["native.capture.analyze"].tap()
        XCTAssertTrue(app.shellElement("native.capture.summary").waitForExistence(timeout: shellTimeout))
        chooseCaptureAccount(app)
        app.buttons["Source and corrections"].firstMatch.tap()
        let edit = app.buttons["native.capture.edit"].firstMatch
        XCTAssertTrue(edit.waitForExistence(timeout: shellTimeout))
        showCoreControl(edit, in: app)
        edit.tap()
        let cancel = app.buttons["native.entry.cancel"]
        XCTAssertTrue(cancel.waitForExistence(timeout: shellTimeout))
        cancel.tap()
        let discard = app.buttons["Discard draft"].firstMatch
        if discard.waitForExistence(timeout: 3) { discard.tap() }
        XCTAssertTrue(app.shellElement("native.capture.parked").waitForExistence(timeout: shellTimeout))
        XCTAssertFalse(app.shellElement("native.entry.capture.text").isEnabled)
        app.buttons["shell.sheet.close"].tap()
        let review = app.buttons["Review drafts"].firstMatch
        XCTAssertTrue(review.waitForExistence(timeout: shellTimeout))
        capture(app, name: "Remaining capture drafts ask before Close")
        review.tap()
        XCTAssertTrue(app.shellElement("native.capture.summary").waitForExistence(timeout: shellTimeout))
    }

    func testHiddenCaptureUsesTheChosenAccountAndKeepsTheUnrecognizedPassage() async {
        let book = NativeTestBook.entrySource.account("Salary EUR900 more", opening: "100")
        let app = launchEntryShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString], book: book)
        let hide = openShellMoreMenu(root: .overview, in: app)
        XCTAssertEqual(hide.label, "Hide amounts")
        chooseShellMenuItem(hide, root: .overview)
        app.shellElement("shell.toolbar.add").tap()
        app.openEntryMethods()
        let method = app.shellElement("native.entry.capture.text")
        XCTAssertTrue(method.waitForExistence(timeout: shellTimeout))
        method.tap()
        let text = app.shellElement("native.capture.text")
        XCTAssertTrue(text.waitForExistence(timeout: shellTimeout))
        text.tap(); text.typeText("coffee 4.50; the parking thing")
        app.buttons["native.capture.analyze"].tap()
        let account = app.shellElement("native.capture.account")
        XCTAssertTrue(account.waitForExistence(timeout: shellTimeout))
        account.tap()
        let second = app.buttons["Salary EUR••• more · EUR"]
        XCTAssertTrue(second.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.buttons["Entry source · EUR"].exists)
        XCTAssertFalse(app.buttons["Salary EUR900 more · EUR"].exists)
        second.tap()
        let choice = account.label + " " + (account.value as? String ?? "")
        XCTAssertTrue(choice.contains("Salary EUR••• more · EUR"))
        XCTAssertFalse(choice.contains("900"))
        app.buttons["native.capture.save"].tap()
        XCTAssertTrue(app.shellElement("native.capture.saved.partial").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["the parking thing"].exists)
        XCTAssertTrue(app.buttons["Add manually"].isEnabled)
        app.buttons["Ignore"].tap()
        XCTAssertTrue(app.staticTexts["Saved 1 record"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.capture.done"].tap()
        let show = openShellMoreMenu(root: .overview, in: app)
        XCTAssertEqual(show.label, "Show amounts")
        chooseShellMenuItem(show, root: .overview)
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
        revealNativeOverview(rows.firstMatch, in: app)
        let labels = rows.allElementsBoundByIndex.map(\.label)
        XCTAssertTrue(labels.contains { $0.contains("Entry source") && $0.contains("€500.00") })
        XCTAssertTrue(labels.contains { $0.contains("Salary EUR900 more") && $0.contains("€95.50") })
    }

    func testCloudRouteShowsTheDataBeforeAnythingIsSent() async {
        let app = launchEntryShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-capture-cloud"])
        app.shellElement("shell.toolbar.add").tap()
        app.openEntryMethods()
        let method = app.shellElement("native.entry.capture.text")
        XCTAssertTrue(method.waitForExistence(timeout: shellTimeout))
        method.tap()
        app.buttons["native.capture.example"].tap()
        let route = app.shellElement("native.capture.route")
        XCTAssertTrue(route.waitForExistence(timeout: shellTimeout))
        route.tap()
        let recipient = app.buttons["Test recipient"]
        XCTAssertTrue(recipient.waitForExistence(timeout: shellTimeout))
        recipient.tap()
        XCTAssertTrue(app.shellElement("native.capture.path.cloud").waitForExistence(timeout: shellTimeout))
        app.buttons["native.capture.analyze"].tap()
        let sentence = app.shellElement("native.capture.send.sentence")
        XCTAssertTrue(sentence.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(
            sentence.label,
            "Your text, 24 characters, goes to Test recipient. Everything else stays on this device.")
        XCTAssertEqual(app.shellElement("native.capture.send.payload").label, "Coffee 4.50, lunch 12.00")
        XCTAssertFalse(app.shellElement("native.capture.summary").exists)
        capture(app, name: "Native Capture review the data to send EN")
        app.buttons["native.capture.send"].tap()
        XCTAssertTrue(app.shellElement("native.capture.summary").waitForExistence(timeout: shellTimeout))
    }

    func testARepeatSavesAsAPlannedPaymentNotARecord() async {
        let app = launchEntryShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        app.shellElement("shell.toolbar.add").tap()
        app.openEntryMethods()
        let method = app.shellElement("native.entry.capture.text")
        XCTAssertTrue(method.waitForExistence(timeout: shellTimeout))
        method.tap()
        let text = app.shellElement("native.capture.text")
        XCTAssertTrue(text.waitForExistence(timeout: shellTimeout))
        text.tap(); text.typeText("Gym 35 every month")
        app.buttons["native.capture.analyze"].tap()
        XCTAssertTrue(app.shellElement("native.capture.summary").waitForExistence(timeout: shellTimeout))
        chooseCaptureAccount(app)
        XCTAssertEqual(app.buttons["native.capture.save"].value as? String, "Selected 0 of 1")
        let plan = app.buttons["native.capture.planCard"]
        XCTAssertTrue(plan.waitForExistence(timeout: shellTimeout), "A clear repeat offers Save as planned.")
        plan.tap()
        XCTAssertEqual(app.buttons["native.capture.save"].value as? String, "Selected 1 of 1")
        XCTAssertEqual(app.shellElement("native.capture.summary").label, "One item.")
        capture(app, name: "Native Capture planned card EN")
        app.buttons["native.capture.save"].tap()
        XCTAssertTrue(app.staticTexts["Saved 1 planned payment"].waitForExistence(timeout: shellTimeout))
        capture(app, name: "Native Capture planned saved EN")
    }

    func testADuplicateWaitsForKeepBothAndTwoAmountsAskForACheck() async {
        let app = launchEntryShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        func analyze(_ words: String) {
            app.shellElement("shell.toolbar.add").tap()
            app.openEntryMethods()
            let method = app.shellElement("native.entry.capture.text")
            XCTAssertTrue(method.waitForExistence(timeout: shellTimeout))
            method.tap()
            let text = app.shellElement("native.capture.text")
            XCTAssertTrue(text.waitForExistence(timeout: shellTimeout))
            text.tap(); text.typeText(words)
            app.buttons["native.capture.analyze"].tap()
            XCTAssertTrue(app.shellElement("native.capture.summary").waitForExistence(timeout: shellTimeout))
            chooseCaptureAccount(app)
        }
        analyze("Coffee 4.50")
        app.buttons["native.capture.save"].tap()
        XCTAssertTrue(app.staticTexts["Saved 1 record"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.capture.done"].tap()

        analyze("Coffee 4.50; lunch 12 or 15")
        XCTAssertEqual(app.shellElement("native.capture.summary").label, "Two items.")
        capture(app, name: "Native Capture duplicate and check EN")
        XCTAssertEqual(app.buttons["native.capture.save"].value as? String, "Selected 0 of 2")
        let duplicate = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Possible duplicate"))
            .firstMatch
        XCTAssertTrue(duplicate.waitForExistence(timeout: shellTimeout), "The earlier record is named.")
        let check = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Several amounts found"))
        lifeReveal(check.firstMatch, in: app, inSheet: true)
        XCTAssertTrue(check.firstMatch.waitForExistence(timeout: shellTimeout), "Two amounts ask for a check.")
        let keep = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.capture.keepBoth."))
            .firstMatch
        lifeReveal(keep, in: app, inSheet: true)
        keep.tap()
        XCTAssertEqual(app.buttons["native.capture.save"].label, "Save selected (1)", "Keep both checks the card.")
        app.buttons["native.capture.save"].tap()
        XCTAssertTrue(
            app.shellElement("native.capture.saved.partial").waitForExistence(timeout: shellTimeout),
            "The card that needs a check stays for a decision.")
    }

    func testAnOfflineCloudRunSaysSoAndTheNextRunWorks() async {
        let app = launchEntryShell(
            ShellLaunch.english + [
                "-native-test-store", UUID().uuidString, "-native-test-capture-cloud",
                "-native-test-capture-cloud-offline",
            ])
        app.shellElement("shell.toolbar.add").tap()
        app.openEntryMethods()
        let method = app.shellElement("native.entry.capture.text")
        XCTAssertTrue(method.waitForExistence(timeout: shellTimeout))
        method.tap()
        app.buttons["native.capture.example"].tap()
        let route = app.shellElement("native.capture.route")
        XCTAssertTrue(route.waitForExistence(timeout: shellTimeout))
        route.tap()
        let recipient = app.buttons["Test recipient"]
        XCTAssertTrue(recipient.waitForExistence(timeout: shellTimeout))
        recipient.tap()
        app.buttons["native.capture.analyze"].tap()
        let send = app.buttons["native.capture.send"]
        XCTAssertTrue(send.waitForExistence(timeout: shellTimeout))
        send.tap()
        let failure = app.shellElement("native.capture.failure")
        XCTAssertTrue(failure.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(
            failure.label,
            "Connection lost. The text may have been sent. Try again online. Veyrandi did not switch routes.")
        capture(app, name: "Native Capture cloud offline EN")
        app.buttons["native.capture.analyze"].tap()
        XCTAssertTrue(send.waitForExistence(timeout: shellTimeout), "A retry reviews the data for the same route.")
        send.tap()
        XCTAssertTrue(app.shellElement("native.capture.summary").waitForExistence(timeout: shellTimeout))
    }
}
