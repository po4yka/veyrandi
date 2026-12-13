import Foundation
import XCTest

extension NativeEntryTests {
    func testHiddenTextReviewConcealsSourceAndAmounts() {
        let app = launchEntryShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        let privacy = shellContextItem(.overview, in: app)
        XCTAssertEqual(privacy.label, "Hide amounts")
        privacy.tap()
        XCTAssertTrue(waitForShell(privacy, property: "label", equals: "Show amounts"))
        app.shellElement("shell.toolbar.add").tap()
        let method = app.shellElement("native.entry.capture.text")
        XCTAssertTrue(method.waitForExistence(timeout: shellTimeout))
        method.tap()
        XCTAssertTrue(app.buttons["native.capture.example"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.capture.example"].tap()
        app.buttons["native.capture.analyze"].tap()
        let selected = app.shellElement("native.capture.selected")
        XCTAssertTrue(selected.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(selected.label, "Selected 2 of 2")
        let card = app.switches.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.capture.card."))
            .firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(card.label.contains("Amount hidden"))
        XCTAssertFalse(app.buttons["native.capture.sourceExcerpt"].firstMatch.exists)
        let exposed = NSPredicate(format: "label CONTAINS %@ OR label CONTAINS %@", "4.50", "12.00")
        XCTAssertFalse(app.descendants(matching: .any).matching(exposed).firstMatch.exists)
    }

    func testTextCardReviewSavesEveryCheckedCard() async {
        let app = launchEntryShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        app.shellElement("shell.toolbar.add").tap()
        let method = app.shellElement("native.entry.capture.text")
        XCTAssertTrue(method.waitForExistence(timeout: shellTimeout))
        method.tap()
        XCTAssertTrue(app.shellElement("native.capture.path.device").waitForExistence(timeout: shellTimeout))
        app.buttons["native.capture.example"].tap()
        app.buttons["native.capture.analyze"].tap()
        let summary = app.shellElement("native.capture.summary")
        XCTAssertTrue(summary.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(summary.label, "Two expenses: Coffee €4.50 and lunch €12.00.")
        XCTAssertEqual(app.shellElement("native.capture.selected").label, "Selected 2 of 2")
        let source = app.buttons["native.capture.sourceExcerpt"].firstMatch
        XCTAssertTrue(source.waitForExistence(timeout: shellTimeout))
        showCoreControl(source, in: app)
        source.tap()
        XCTAssertTrue(
            app.staticTexts["From: Coffee 4.50, lunch 12.00"].firstMatch.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(app.shellElement("native.capture.selected").label, "Selected 2 of 2")
        source.tap()
        capture(app, name: "Native Capture review drafts EN")
        let save = app.buttons["native.capture.save"]
        XCTAssertEqual(save.label, "Save selected (2)")
        save.tap()
        XCTAssertTrue(app.shellElement("native.capture.saved").waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(app.staticTexts["Saved 2 records"].exists)
        capture(app, name: "Native Capture saved EN")
    }

    func testCloudRouteShowsTheDataBeforeAnythingIsSent() async {
        let app = launchEntryShell(
            ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-capture-cloud"])
        app.shellElement("shell.toolbar.add").tap()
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
            "Your text, 24 characters, goes to Test recipient. Everything else stays on this iPhone.")
        XCTAssertEqual(app.shellElement("native.capture.send.payload").label, "Coffee 4.50, lunch 12.00")
        XCTAssertFalse(app.shellElement("native.capture.summary").exists)
        capture(app, name: "Native Capture review the data to send EN")
        app.buttons["native.capture.send"].tap()
        XCTAssertTrue(app.shellElement("native.capture.summary").waitForExistence(timeout: shellTimeout))
    }

    func testARepeatSavesAsAPlannedPaymentNotARecord() async {
        let app = launchEntryShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        app.shellElement("shell.toolbar.add").tap()
        let method = app.shellElement("native.entry.capture.text")
        XCTAssertTrue(method.waitForExistence(timeout: shellTimeout))
        method.tap()
        let text = app.shellElement("native.capture.text")
        XCTAssertTrue(text.waitForExistence(timeout: shellTimeout))
        text.tap(); text.typeText("Gym 35 every month")
        app.buttons["native.capture.analyze"].tap()
        XCTAssertTrue(app.shellElement("native.capture.summary").waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(app.shellElement("native.capture.selected").label, "Selected 0 of 1")
        let plan = app.buttons["native.capture.planCard"]
        XCTAssertTrue(plan.waitForExistence(timeout: shellTimeout), "A clear repeat offers Save as planned.")
        plan.tap()
        XCTAssertEqual(app.shellElement("native.capture.selected").label, "Selected 1 of 1")
        capture(app, name: "Native Capture planned card EN")
        app.buttons["native.capture.save"].tap()
        XCTAssertTrue(app.staticTexts["Saved 1 planned payment"].waitForExistence(timeout: shellTimeout))
        capture(app, name: "Native Capture planned saved EN")
    }

    func testADuplicateWaitsForKeepBothAndTwoAmountsAskForACheck() async {
        let app = launchEntryShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString])
        func analyze(_ words: String) {
            app.shellElement("shell.toolbar.add").tap()
            let method = app.shellElement("native.entry.capture.text")
            XCTAssertTrue(method.waitForExistence(timeout: shellTimeout))
            method.tap()
            let text = app.shellElement("native.capture.text")
            XCTAssertTrue(text.waitForExistence(timeout: shellTimeout))
            text.tap(); text.typeText(words)
            app.buttons["native.capture.analyze"].tap()
            XCTAssertTrue(app.shellElement("native.capture.summary").waitForExistence(timeout: shellTimeout))
        }
        analyze("Coffee 4.50")
        app.buttons["native.capture.save"].tap()
        XCTAssertTrue(app.staticTexts["Saved 1 record"].waitForExistence(timeout: shellTimeout))
        app.buttons["native.capture.done"].tap()

        analyze("Coffee 4.50; lunch 12 or 15")
        capture(app, name: "Native Capture duplicate and check EN")
        XCTAssertEqual(app.shellElement("native.capture.selected").label, "Selected 0 of 2")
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
