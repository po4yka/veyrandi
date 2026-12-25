import XCTest

@MainActor
final class NativeObservationBoundaryTests: XCTestCase {
    func testSyntheticRequestRoundTrip() async throws {
        let observation = try NativeObservationRequestSupport()
        let app = launchShell(observation.launchArguments)
        XCTAssertTrue(app.scrollViews["native.setup.page"].waitForExistence(timeout: shellTimeout))
        _ = try XCTUnwrap(
            app.scrollViews["native.setup.page"].exists ? true : nil,
            "The isolated native app must be alive before its request is sent.")
        try await observation.ping(in: self)
    }

    func testStagedRequestKeepsServiceAliveUntilPublication() async throws {
        let observation = try NativeObservationRequestSupport()
        let app = launchShell(observation.launchArguments)
        let setup = app.scrollViews["native.setup.page"]
        XCTAssertTrue(setup.waitForExistence(timeout: shellTimeout))
        _ = try XCTUnwrap(setup.exists ? true : nil)
        try await observation.ping(in: self)
        try await observation.assertStagedPublicationWaitsForCommit(in: self)
        XCTAssertEqual(app.state, .runningForeground)
    }

    func testConcurrentFinalRequestEntryIsNotReplaced() async throws {
        try await NativeObservationRequestSupport().assertPublicationDoesNotReplaceConcurrentEntry(in: self)
    }

    func testMissingObservationFlagRejectsRequest() async throws {
        try await assertRejected(.missingObservationFlag)
    }

    func testMalformedRequestUUIDRejectsRequest() async throws {
        try await assertRejected(.malformedRequestUUID)
    }

    func testForeignStoreRejectsRequest() async throws {
        try await assertRejected(.foreignStore)
    }

    func testDuplicateJSONKeysRejectRequest() async throws {
        try await assertRejected(.duplicateJSONKeys)
    }

    func testDanglingResponseEntryIsNotReplaced() async throws {
        try await assertRejected(.danglingResponse)
    }

    func testFIFORequestRejectsWithoutBlockingNativeSetup() async throws {
        try await assertRejected(.fifoRequest)
    }

    private func assertRejected(_ fault: NativeObservationRequestSupport.Fault) async throws {
        let observation = try NativeObservationRequestSupport()
        try observation.prepare(fault)
        let app = launchShell(observation.launchArguments(for: fault))
        let setup = app.scrollViews["native.setup.page"]
        XCTAssertTrue(setup.waitForExistence(timeout: shellTimeout))
        _ = try XCTUnwrap(setup.exists ? true : nil, "The isolated native app must be alive before its request.")
        try await observation.assertRejected(fault, in: self)
        XCTAssertEqual(app.state, .runningForeground, "A rejected request must leave native setup in the foreground.")
        if fault == .fifoRequest {
            guard await passSetupColor(in: app) else { return }
            let next = app.shellElement("native.setup.continue")
            XCTAssertFalse(next.isEnabled)
            app.buttons["EUR"].firstMatch.tap()
            XCTAssertTrue(next.isEnabled, "Native setup must actually handle its EUR action after the FIFO request.")
        }
    }
}
