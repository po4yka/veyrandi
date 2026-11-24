import XCTest

/// Widget links that the host app opens from the system.
@MainActor
final class NativeSurfaceLinkTests: XCTestCase {
    func testUpcomingLinkOpensThePlanningAgenda() async throws {
        let app = await launchAcceptedShell(ShellLaunch.english)
        guard let space = testStoreIdentity(of: app) else { return XCTFail("The shell must use a test store.") }
        selectShellRoot(.capital, in: app)
        app.open(try SurfaceLink.url("upcoming", space: space))
        let agendaIDs = ["native.planning.agenda.range", "native.planning.agenda.empty"]
        let agenda = app.descendants(matching: .any).matching(NSPredicate(format: "identifier IN %@", agendaIDs))
            .firstMatch
        let shown = agenda.waitForExistence(timeout: shellTimeout)
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = "App after the Upcoming link"
        screen.lifetime = .keepAlways
        add(screen)
        XCTAssertTrue(shown, "The Upcoming link must show the Planning agenda.")
        XCTAssertTrue(shellTabButton(.planning, in: app).isSelected, "The Upcoming link must select Planning.")
    }
}

extension NativeBackupTests {
    /// A restored backup is a second real space; a widget link for the first space switches back to it.
    func testSurfaceLinkOpensAnotherRestoredSpace() async throws {
        let identity = UUID().uuidString
        let app = launchShell(ShellLaunch.english + ["-native-test-store", identity])
        let secondName = "Second space"
        await createVerifiedLocalBackup(in: app)
        let restore = app.buttons["native.data.restore.open"]
        for _ in 0..<8 where !restore.isHittable { app.swipeDown() }
        let restoreReady = await waitForNativeAction(restore, in: app)
        XCTAssertTrue(restoreReady); guard restoreReady else { return }; restore.tap()
        guard await prepareOriginalRestore(in: app, name: secondName) else { return }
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
        XCTAssertTrue(avatar.label.contains(secondName), "The restored space must be open: \(avatar.label)")

        // With two spaces, the avatar menu lists both spaces and Settings. Choosing a space opens it.
        for (target, expectsSecond) in [("Personal", false), (secondName, true)] {
            avatar.tap()
            XCTAssertNotNil(menuEntry("Settings", in: app), "The avatar menu must show Settings.")
            XCTAssertNotNil(menuEntry("Personal", in: app), "The avatar menu must list the first space.")
            XCTAssertNotNil(menuEntry(secondName, in: app), "The avatar menu must list the second space.")
            menuEntry(target, in: app)?.tap()
            let opened = NSPredicate(format: "label CONTAINS %@", secondName)
            let expected = expectsSecond ? opened : NSCompoundPredicate(notPredicateWithSubpredicate: opened)
            let changed = await XCTWaiter.fulfillment(
                of: [XCTNSPredicateExpectation(predicate: expected, object: avatar)], timeout: shellTimeout)
            XCTAssertEqual(changed, .completed, "Choosing \(target) must open it: \(avatar.label)")
        }

        // The first space has the test store identity as its space identifier.
        app.open(try SurfaceLink.url("accounts", space: identity))
        // A pushed page has no avatar. The avatar of the root below it names the open space.
        let space = app.buttons["shell.toolbar.avatar"]
        let accounts = app.shellElement("native.accounts")
        let shown = accounts.waitForExistence(timeout: shellTimeout)
        if shown {
            // The avatar of the root stays in the tree while the page moves in. Go back only from the complete page.
            XCTAssertTrue(space.waitForNonExistence(timeout: shellTimeout), "A pushed page must have no avatar.")
            app.navigationBars.buttons.element(boundBy: 0).tap()
        }
        let named = space.waitForExistence(timeout: shellTimeout)
        let screen = XCTAttachment(screenshot: app.screenshot())
        screen.name = "App after a link to the first space"
        screen.lifetime = .keepAlways
        add(screen)
        XCTAssertTrue(named, "The avatar must name its space.")
        if named {
            XCTAssertFalse(space.label.contains(secondName), "The link must open the first space: \(space.label)")
        }
        XCTAssertTrue(shown, "The link must open Accounts in the first space.")
        XCTAssertTrue(shellTabButton(.capital, in: app).isSelected, "Accounts must open on Capital.")
    }
}

/// The URL of a system surface link, in the form the widgets write.
enum SurfaceLink {
    static func url(_ path: String, space: String) throws -> URL {
        try XCTUnwrap(URL(string: "veyrandi://open/\(path)?space=\(space)"))
    }
}

@MainActor
extension XCTestCase {
    /// The test store identity, which is also the space identifier of that store.
    func testStoreIdentity(of app: XCUIApplication) -> String? {
        let arguments = app.launchArguments
        guard let index = arguments.firstIndex(of: "-native-test-store"), arguments.indices.contains(index + 1)
        else { return nil }
        return arguments[index + 1]
    }
}
