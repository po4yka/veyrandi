import CoreGraphics
import Testing

struct ShellMenuGeometryTests {
    @Test("A popup covering the old fixed tap requires a genuinely external full target")
    func popupCoversOldTap() {
        let window = CGRect(x: 0, y: 0, width: 402, height: 874)
        let popup = CGRect(x: 16, y: 480, width: 370, height: 200)
        #expect(popup.contains(CGPoint(x: 40.2, y: 611.8)))
        #expect(
            ShellMenuGeometry.outsideTarget(window: window, navigation: top(window), popup: popup)
                == CGRect(x: 179, y: 218, width: 44, height: 44))
    }

    @Test("The outside tap moves off a tappable row and fails when no empty point exists")
    func outsideTapAvoidsControls() {
        let window = CGRect(x: 0, y: 0, width: 402, height: 874)
        let popup = CGRect(x: 16, y: 480, width: 370, height: 200)
        let row = CGRect(x: 0, y: 200, width: 402, height: 80)
        let target = ShellMenuGeometry.outsideTarget(
            window: window, navigation: top(window), popup: popup, avoiding: [row])
        #expect(target == CGRect(x: 180, y: 156, width: 44, height: 44))
        let cards = [CGRect(x: 16, y: 0, width: 370, height: 480), CGRect(x: 16, y: 680, width: 370, height: 194)]
        let gutter = ShellMenuGeometry.outsideTarget(
            window: window, navigation: top(window), popup: popup, avoiding: cards)
        #expect(gutter.map { found in cards.allSatisfy { !$0.intersects(found) } } == true)
        #expect(gutter?.width == 10)
        let covered = [CGRect(x: 0, y: 0, width: 402, height: 480), CGRect(x: 0, y: 680, width: 402, height: 194)]
        #expect(
            ShellMenuGeometry.outsideTarget(window: window, navigation: top(window), popup: popup, avoiding: covered)
                == nil)
    }

    @Test("A root bar beside the popup gives an outside target clear of its toolbar buttons")
    func outsideTapStaysInTheRootBar() throws {
        let bar = CGRect(x: 0, y: 62, width: 402, height: 106)
        let popup = CGRect(x: 48, y: 62, width: 250, height: 104)
        let buttons = [CGRect(x: 20, y: 66, width: 56, height: 36), CGRect(x: 306, y: 66, width: 76, height: 36)]
        let target = try #require(
            ShellMenuGeometry.outsideTarget(window: bar, navigation: bar, popup: popup, avoiding: buttons))
        #expect(bar.contains(target))
        #expect(!target.intersects(popup))
        #expect(buttons.allSatisfy { !$0.intersects(target) })
    }

    @Test(arguments: [
        (CGRect(x: 80, y: 0, width: 220, height: 200), CGRect(x: 18, y: 78, width: 44, height: 44)),
        (CGRect(x: 0, y: 0, width: 220, height: 200), CGRect(x: 238, y: 78, width: 44, height: 44)),
        (CGRect(x: 0, y: 80, width: 300, height: 120), CGRect(x: 128, y: 18, width: 44, height: 44)),
        (CGRect(x: 0, y: 0, width: 300, height: 120), CGRect(x: 128, y: 138, width: 44, height: 44)),
    ])
    func eachOnlyExternalSide(popup: CGRect, target: CGRect) {
        let window = CGRect(x: 0, y: 0, width: 300, height: 200)
        #expect(ShellMenuGeometry.outsideTarget(window: window, navigation: top(window), popup: popup) == target)
    }

    @Test func shiftedWindowOrigin() {
        let window = CGRect(x: 100, y: 200, width: 300, height: 200)
        let popup = CGRect(x: 180, y: 200, width: 220, height: 200)
        #expect(
            ShellMenuGeometry.outsideTarget(window: window, navigation: top(window), popup: popup)
                == CGRect(x: 118, y: 278, width: 44, height: 44))
    }

    @Test func exactMinimumAndDeterministicEqualArea() {
        #expect(
            ShellMenuGeometry.outsideTarget(
                window: CGRect(x: 0, y: 0, width: 44, height: 100),
                navigation: top(CGRect(x: 0, y: 0, width: 44, height: 100)),
                popup: CGRect(x: 0, y: 56, width: 44, height: 44))
                == CGRect(x: 0, y: 6, width: 44, height: 44))
        #expect(
            ShellMenuGeometry.outsideTarget(
                window: CGRect(x: 0, y: 0, width: 200, height: 200),
                navigation: top(CGRect(x: 0, y: 0, width: 200, height: 200)),
                popup: CGRect(x: 50, y: 50, width: 100, height: 100))
                == CGRect(x: 3, y: 78, width: 44, height: 44))
    }

    @Test func noExternalTarget() {
        let window = CGRect(x: 0, y: 0, width: 300, height: 200)
        #expect(ShellMenuGeometry.outsideTarget(window: window, navigation: top(window), popup: window) == nil)
        #expect(
            ShellMenuGeometry.outsideTarget(
                window: window, navigation: top(window), popup: CGRect(x: 1, y: 1, width: 298, height: 198)) == nil)
        #expect(
            ShellMenuGeometry.outsideTarget(
                window: window, navigation: top(window), popup: CGRect(x: 301, y: 0, width: 80, height: 80)) == nil)
    }

    @Test("Without a complete 44-point band the largest band inset by one point supplies the target")
    func narrowBandInsetByOnePoint() {
        let window = CGRect(x: 0, y: 0, width: 300, height: 200)
        #expect(
            ShellMenuGeometry.outsideTarget(
                window: window, navigation: top(window), popup: CGRect(x: 21, y: 21, width: 258, height: 158))
                == CGRect(x: 128, y: 1, width: 44, height: 19))
    }

    @Test(
        "The system status area above the native root bar is never a target",
        arguments: [
            (CGRect(x: 8, y: 62, width: 370, height: 874), CGRect(x: 379, y: 446, width: 22, height: 44)),
            (CGRect(x: 24, y: 62, width: 370, height: 874), CGRect(x: 1, y: 446, width: 22, height: 44)),
        ])
    func statusAreaExcluded(popup: CGRect, target: CGRect) {
        let window = CGRect(x: 0, y: 0, width: 402, height: 874)
        let bar = CGRect(x: 0, y: 62, width: 402, height: 54)
        #expect(ShellMenuGeometry.outsideTarget(window: window, navigation: top(window), popup: popup)?.midY == 31)
        #expect(ShellMenuGeometry.outsideTarget(window: window, navigation: bar, popup: popup) == target)
    }

    @Test func invalidOrForeignNavigationFailsClosed() {
        let window = CGRect(x: 0, y: 0, width: 402, height: 874)
        let popup = CGRect(x: 8, y: 300, width: 370, height: 200)
        let bars: [CGRect] = [
            .null, .infinite, .zero,
            CGRect(x: 0, y: CGFloat.nan, width: 402, height: 54),
            CGRect(x: 0, y: -10, width: 402, height: 54),
            CGRect(x: 0, y: 840, width: 402, height: 54),
            CGRect(x: 402, y: 62, width: 402, height: 54),
        ]
        for bar in bars {
            #expect(ShellMenuGeometry.outsideTarget(window: window, navigation: bar, popup: popup) == nil)
        }
    }

    @Test("An overextended native popup still permits only targets outside its original full rectangle")
    func actualOverextendedPopup() {
        let window = CGRect(x: 0, y: 0, width: 402, height: 874)
        let popup = CGRect(x: 24, y: 339, width: 370, height: 874)
        let settings = CGRect(x: 24, y: 496, width: 370, height: 126)
        #expect(settings.contains(CGPoint(x: 40.2, y: 611.8)))
        #expect(
            ShellMenuGeometry.outsideTarget(window: window, navigation: top(window), popup: popup)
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
            #expect(ShellMenuGeometry.outsideTarget(window: frame, navigation: top(valid), popup: valid) == nil)
            #expect(ShellMenuGeometry.outsideTarget(window: valid, navigation: top(valid), popup: frame) == nil)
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
        #expect(ShellMenuGeometry.outsideTarget(window: window, navigation: top(window), popup: popup) == nil)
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
        #expect(ShellMenuGeometry.outsideTarget(window: window, navigation: top(window), popup: popup) == nil)
    }

    private func top(_ window: CGRect) -> CGRect {
        CGRect(x: window.minX, y: window.minY, width: window.width, height: 1)
    }
}
