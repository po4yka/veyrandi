import UIKit
import Vision
import XCTest

@MainActor
final class NativeLargestTextAmountTests: XCTestCase {
    private static let digits = "123456789"

    func testAccountBalanceShowsEachDigitInEnglish() throws {
        try assertAccountBalance(ShellLaunch.english + ShellLaunch.largestText)
    }

    func testAccountBalanceShowsEachDigitInRussian() throws {
        try assertAccountBalance(ShellLaunch.russian + ShellLaunch.largestText)
    }

    func testRecordRowAndDayHeaderShowEachDigitInEnglish() throws {
        try assertRecordAmounts(ShellLaunch.english + ShellLaunch.largestText)
    }

    func testRecordRowAndDayHeaderShowEachDigitInRussian() throws {
        try assertRecordAmounts(ShellLaunch.russian + ShellLaunch.largestText)
    }

    private func assertAccountBalance(_ arguments: [String]) throws {
        let book = NativeTestBook(currency: "EUR").account("Reserve", currency: "USD", opening: "1234567.89")
        let app = launchPreparedShell(book, arguments)
        shellTabButton(.capital, in: app).tap()
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.account."))
            .matching(NSPredicate(format: "label CONTAINS %@", "Reserve")).firstMatch
        reveal(row, in: app)
        try assertWholeAmount(in: row, currency: "$")
        row.tap()
        let balance = app.shellElement("native.account.detail.balance")
        XCTAssertTrue(balance.waitForExistence(timeout: shellTimeout))
        try assertWholeAmount(in: balance, currency: "$")
        let level = app.shellElement("native.chart.balanceHistory.plot")
        let start = level.frame.minY
        level.swipeUp()
        XCTAssertLessThan(level.frame.minY, start, "A swipe that starts on the line scrolls the page.")
    }

    private func assertRecordAmounts(_ arguments: [String]) throws {
        let book = NativeTestBook(currency: "EUR").account("Everyday", opening: "100").income("1234567.89")
        let app = launchPreparedShell(book, arguments)
        shellTabButton(.transactions, in: app).tap()
        let header = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transactions.day.2")).firstMatch
        reveal(header, in: app)
        try assertWholeAmount(in: header, currency: "€")
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "native.transaction."))
            .matching(NSPredicate(format: "label CONTAINS %@", "Everyday")).firstMatch
        reveal(row, in: app)
        try assertWholeAmount(in: row, currency: "€")
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        _ = element.waitForExistence(timeout: shellTimeout)
        let bottom = app.frame.height - 96
        for _ in 0..<8 where !element.exists || element.frame.maxY > bottom {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertTrue(element.exists)
        XCTAssertLessThanOrEqual(element.frame.maxY, bottom, "The complete element must be in view.")
    }

    private func assertWholeAmount(in element: XCUIElement, currency: String) throws {
        let screenshot = element.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = "Amount at the largest text"
        attachment.lifetime = .keepAlways
        add(attachment)
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-US"]
        try VNImageRequestHandler(cgImage: XCTUnwrap(screenshot.image.cgImage)).perform([request])
        let lines = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
        XCTAssertTrue(
            lines.contains { $0.filter(\.isNumber) == Self.digits && $0.contains(currency) },
            "One line must show each digit and the currency: \(lines)")
    }
}
