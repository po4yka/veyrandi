import CoreGraphics
import XCTest

/// Binds Budget measurements to the actual native navigation and root-control owners.
@MainActor
struct NativeBudgetRootChromeTestSupport {
    let navigation: XCUIElement
    let detail: XCUIElement
    let owner: XCUIElement
    let controls: [XCUIElement]
    let window: CGRect

    private static let labels = ["Overview", "Transactions", "Planning", "Capital", "Analytics"]
    private static let identifiers = ["overview", "transactions", "planning", "capital", "analytics"]
        .map { "shell.tab." + $0 }
    private typealias RootControls = (owner: XCUIElement, controls: [XCUIElement])

    static func observe(in app: XCUIApplication) throws -> Self {
        let navigation = app.navigationBars.matching(identifier: "Contrast limit")
            .allElementsBoundByAccessibilityElement
        let details = app.collectionViews.matching(identifier: "native.budget.detail")
            .allElementsBoundByAccessibilityElement
        let bar = try XCTUnwrap(
            navigation.count == 1 ? navigation.first : nil, "One Budget navigation owner is required.")
        let detail = try XCTUnwrap(details.count == 1 ? details.first : nil, "One Budget collection owner is required.")
        let window = app.windows.firstMatch.frame
        let roots = try rootControls(in: app, window: window)
        _ = try XCTUnwrap(
            valid(window) && valid(bar.frame) && window.contains(bar.frame) && valid(detail.frame) ? true : nil,
            "Budget owners must have finite, positive native frames.")
        try validate(roots.controls, in: roots.owner, window: window)
        return Self(navigation: bar, detail: detail, owner: roots.owner, controls: roots.controls, window: window)
    }

    func viewport() throws -> CGRect {
        let content = detail.frame.intersection(window)
        _ = try XCTUnwrap(Self.valid(content) ? true : nil, "The actual Budget collection must intersect its window.")
        var left = content.minX, right = content.maxX
        var top = max(content.minY, navigation.frame.maxY), bottom = content.maxY
        let chrome = owner.frame.intersection(content)
        if !chrome.isEmpty {
            if chrome.width >= chrome.height {
                if chrome.midY < content.midY { top = max(top, chrome.maxY) } else { bottom = min(bottom, chrome.minY) }
            } else if chrome.midX < content.midX {
                left = max(left, chrome.maxX)
            } else {
                right = min(right, chrome.minX)
            }
        }
        let viewport = CGRect(x: left, y: top + 8, width: right - left, height: bottom - top - 16)
        return try XCTUnwrap(
            Self.valid(viewport) && content.contains(viewport) ? viewport : nil,
            "The complete Budget viewport must retain its original eight-point inner margins.")
    }

    private static func rootControls(in app: XCUIApplication, window: CGRect) throws -> RootControls {
        let bars = app.tabBars.allElementsBoundByAccessibilityElement.filter {
            valid($0.frame) && $0.frame.intersects(window)
        }
        if !bars.isEmpty {
            let bar = try XCTUnwrap(bars.count == 1 ? bars.first : nil, "The native TabBar owner must be unique.")
            return (bar, bar.buttons.allElementsBoundByIndex)
        }
        let owner = try topStrip(in: app)
        let controls = try identifiers.map { identifier in
            let matches = owner.buttons.matching(identifier: identifier).allElementsBoundByAccessibilityElement
            let terminal = matches.filter {
                !$0.descendants(matching: .button).matching(identifier: identifier).firstMatch.exists
            }
            return try XCTUnwrap(
                terminal.count == 1 ? terminal.first : nil, "Each root identifier needs one terminal native Button.")
        }
        let toggle = owner.buttons.matching(NSPredicate(format: "identifier ==[c] %@", "ToggleSideBar"))
        _ = try XCTUnwrap(
            toggle.count == 1 && toggle.firstMatch.isEnabled && toggle.firstMatch.isHittable
                && owner.frame.contains(toggle.firstMatch.frame) && window.contains(toggle.firstMatch.frame)
                ? true : nil,
            "The actual top strip must retain its native Sidebar toggle.")
        return (owner, controls)
    }

    private static func topStrip(in app: XCUIApplication) throws -> XCUIElement {
        var query = app.descendants(matching: .any)
            .containing(NSPredicate(format: "identifier ==[c] %@", "ToggleSideBar"))
        for identifier in identifiers { query = query.containing(.button, identifier: identifier) }
        let owners = try query.allElementsBoundByAccessibilityElement.filter { candidate in
            let children = try candidate.snapshot().children.filter { $0.elementType == .button }
            return identifiers.allSatisfy { identifier in children.contains { $0.identifier == identifier } }
                && children.contains { $0.identifier.lowercased() == "togglesidebar" }
        }
        return try XCTUnwrap(
            owners.count == 1 ? owners.first : nil,
            "A missing TabBar requires one observed native owner of all five roots and ToggleSideBar.")
    }

    private static func validate(_ controls: [XCUIElement], in owner: XCUIElement, window: CGRect) throws {
        XCTAssertEqual(controls.map(\.label), labels, "Keep all five exact native root labels and their order.")
        _ = try XCTUnwrap(controls.count == labels.count ? true : nil, "All five native root controls are required.")
        _ = try XCTUnwrap(
            valid(owner.frame) && window.contains(owner.frame) ? true : nil,
            "The complete native root owner must lie inside the actual window.")
        for (index, control) in controls.enumerated() {
            _ = try XCTUnwrap(
                control.exists && control.isEnabled && control.isHittable && valid(control.frame)
                    && owner.frame.contains(control.frame) && window.contains(control.frame) ? true : nil,
                "Every whole native root control must be enabled, hittable and contained.")
            XCTAssertEqual(control.isSelected, index == 2, "Planning must remain the selected native root.")
        }
        XCTAssertTrue(
            zip(controls, controls.dropFirst()).allSatisfy { $0.frame.minX < $1.frame.minX },
            "The five native root controls must retain their actual left-to-right order.")
    }

    private static func valid(_ frame: CGRect) -> Bool {
        !frame.isNull && !frame.isInfinite && frame.size.width > 0 && frame.size.height > 0
            && [frame.minX, frame.minY, frame.maxX, frame.maxY].allSatisfy(\.isFinite)
    }
}
