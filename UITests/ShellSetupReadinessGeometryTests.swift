import CoreGraphics
import XCTest

/// Pure geometry checks do not qualify installed-app readiness or its deadline.
@MainActor
final class ShellSetupReadinessGeometryTests: XCTestCase {
    func testObservedM5EmptyBottomKeyboardCannotOccludeEitherSetupActionSize() {
        let window = CGRect(x: 0, y: 0, width: 1032, height: 1376)
        let keyboard = CGRect(x: 0, y: 1376, width: 1032, height: 0)
        for action in [
            CGRect(x: 16, y: 1293.5, width: 1000, height: 46.5),
            CGRect(x: 16, y: 1250.5, width: 1000, height: 89.5),
        ] {
            XCTAssertTrue(ShellSetupReadiness.keyboardIsClear(keyboard, action: action, window: window))
        }
    }

    func testEmptyKeyboardUsesClosedBoundsWithNonzeroWindowOrigin() {
        let window = CGRect(x: 20, y: 30, width: 400, height: 800)
        let action = CGRect(x: 40, y: 700, width: 360, height: 50)
        let emptyRoots = [
            CGRect(x: 20, y: 830, width: 400, height: 0),
            CGRect(x: 420, y: 30, width: 0, height: 800),
            CGRect(x: 420, y: 830, width: 0, height: 0),
            CGRect(x: 100, y: 710, width: 0, height: 20),
            CGRect(x: 40, y: 720, width: 300, height: 0),
        ]
        for keyboard in emptyRoots {
            XCTAssertTrue(ShellSetupReadiness.keyboardIsClear(keyboard, action: action, window: window))
        }
    }

    func testNonemptyKeyboardMustBeContainedAndBelowCompleteAction() {
        let window = CGRect(x: 0, y: 0, width: 402, height: 874)
        let action = CGRect(x: 16, y: 483.5, width: 370, height: 46.5)
        XCTAssertTrue(
            ShellSetupReadiness.keyboardIsClear(
                CGRect(x: 0, y: 590, width: 402, height: 226), action: action, window: window))
        XCTAssertTrue(
            ShellSetupReadiness.keyboardIsClear(
                CGRect(x: 0, y: 530, width: 402, height: 344), action: action, window: window))
        XCTAssertFalse(
            ShellSetupReadiness.keyboardIsClear(
                CGRect(x: 0, y: 529.5, width: 402, height: 344.5), action: action, window: window))
        XCTAssertFalse(
            ShellSetupReadiness.keyboardIsClear(
                CGRect(x: 0, y: 590, width: 403, height: 226), action: action, window: window))
    }

    func testEmptyKeyboardOutsideClosedWindowIsRejected() {
        let window = CGRect(x: 20, y: 30, width: 400, height: 800)
        let action = CGRect(x: 40, y: 700, width: 360, height: 50)
        for keyboard in [
            CGRect(x: 20, y: 831, width: 400, height: 0),
            CGRect(x: 19, y: 830, width: 400, height: 0),
            CGRect(x: 20, y: 830, width: 401, height: 0),
            CGRect(x: 420, y: 29, width: 0, height: 800),
            CGRect(x: 420, y: 30, width: 0, height: 801),
        ] {
            XCTAssertFalse(ShellSetupReadiness.keyboardIsClear(keyboard, action: action, window: window))
        }
    }

    func testKeyboardRawNegativeAndNonfiniteGeometryIsRejected() {
        let window = CGRect(x: 0, y: 0, width: 402, height: 874)
        let action = CGRect(x: 16, y: 483.5, width: 370, height: 46.5)
        let invalid = [
            CGRect(x: 402, y: 874, width: -402, height: 0),
            CGRect(x: 0, y: 874, width: 0, height: -100),
            CGRect(x: 402, y: 874, width: -402, height: -100),
            CGRect(x: CGFloat.nan, y: 874, width: 402, height: 0),
            CGRect(x: 0, y: CGFloat.infinity, width: 402, height: 0),
            CGRect(x: 0, y: 874, width: CGFloat.infinity, height: 0),
            CGRect.null,
            CGRect.infinite,
        ]
        for keyboard in invalid {
            XCTAssertFalse(ShellSetupReadiness.keyboardIsClear(keyboard, action: action, window: window))
        }
    }

    func testEmptyKeyboardDoesNotPermitInvalidWindowOrAction() {
        let window = CGRect(x: 0, y: 0, width: 402, height: 874)
        let keyboard = CGRect(x: 0, y: 874, width: 402, height: 0)
        for action in [
            CGRect(x: 16, y: 483.5, width: 370, height: 0),
            CGRect(x: 386, y: 483.5, width: -370, height: 46.5),
            CGRect(x: 16, y: CGFloat.nan, width: 370, height: 46.5),
            CGRect(x: 16, y: 850, width: 370, height: 46.5),
        ] {
            XCTAssertFalse(ShellSetupReadiness.keyboardIsClear(keyboard, action: action, window: window))
        }
        XCTAssertFalse(
            ShellSetupReadiness.keyboardIsClear(
                keyboard, action: CGRect(x: 16, y: 483.5, width: 370, height: 46.5),
                window: CGRect(x: 0, y: 0, width: 402, height: 0)))
    }

    func testExplicitVisibleKeyboardRejectsEmptyRootWithoutChangingClearActionPolicy() {
        let window = CGRect(x: 0, y: 0, width: 402, height: 874)
        let action = CGRect(x: 16, y: 483.5, width: 370, height: 46.5)
        for empty in [CGRect(x: 0, y: 874, width: 402, height: 0), CGRect(x: 40, y: 500, width: 300, height: 0)] {
            XCTAssertTrue(ShellSetupReadiness.keyboardIsClear(empty, action: action, window: window))
            XCTAssertFalse(
                ShellSetupReadiness.keyboardIsClear(
                    empty, action: action, window: window, requiresVisibleKeyboard: true))
        }
        XCTAssertTrue(
            ShellSetupReadiness.keyboardIsClear(
                CGRect(x: 0, y: 590, width: 402, height: 226), action: action, window: window,
                requiresVisibleKeyboard: true))
        XCTAssertFalse(
            ShellSetupReadiness.keyboardIsClear(
                CGRect(x: 0, y: 529.5, width: 402, height: 344.5), action: action, window: window,
                requiresVisibleKeyboard: true))
    }
}
