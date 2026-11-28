import XCTest

extension NativeTestBook {
    static let shellFixture = NativeTestBook(currency: "EUR").account("Shell fixture account")
}

@MainActor
extension XCTestCase {
    func launchPreparedShell(
        _ book: NativeTestBook, store: String = UUID().uuidString, _ arguments: [String] = [],
        file: StaticString = #filePath, line: UInt = #line
    ) -> XCUIApplication {
        let app = launchShell(arguments + ["-native-test-store", store] + book.launchArguments)
        XCTAssertTrue(
            app.shellElement("native.accounts").waitForExistence(timeout: shellTimeout),
            "The prepared book must open on Overview.", file: file, line: line)
        return app
    }

    func launchAcceptedShell(_ arguments: [String]) async -> XCUIApplication {
        launchPreparedShell(.shellFixture, arguments)
    }
}
