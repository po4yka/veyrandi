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
}
