import Foundation
import XCTest

@MainActor
extension XCTestCase {
    /// Attaches the accessibility snapshot of the app as JSON for `tools/parity_check.py`; returns the node count.
    @discardableResult
    func attachParityTree(of app: XCUIApplication, state: String) throws -> Int {
        var count = 0
        func node(_ snapshot: any XCUIElementSnapshot) -> [String: Any] {
            count += 1
            return [
                "type": parityTypes[snapshot.elementType] ?? "other",
                "label": snapshot.label,
                "value": snapshot.value.map { "\($0)" } ?? "",
                "identifier": snapshot.identifier,
                "children": snapshot.children.map(node),
            ]
        }
        let tree: [String: Any] = ["state": state, "root": node(try app.snapshot())]
        let data = try JSONSerialization.data(withJSONObject: tree, options: [.sortedKeys])
        let attachment = XCTAttachment(data: data, uniformTypeIdentifier: "public.json")
        attachment.name = "parity-\(state)"
        attachment.lifetime = .keepAlways
        add(attachment)
        return count
    }
}

/// The element types that `tools/parity_check.py` maps; every other type is a container.
private let parityTypes: [XCUIElement.ElementType: String] = [
    .application: "application", .button: "button", .cell: "cell", .image: "image", .link: "link",
    .navigationBar: "navigationBar", .searchField: "searchField", .secureTextField: "secureTextField",
    .staticText: "staticText", .switch: "switch", .textField: "textField",
]

/// Exports the native trees that `tools/parity_check.py` compares with the mockup states.
/// Opt-in: `tools/test-ios.sh ui VeyrandiUITests/ParityTreeExportTests`; the `ui` and `all` lanes skip it.
@MainActor
final class ParityTreeExportTests: XCTestCase {
    func testSettingsTreeExportsForParity() throws {
        let app = launchShell(ShellLaunch.english + ["-native-test-store", UUID().uuidString, "-native-test-demo"])
        openShellSheet(from: "shell.toolbar.avatar", in: app)
        XCTAssertTrue(app.shellElement("native.settings.form").waitForExistence(timeout: shellTimeout))
        XCTAssertGreaterThan(try attachParityTree(of: app, state: "settings"), 1)
    }
}
