import CoreGraphics
import Testing

struct ShellMenuGeometryTests {
    @Test("A popup covering the old fixed tap requires a genuinely external full target")
    func popupCoversOldTap() {
        let window = CGRect(x: 0, y: 0, width: 402, height: 874)
        let popup = CGRect(x: 16, y: 480, width: 370, height: 200)
        #expect(popup.contains(CGPoint(x: 40.2, y: 611.8)))
        #expect(
            ShellMenuGeometry.outsideTarget(window: window, popup: popup)
                == CGRect(x: 179, y: 218, width: 44, height: 44))
    }

    @Test(arguments: [
        (CGRect(x: 80, y: 0, width: 220, height: 200), CGRect(x: 18, y: 78, width: 44, height: 44)),
        (CGRect(x: 0, y: 0, width: 220, height: 200), CGRect(x: 238, y: 78, width: 44, height: 44)),
        (CGRect(x: 0, y: 80, width: 300, height: 120), CGRect(x: 128, y: 18, width: 44, height: 44)),
        (CGRect(x: 0, y: 0, width: 300, height: 120), CGRect(x: 128, y: 138, width: 44, height: 44)),
    ])
    func eachOnlyExternalSide(popup: CGRect, target: CGRect) {
        #expect(
            ShellMenuGeometry.outsideTarget(window: CGRect(x: 0, y: 0, width: 300, height: 200), popup: popup) == target
        )
    }

    @Test func shiftedWindowOrigin() {
        let window = CGRect(x: 100, y: 200, width: 300, height: 200)
        let popup = CGRect(x: 180, y: 200, width: 220, height: 200)
        #expect(
            ShellMenuGeometry.outsideTarget(window: window, popup: popup)
                == CGRect(x: 118, y: 278, width: 44, height: 44))
    }

    @Test func exactMinimumAndDeterministicEqualArea() {
        #expect(
            ShellMenuGeometry.outsideTarget(
                window: CGRect(x: 0, y: 0, width: 44, height: 100), popup: CGRect(x: 0, y: 56, width: 44, height: 44))
                == CGRect(x: 0, y: 6, width: 44, height: 44))
        #expect(
            ShellMenuGeometry.outsideTarget(
                window: CGRect(x: 0, y: 0, width: 200, height: 200),
                popup: CGRect(x: 50, y: 50, width: 100, height: 100))
                == CGRect(x: 3, y: 78, width: 44, height: 44))
    }

    @Test func noCompleteExternalTarget() {
        let window = CGRect(x: 0, y: 0, width: 300, height: 200)
        #expect(ShellMenuGeometry.outsideTarget(window: window, popup: window) == nil)
        #expect(
            ShellMenuGeometry.outsideTarget(window: window, popup: CGRect(x: 21, y: 21, width: 258, height: 158)) == nil
        )
        #expect(
            ShellMenuGeometry.outsideTarget(window: window, popup: CGRect(x: 301, y: 0, width: 80, height: 80)) == nil)
    }

    @Test("An overextended native popup still permits only targets outside its original full rectangle")
    func actualOverextendedPopup() {
        let window = CGRect(x: 0, y: 0, width: 402, height: 874)
        let popup = CGRect(x: 24, y: 339, width: 370, height: 874)
        let settings = CGRect(x: 24, y: 496, width: 370, height: 126)
        #expect(settings.contains(CGPoint(x: 40.2, y: 611.8)))
        #expect(
            ShellMenuGeometry.outsideTarget(window: window, popup: popup)
                == CGRect(x: 179, y: 147.5, width: 44, height: 44))
    }

    @Test func invalidGeometryFailsClosed() {
        let valid = CGRect(x: 0, y: 0, width: 300, height: 200)
        let invalid: [CGRect] = [
            .null, .infinite, .zero,
            CGRect(x: 0, y: 0, width: -44, height: 44),
            CGRect(x: CGFloat.nan, y: 0, width: 44, height: 44),
            CGRect(x: 0, y: CGFloat.infinity, width: 44, height: 44),
            CGRect(x: 0, y: 0, width: CGFloat.infinity, height: 44),
        ]
        for frame in invalid {
            #expect(ShellMenuGeometry.outsideTarget(window: frame, popup: valid) == nil)
            #expect(ShellMenuGeometry.outsideTarget(window: valid, popup: frame) == nil)
        }
    }

    @Test(
        "Overlapping native rectangles cannot normalize a negative stored popup dimension into valid geometry",
        arguments: [
            CGRect(x: 88, y: 100, width: -44, height: 44),
            CGRect(x: 44, y: 144, width: 44, height: -44),
            CGRect(x: 88, y: 144, width: -44, height: -44),
        ])
    func overlappingNegativePopupSize(popup: CGRect) {
        let window = CGRect(x: 0, y: 0, width: 300, height: 200)
        #expect(window.contains(popup.standardized))
        #expect(ShellMenuGeometry.outsideTarget(window: window, popup: popup) == nil)
    }

    @Test(
        "A negative stored window dimension cannot qualify even when its standardized window contains the popup",
        arguments: [
            CGRect(x: 300, y: 0, width: -300, height: 200),
            CGRect(x: 0, y: 200, width: 300, height: -200),
            CGRect(x: 300, y: 200, width: -300, height: -200),
        ])
    func overlappingNegativeWindowSize(window: CGRect) {
        let popup = CGRect(x: 44, y: 44, width: 88, height: 88)
        #expect(window.standardized.contains(popup))
        #expect(ShellMenuGeometry.outsideTarget(window: window, popup: popup) == nil)
    }
}
