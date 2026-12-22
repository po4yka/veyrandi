import XCTest

@MainActor
final class NativeInvestmentMetadataTests: XCTestCase {
    func testReviewedAssetDetailsRetainPricedHoldingAndCashAfterRelaunch() async {
        let store = UUID().uuidString, args = ShellLaunch.english + ["-native-test-store", store]
        let app = launchPreparedShell(.investmentCash.holding("Editable asset"), store: store, ShellLaunch.english)
        openHolding(in: app)
        assertValue("native.investment.currentQuantity", includes: "10", in: app)
        assertValue("native.investment.currentOwnership", includes: "50%", in: app)
        assertValue("native.investment.currentCost", includes: "€100.00", in: app)
        await addPrice(in: app)
        assertValue("native.investment.currentValue", includes: "€100.00", in: app)
        let edit = app.buttons["native.investment.asset.edit"]
        reach(edit, in: app); edit.tap()
        let name = app.textFields["native.investment.asset.name"]
        XCTAssertTrue(name.waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(name.value as? String, "Editable asset")
        XCTAssertEqual(app.textFields["native.investment.asset.unitName"].value as? String, "shares")
        await replace("Corrected asset", field: "native.investment.asset.name", in: app)
        await fillMetadata("CORR", field: "native.investment.asset.symbol", in: app)
        await replace("units", field: "native.investment.asset.unitName", in: app)
        attach(app, named: "Asset metadata editor explicit fields")
        let review = app.buttons["native.investment.asset.review"]
        let reviewReady = await waitForNativeAction(review, in: app)
        XCTAssertTrue(reviewReady); guard reviewReady else { return }
        review.tap()
        assertValue("native.investment.asset.original.name", includes: "Editable asset", in: app)
        assertValue("native.investment.asset.corrected.name", includes: "Corrected asset", in: app)
        assertValue("native.investment.asset.corrected.symbol", includes: "CORR", in: app)
        assertValue("native.investment.asset.corrected.unitName", includes: "units", in: app)
        attach(app, named: "Original and proposed shared asset details")
        let save = app.buttons["native.investment.asset.save"]
        let saveReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(saveReady); guard saveReady else { return }
        save.tap()
        XCTAssertTrue(app.shellElement("native.investment.asset.saved").waitForExistence(timeout: shellTimeout))
        attach(app, named: "Accepted asset metadata correction")
        let done = app.buttons["native.investment.asset.done"]
        reach(done, in: app); done.tap()
        assertHolding(in: app)
        app.terminate(); app.launchArguments = args; app.launch()
        shellTabButton(.overview, in: app).tap()
        let cash = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account.")).firstMatch
        revealNativeOverview(cash, in: app)
        XCTAssertTrue(cash.waitForExistence(timeout: shellTimeout)); XCTAssertTrue(cash.label.contains("€500.00"))
        openHolding(in: app); assertHolding(in: app)
        attach(app, named: "Reopened unchanged financial holding after metadata correction")
        let navigationBottom = app.navigationBars["Investment holding"].frame.maxY
        let windowBottom = app.windows.firstMatch.frame.maxY
        let tabTop = min(windowBottom, app.tabBars.allElementsBoundByIndex.map(\.frame.minY).min() ?? windowBottom)
        for _ in 0..<6 {
            if edit.exists && edit.isHittable && edit.frame.minY >= navigationBottom && edit.frame.maxY <= tabTop {
                break
            }
            if edit.exists && edit.frame.maxY > tabTop { app.swipeUp() } else { app.swipeDown() }
        }
        XCTAssertTrue(edit.exists && edit.isHittable)
        XCTAssertGreaterThanOrEqual(edit.frame.minY, navigationBottom)
        XCTAssertLessThanOrEqual(edit.frame.maxY, tabTop)
        guard edit.exists, edit.isHittable, edit.frame.minY >= navigationBottom, edit.frame.maxY <= tabTop else {
            return
        }
        attach(app, named: "Reopened asset Edit after bounded positioning")
        edit.tap()
        XCTAssertEqual(app.textFields["native.investment.asset.name"].value as? String, "Corrected asset")
        XCTAssertEqual(app.textFields["native.investment.asset.symbol"].value as? String, "CORR")
        XCTAssertEqual(app.textFields["native.investment.asset.unitName"].value as? String, "units")
    }
    func testPriceHistoryChoosesThePriceThatValuesTheHolding() async {
        let store = UUID().uuidString, args = ShellLaunch.english + ["-native-test-store", store]
        let app = launchPreparedShell(.investmentCash.holding("Editable asset"), store: store, ShellLaunch.english)
        openHolding(in: app)
        await addPrice("20", in: app)
        await addPrice("25", in: app)
        assertValue("native.investment.currentValue", includes: "€125.00", in: app)
        let use = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.price.use."))
        reach(use.firstMatch, in: app)
        XCTAssertEqual(use.count, 1, "Only the price that is not selected offers Use this price.")
        let row = app.shellElement(
            "native.investment.price.row." + use.firstMatch.identifier.dropFirst("native.investment.price.use.".count))
        XCTAssertTrue(row.label.contains("€20.00"), row.label)
        use.firstMatch.tap()
        assertValue("native.investment.currentValue", includes: "€100.00", in: app)
        assertValue("native.investment.selectedPrice", includes: "€20.00", in: app)
        attach(app, named: "Price history with the earlier price selected")
        app.terminate(); app.launchArguments = args; app.launch()
        openHolding(in: app)
        assertValue("native.investment.currentValue", includes: "€100.00", in: app)
    }

    func testAManualPriceOlderThanTheFreshnessLimitIsMarkedStale() async {
        let store = UUID().uuidString, args = ShellLaunch.english + ["-native-test-store", store]
        let app = launchPreparedShell(.investmentCash.holding("Editable asset"), store: store, ShellLaunch.english)
        openHolding(in: app)
        let edit = app.buttons["native.investment.asset.edit"]
        reach(edit, in: app); edit.tap()
        await replace("0", field: "native.investment.asset.freshness", in: app)
        let review = app.buttons["native.investment.asset.review"]
        let reviewReady = await waitForNativeAction(review, in: app)
        XCTAssertTrue(reviewReady); guard reviewReady else { return }
        review.tap()
        assertValue("native.investment.asset.original.freshness", includes: "365", in: app)
        assertValue("native.investment.asset.corrected.freshness", includes: "0", in: app)
        let save = app.buttons["native.investment.asset.save"]
        let saveReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(saveReady); guard saveReady else { return }
        save.tap()
        XCTAssertTrue(app.shellElement("native.investment.asset.saved").waitForExistence(timeout: shellTimeout))
        let done = app.buttons["native.investment.asset.done"]
        reach(done, in: app); done.tap()
        await addPrice("20", priorDay: true, in: app)
        assertValue("native.investment.currentValue", includes: "€100.00", in: app)
        let stale = app.shellElement("native.investment.price.stale")
        lifeReveal(stale, in: app)
        XCTAssertTrue(stale.waitForExistence(timeout: shellTimeout), "The selected price is marked stale.")
        attach(app, named: "Stale manual price")
        app.terminate(); app.launchArguments = args; app.launch()
        openHolding(in: app)
        lifeReveal(stale, in: app)
        XCTAssertTrue(stale.waitForExistence(timeout: shellTimeout), "The limit survives relaunch.")
    }

    func testHoldingKeepsMoneyAndItsUnitPriceInTheLifeTimeUnit() async {
        let app = launchPreparedShell(
            .investmentCash.holding("Timed asset"), ShellLaunch.english + ["-native-test-pay-rate", "20", "EUR"])
        let unit = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        openHolding(in: app)
        await addPrice(in: app)
        let value = app.shellElement("native.investment.currentValue")
        for _ in 0..<4 { guard !value.exists else { break }; app.swipeDown() }
        let lifeTime = NSPredicate(format: "label MATCHES %@", ".*[0-9] (minutes?|hours?|(work )?days?|h|d|wd)\\b.*")
        for (id, money) in [
            ("native.investment.currentValue", "€100.00"), ("native.investment.currentCost", "€100.00"),
            ("native.investment.selectedPrice", "€20.00"),
        ] {
            assertValue(id, includes: money, in: app)
            let element = app.shellElement(id)
            XCTAssertFalse(lifeTime.evaluate(with: element), element.label)
        }
        attach(app, named: "Holding in the life-time unit")
    }

    private func openHolding(in app: XCUIApplication) {
        shellTabButton(.capital, in: app).tap()
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.investment.row."))
        lifeReveal(rows.firstMatch, in: app)
        XCTAssertTrue(rows.firstMatch.waitForExistence(timeout: shellTimeout)); XCTAssertEqual(rows.count, 1)
        rows.firstMatch.tap()
    }
    private func assertHolding(in app: XCUIApplication) {
        let quantity = app.shellElement("native.investment.currentQuantity")
        for _ in 0..<4 { guard !quantity.exists else { break }; app.swipeDown() }
        assertValue("native.investment.currentQuantity", includes: "10", in: app)
        assertValue("native.investment.currentOwnership", includes: "50%", in: app)
        assertValue("native.investment.currentCost", includes: "€100.00", in: app)
        assertValue("native.investment.currentValue", includes: "€100.00", in: app)
        assertValue("native.investment.selectedPrice", includes: "€20.00", in: app)
    }
    private func addPrice(_ price: String = "20", priorDay: Bool = false, in app: XCUIApplication) async {
        let newPrice = app.buttons["native.investment.price.new"]
        reach(newPrice, in: app); newPrice.tap()
        if priorDay { XCTAssertTrue(choosePriorDay(in: app), "The price is dated yesterday.") }
        app.shellElement("native.investment.price.currency").tap(); app.buttons["EUR"].firstMatch.tap()
        let amount = app.textFields["native.investment.price.amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout)); amount.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout)); amount.typeText(price)
        let keyboardDone = app.buttons["native.investment.price.inputDone"]
        let doneReady = await waitForNativeAction(keyboardDone, in: app)
        XCTAssertTrue(doneReady); guard doneReady else { return }; keyboardDone.tap()
        let review = app.buttons["native.investment.price.review"]
        let reviewReady = await waitForNativeAction(review, in: app)
        XCTAssertTrue(reviewReady); guard reviewReady else { return }; review.tap()
        let save = app.buttons["native.investment.price.save"]
        let saveReady = await waitForNativeAction(save, in: app)
        XCTAssertTrue(saveReady); guard saveReady else { return }; save.tap()
        XCTAssertTrue(app.shellElement("native.investment.price.saved").waitForExistence(timeout: shellTimeout))
        app.buttons["native.investment.price.done"].tap()
    }
    private func choosePriorDay(in app: XCUIApplication) -> Bool {
        let date = app.shellElement("native.investment.price.date")
        lifeReveal(date, in: app, inSheet: true)
        XCTAssertTrue(date.waitForExistence(timeout: shellTimeout), "The price form shows its date.")
        date.tap()
        guard let yesterday = Calendar.current.date(byAdding: .day, value: -1, to: Date()) else { return false }
        if Calendar.current.component(.day, from: Date()) == 1 {
            let previous = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "previous month"))
                .firstMatch
            XCTAssertTrue(previous.waitForExistence(timeout: shellTimeout)); previous.tap()
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US")
        formatter.dateFormat = "MMMM d"
        let choice = app.buttons.matching(
            NSPredicate(
                format: "label == %@ OR label CONTAINS %@", String(Calendar.current.component(.day, from: yesterday)),
                formatter.string(from: yesterday))
        ).firstMatch
        guard choice.waitForExistence(timeout: shellTimeout) else { return false }
        choice.tap(); app.navigationBars["Manual unit price"].firstMatch.tap()
        return true
    }

    private func replace(_ text: String, field: String, in app: XCUIApplication) async {
        let target = app.textFields[field]
        reach(target, in: app); target.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout))
        target.press(forDuration: 1)
        let selectAll = app.menuItems["Select All"]
        XCTAssertTrue(selectAll.waitForExistence(timeout: shellTimeout)); guard selectAll.exists else { return }
        selectAll.tap(); target.typeText(text)
        await metadataInputDone(in: app)
    }
    private func fillMetadata(_ text: String, field: String, in app: XCUIApplication) async {
        let target = app.textFields[field]
        reach(target, in: app); target.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: shellTimeout)); target.typeText(text)
        await metadataInputDone(in: app)
    }
    private func metadataInputDone(in app: XCUIApplication) async {
        let done = app.buttons["native.investment.asset.inputDone"]
        let ready = await waitForNativeAction(done, in: app)
        XCTAssertTrue(ready); if ready { done.tap() }
    }
    private func attach(_ app: XCUIApplication, named name: String) {
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name; screenshot.lifetime = .keepAlways; add(screenshot)
    }

    private func reach(_ target: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<4 { guard !target.exists || !target.isHittable else { break }; app.swipeUp() }
        XCTAssertTrue(target.exists); XCTAssertTrue(target.isHittable)
    }
    private func assertValue(_ id: String, includes expected: String, in app: XCUIApplication) {
        let element = app.shellElement(id)
        lifeReveal(element, in: app)
        XCTAssertTrue(element.waitForExistence(timeout: shellTimeout))
        let text = element.label + " " + (element.value as? String ?? "")
        XCTAssertTrue(text.contains(expected), "Actual investment readout: " + text)
    }
}
