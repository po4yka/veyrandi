import XCTest

/// The positive installed-app round trip qualifies transport, not native image geometry or contrast.
@MainActor
final class NativeObservationBoundaryTests: XCTestCase {
    func testSyntheticRequestRoundTrip() async throws {
        let observation = try NativeObservationRequestSupport()
        let app = launchShell(observation.launchArguments)
        XCTAssertTrue(app.shellElement("native.setup.currency").waitForExistence(timeout: shellTimeout))
        _ = try XCTUnwrap(
            app.shellElement("native.setup.currency").exists ? true : nil,
            "The isolated native app must be alive before its request is sent.")
        try await observation.ping(in: self)
    }

    func testStagedRequestKeepsServiceAliveUntilPublication() async throws {
        let observation = try NativeObservationRequestSupport()
        let app = launchShell(observation.launchArguments)
        let currency = app.shellElement("native.setup.currency")
        XCTAssertTrue(currency.waitForExistence(timeout: shellTimeout))
        _ = try XCTUnwrap(currency.exists ? true : nil)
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
        let currency = app.shellElement("native.setup.currency")
        XCTAssertTrue(currency.waitForExistence(timeout: shellTimeout))
        _ = try XCTUnwrap(currency.exists ? true : nil, "The isolated native app must be alive before its request.")
        try await observation.assertRejected(fault, in: self)
        XCTAssertEqual(app.state, .runningForeground, "A rejected request must leave native setup in the foreground.")
        if fault == .fifoRequest {
            let next = app.shellElement("native.setup.continue")
            XCTAssertFalse(next.isEnabled)
            app.buttons["EUR"].firstMatch.tap()
            XCTAssertTrue(next.isEnabled, "Native setup must actually handle its EUR action after the FIFO request.")
        }
    }
}
