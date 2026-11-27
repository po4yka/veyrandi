import XCTest

@MainActor
extension NativePlanningContrastTests {
    func revealBudgetPeriodHeaders(in app: XCUIApplication) -> [XCUIElement] {
        let window = app.windows.firstMatch.frame
        let headers = app.staticTexts.matching(
            NSPredicate(
                format: "identifier BEGINSWITH %@ AND identifier ENDSWITH %@", "native.budget.period.", ".header"))
        for _ in 0..<8 {
            let visible = headers.allElementsBoundByIndex.filter { window.contains($0.frame) }
            if !visible.isEmpty { return visible }
            dragBudgetList(in: app, by: -window.height / 3)
        }
        return []
    }

    func revealBudgetFacts(_ facts: [XCUIElement], in app: XCUIApplication) throws {
        let window = app.windows.firstMatch.frame
        for _ in 0..<8 {
            guard !facts.allSatisfy({ $0.exists && window.contains($0.frame) }) else { break }
            dragBudgetList(in: app, by: window.height / 3)
        }
        _ = try XCTUnwrap(
            facts.allSatisfy { $0.exists && window.contains($0.frame) } ? true : nil,
            "Return to the complete original facts after the period audit.")
    }

    func dragBudgetList(in app: XCUIApplication, by distance: CGFloat) {
        let window = app.windows.firstMatch.frame
        let start = app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: window.minX + 8, dy: window.midY))
        start.press(
            forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: distance)), withVelocity: .slow,
            thenHoldForDuration: 0.1)
    }

    static let budgetElementAudits: XCUIAccessibilityAuditType = [
        .elementDetection, .hitRegion, .sufficientElementDescription, .trait,
    ]

    func admitPaceDataPoint(_ issue: XCUIAccessibilityAuditIssue, in app: XCUIApplication) -> Bool {
        let plot = app.otherElements["native.chart.budgetPace.plot"]
        let element = issue.element
        let dataPoint = element.map { $0.exists && $0.elementType == .other && plot.frame.contains($0.frame) } ?? false
        if issue.auditType == .hitRegion, plot.exists, dataPoint { return true }
        let details = XCTAttachment(
            string: "\(issue.compactDescription)\n" + (issue.element?.debugDescription ?? "No element"))
        details.name = "Budget accessibility issue"; details.lifetime = .keepAlways; add(details)
        return false
    }
}
