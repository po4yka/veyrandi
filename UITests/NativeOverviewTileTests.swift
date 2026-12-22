import XCTest

extension NativeOverviewTests {
    func testLiabilitiesTileStatesTheChangeAndTheNextPayment() {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        let next = app.staticTexts["native.overview.tile.liabilities.next"]
        reveal(next, in: app)
        XCTAssertTrue(next.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(next.label.hasPrefix("Next payment €250.00 on "), next.label)
        let change = app.staticTexts["native.overview.tile.liabilities.change"]
        XCTAssertTrue(change.exists)
        XCTAssertTrue(change.label.contains(" since "), change.label)
        capture(app, name: "Liabilities tile")
    }

    func testWeekTileShowsLifeTimeInsteadOfMoney() {
        let app = launchShell(
            ShellLaunch.english + [
                "-native-test-store", UUID().uuidString, "-native-test-demo", "-native-test-pay-rate", "20", "EUR",
            ])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        let unit = app.buttons["shell.unitSwitch.time"]
        XCTAssertTrue(unit.waitForExistence(timeout: shellTimeout))
        unit.tap()
        XCTAssertTrue(unit.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        let week = app.staticTexts["native.overview.tile.week.amount"]
        reveal(week, in: app)
        XCTAssertTrue(week.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(week.label.contains("hour") || week.label.contains("minute"), week.label)
        XCTAssertFalse(week.label.contains("€") || week.label.contains("euro"), week.label)
    }

    func testTopSpendingFollowsTheUnitAndBothTilesHide() {
        var app = launchWeekTiles(unit: "time")
        var top = app.staticTexts["native.overview.tile.topSpending.amount"]
        reveal(top, in: app)
        XCTAssertTrue(top.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(top.label.contains("hour") || top.label.contains("minute"), top.label)
        XCTAssertFalse(top.label.contains("€") || top.label.contains("euro"), top.label)
        capture(app, name: "Top spending, life time")

        app = launchWeekTiles(unit: "money")
        top = app.staticTexts["native.overview.tile.topSpending.amount"]
        reveal(top, in: app)
        XCTAssertTrue(top.waitForExistence(timeout: shellTimeout))
        XCTAssertTrue(top.label.contains("€") || top.label.contains("euro"), top.label)

        app = launchWeekTiles(unit: "time")
        let amounts = revealRootMoreItem("shell.more.amounts", in: app)
        XCTAssertTrue(amounts.waitForExistence(timeout: shellTimeout))
        amounts.tap()
        for tile in ["week", "topSpending"] {
            let amount = app.staticTexts["native.overview.tile.\(tile).amount"]
            reveal(amount, in: app)
            XCTAssertTrue(amount.waitForExistence(timeout: shellTimeout), tile)
            XCTAssertEqual(amount.label, "Amounts are hidden", tile)
        }
        capture(app, name: "Week tiles, hidden")
    }

    private func launchWeekTiles(unit: String) -> XCUIApplication {
        let app = launchShell(
            ShellLaunch.english + ShellLaunch.fullOverview + [
                "-native-test-store", UUID().uuidString, "-native-test-demo", "-native-test-pay-rate", "20", "EUR",
            ])
        XCTAssertTrue(app.segmentedControls["native.overview.mode"].waitForExistence(timeout: shellTimeout))
        let control = app.buttons["shell.unitSwitch.\(unit)"]
        XCTAssertTrue(control.waitForExistence(timeout: shellTimeout))
        control.tap()
        XCTAssertTrue(control.wait(for: \.isSelected, toEqual: true, timeout: shellTimeout))
        return app
    }
}

@MainActor
extension NativeOverviewTests {
    func testTwoPurchasesOnOneDayShowBothRecordsWithoutATrendOrRanking() {
        let book = NativeTestBook(currency: "EUR").account("Everyday", opening: "1200")
            .category("Cafe").expense("4.50", category: "Cafe", note: "Morning")
            .expense("3", category: "Cafe", note: "Evening")
        let app = launchPreparedShell(book, ShellLaunch.english)
        let records = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.overview.record."))
        XCTAssertTrue(records.element(boundBy: 1).waitForExistence(timeout: shellTimeout))
        XCTAssertEqual(records.count, 2)
        for row in records.allElementsBoundByIndex {
            XCTAssertGreaterThanOrEqual(row.frame.height, 44 - 0.001)
        }
        let summary = app.buttons["summary.difference"]
        XCTAssertTrue(summary.label.contains("7.50"), summary.label)
        XCTAssertFalse(summary.label.contains("Cafe"), summary.label)
        XCTAssertFalse(app.shellElement("native.overview.dailyChart").exists)
        XCTAssertFalse(app.shellElement("native.overview.mode").exists)
        XCTAssertTrue(app.shellElement("native.accounts.add").exists)
        for kind in ["week", "topSpending", "assets", "liabilities"] {
            XCTAssertFalse(app.buttons["native.overview.tile." + kind].exists, kind)
        }
        capture(app, name: "Two records on one day")
        let morning = records.matching(NSPredicate(format: "label CONTAINS %@", "Morning")).firstMatch
        XCTAssertTrue(morning.exists)
        XCTAssertTrue(records.matching(NSPredicate(format: "label CONTAINS %@", "Evening")).firstMatch.exists)
        guard morning.exists else { return }
        morning.tap()
        XCTAssertTrue(app.buttons["native.transaction.edit"].waitForExistence(timeout: shellTimeout))
        app.navigationBars.buttons.firstMatch.tap()
        let hide = revealRootMoreItem("shell.more.amounts", in: app)
        hide.tap()
        XCTAssertTrue(records.firstMatch.waitForNonExistence(timeout: shellTimeout))
        XCTAssertFalse(summary.label.contains("7.50"), summary.label)
    }

    func testHiddenAccountDoesNotRevealItsSignThroughCapitalTiles() {
        for opening in ["10", "-10"] {
            let book = NativeTestBook(currency: "EUR").account("Everyday", opening: opening)
            let app = launchPreparedShell(book, ShellLaunch.english)
            revealRootMoreItem("shell.more.amounts", in: app).tap()
            XCTAssertTrue(app.buttons["summary.difference"].waitForExistence(timeout: shellTimeout))
            lifeReveal(app.shellElement("native.accounts.add"), in: app)
            XCTAssertTrue(app.shellElement("native.accounts.add").exists)
            for kind in ["assets", "liabilities"] {
                XCTAssertFalse(app.buttons["native.overview.tile." + kind].exists, kind)
            }
            app.terminate()
        }
    }

    func testLongSingleDayOpensAllRecordsInsteadOfATrend() {
        let book = NativeTestBook(currency: "EUR").account("Everyday", opening: "1200")
            .expense("1").expense("2").expense("3").expense("4")
        let app = launchPreparedShell(book, ShellLaunch.english)
        let all = app.buttons["native.overview.periodRecords"]
        XCTAssertTrue(all.waitForExistence(timeout: shellTimeout))
        guard all.exists else { return }
        XCTAssertFalse(app.shellElement("native.overview.dailyChart").exists)
        all.tap()
        XCTAssertTrue(app.shellElement("native.overview.sources").waitForExistence(timeout: shellTimeout))
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.overview.source."))
        XCTAssertEqual(rows.count, 4)
    }
}
