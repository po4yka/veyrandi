import CoreGraphics
import Foundation
import XCTest

/// Uses the actual Settings controls and restores the original mode and schedule.
@MainActor
final class ShellSystemAppearance {
    private struct State {
        let mode: XCUIDevice.Appearance
        let automatic: Bool
    }

    private enum Failure: Error {
        case unavailable(String)
        case unsupportedMode
    }

    private let settings: XCUIApplication
    private let original: State

    init() throws {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        settings.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        settings.launch()
        do {
            try Self.openAppearance(in: settings)
            self.original = try Self.readState(in: settings)
            self.settings = settings
            Self.capture("Original system appearance", in: settings)
        } catch {
            Self.capture("System appearance initialization failed", in: settings)
            settings.terminate()
            throw error
        }
    }

    func set(_ mode: XCUIDevice.Appearance, returningTo app: XCUIApplication? = nil) throws {
        guard mode == .light || mode == .dark else { throw Failure.unsupportedMode }
        settings.activate()
        try Self.openAppearance(in: settings)
        try Self.setAutomatic(false, in: settings)
        try Self.select(mode, in: settings)
        let state = try Self.readState(in: settings)
        guard state.mode == mode, !state.automatic else {
            throw Failure.unavailable("Settings did not retain the requested appearance.")
        }
        Self.capture("System appearance selected \(mode)", in: settings)
        app?.activate()
    }

    func restore() {
        settings.activate()
        defer { settings.terminate() }
        do {
            try Self.openAppearance(in: settings)
            try Self.setAutomatic(false, in: settings)
            try Self.select(original.mode, in: settings)
            try Self.setAutomatic(original.automatic, in: settings)
            let state = try Self.readState(in: settings)
            guard state.automatic == original.automatic,
                original.automatic || state.mode == original.mode
            else { throw Failure.unavailable("Settings did not restore the original appearance.") }
            Self.capture("Restored original system appearance", in: settings)
        } catch {
            Self.capture("System appearance restoration failed", in: settings)
            XCTFail("Cannot restore the original system appearance: \(error)")
        }
    }

    private static func modeButton(_ mode: XCUIDevice.Appearance, in settings: XCUIApplication) -> XCUIElement {
        settings.buttons.containing(.staticText, identifier: mode == .dark ? "Dark" : "Light").firstMatch
    }

    private static func openAppearance(in settings: XCUIApplication) throws {
        guard settings.windows.firstMatch.waitForExistence(timeout: shellTimeout) else {
            throw Failure.unavailable("Settings did not open.")
        }
        for _ in 0..<8 {
            let modesExist = modeButton(.light, in: settings).exists && modeButton(.dark, in: settings).exists
            if settings.navigationBars["Appearance"].exists, modesExist { return }
            let entry = settings.buttons["com.apple.settings.appearance"].firstMatch
            if entry.exists {
                try position(entry, in: settings)
                entry.tap()
                guard settings.navigationBars["Appearance"].waitForExistence(timeout: shellTimeout) else {
                    throw Failure.unavailable("Settings did not open Appearance.")
                }
                return
            }
            let back = settings.buttons["BackButton"].firstMatch
            if back.isHittable { back.tap() } else { settings.swipeUp() }
        }
        throw Failure.unavailable("Settings did not expose its Appearance route.")
    }

    private static func readState(in settings: XCUIApplication) throws -> State {
        let light = modeButton(.light, in: settings), dark = modeButton(.dark, in: settings)
        let value = settings.switches["Automatic"].firstMatch.value as? String
        guard light.exists, dark.exists, light.isSelected != dark.isSelected,
            let value, ["0", "1"].contains(value)
        else { throw Failure.unavailable("Settings must expose one selected mode and a readable Automatic switch.") }
        return State(mode: dark.isSelected ? .dark : .light, automatic: value == "1")
    }

    private static func select(_ mode: XCUIDevice.Appearance, in settings: XCUIApplication) throws {
        let button = modeButton(mode, in: settings)
        guard button.waitForExistence(timeout: shellTimeout) else {
            throw Failure.unavailable("Settings did not expose the requested mode.")
        }
        if !button.isSelected {
            try position(button, in: settings)
            button.tap()
        }
        let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "selected == true"), object: button)
        guard XCTWaiter.wait(for: [selected], timeout: shellTimeout) == .completed else {
            throw Failure.unavailable("Settings did not select the requested mode.")
        }
    }

    private static func setAutomatic(_ enabled: Bool, in settings: XCUIApplication) throws {
        let control = settings.switches["Automatic"].firstMatch
        guard control.waitForExistence(timeout: shellTimeout),
            let current = control.value as? String, ["0", "1"].contains(current)
        else { throw Failure.unavailable("Settings did not expose a readable Automatic switch.") }
        let expected = enabled ? "1" : "0"
        if current != expected {
            try position(control, in: settings, trailing: true)
            control.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0.5))
                .withOffset(CGVector(dx: -24, dy: 0)).tap()
        }
        let changed = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "value == %@", expected), object: control)
        guard XCTWaiter.wait(for: [changed], timeout: shellTimeout) == .completed else {
            throw Failure.unavailable("Settings did not change Automatic.")
        }
    }

    private static func position(_ element: XCUIElement, in settings: XCUIApplication, trailing: Bool = false) throws {
        for attempt in 0...6 {
            let window = settings.windows.firstMatch.frame
            let navigation =
                settings.navigationBars.allElementsBoundByIndex.filter(\.isHittable)
                .map(\.frame.maxY).max() ?? window.minY
            let top = max(window.minY + 8, navigation + 8)
            let viewport = CGRect(
                x: window.minX + 8, y: top, width: window.width - 16,
                height: max(0, window.maxY - top - 16))
            let frame = element.frame
            let point = CGPoint(x: trailing ? frame.maxX - 24 : frame.midX, y: frame.midY)
            if viewport.contains(point), element.isHittable { return }
            guard attempt < 6, viewport.height > 40 else { break }
            let center = settings.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: viewport.midX, dy: viewport.midY))
            let delta = viewport.height * 0.3 * (point.y < viewport.minY ? 1.0 : -1.0)
            center.press(forDuration: 0.01, thenDragTo: center.withOffset(CGVector(dx: 0, dy: delta)))
        }
        capture("System appearance control is outside the usable viewport", in: settings)
        throw Failure.unavailable("Settings appearance control cannot be tapped inside the visible content.")
    }

    private static func capture(_ name: String, in settings: XCUIApplication) {
        XCTContext.runActivity(named: name) { activity in
            let facts = XCTAttachment(string: settings.debugDescription)
            facts.name = "\(name) controls"; facts.lifetime = .keepAlways
            activity.add(facts)
            let pixels = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            pixels.name = "\(name) actual device"; pixels.lifetime = .keepAlways
            activity.add(pixels)
        }
    }
}
