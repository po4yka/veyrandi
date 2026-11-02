import CoreGraphics
import Testing

struct ShellRootPanGeometryTests {
    @Test(arguments: [
        (
            CGRect(x: 78, y: 108, width: 718, height: 64),
            CGRect(x: 0, y: 108.00000000000006, width: 874, height: 229.99999999999994)
        ),
        (
            CGRect(x: 78, y: 77.99999999999994, width: 718, height: 218),
            CGRect(x: 0, y: 78, width: 874, height: 260)
        ),
    ])
    func capturedNative250SharedEdgesDoNotRequireMovement(target: CGRect, viewport: CGRect) {
        #expect(ShellFrameContainment.contains(target, in: viewport))
        #expect(ShellRootPanGeometry.verticalCorrection(target: target, in: viewport) == nil)
    }

    @Test func bottomOverflowUsesTheSamePointBounds() throws {
        let viewport = CGRect(x: 0, y: 78, width: 874, height: 260)
        let correction = try #require(
            ShellRootPanGeometry.verticalCorrection(
                target: CGRect(x: 78, y: 300, width: 718, height: 38.25), in: viewport))
        #expect(correction.upward)
        #expect(correction.overflow == 0.25)
    }

    @Test func containedOrInvalidTargetsDoNotRequestMovement() {
        let viewport = CGRect(x: 0, y: 78, width: 874, height: 260)
        for target in [
            CGRect(x: 78, y: 78, width: 718, height: 218),
            CGRect(x: 78, y: viewport.minY.nextDown, width: 718, height: 218),
            CGRect(x: -1, y: 77, width: 718, height: 218), .null, .infinite, .zero,
        ] {
            #expect(ShellRootPanGeometry.verticalCorrection(target: target, in: viewport) == nil)
        }
    }

    @Test("The retained native240 top edge must permit its complete original 44-point start target")
    func capturedFractionalTopEdge() throws {
        let viewport = CGRect(x: 0, y: 116.00000000000001, width: 402, height: 675)
        let target = try #require(ShellRootPanGeometry.startTarget(viewport: viewport, upward: false))
        #expect(target == CGRect(x: 179, y: 116.00000000000001, width: 44, height: 44))
        #expect(viewport.contains(target))
        #expect(target.midY == 138)
    }

    @Test(arguments: [
        CGRect(x: 0, y: 116.00000000000001, width: 402, height: 675),
        CGRect(x: 0, y: 250.00000000000009, width: 402, height: 541),
        CGRect(x: 25.5, y: 77.25, width: 330, height: 263),
    ])
    func bothDirectionsKeepTheWholeTarget(viewport: CGRect) throws {
        for upward in [false, true] {
            let target = try #require(ShellRootPanGeometry.startTarget(viewport: viewport, upward: upward))
            #expect(target.size == CGSize(width: 44, height: 44))
            #expect(viewport.contains(target))
            #expect(viewport.contains(CGPoint(x: target.midX, y: target.midY)))
            if upward { #expect(target.maxY == viewport.maxY) } else { #expect(target.minY == viewport.minY) }
        }
    }

    @Test func minimumFullWidthRetainsTheRawOrigin() throws {
        let viewport = CGRect(x: 20.000000000000004, y: 116.00000000000001, width: 44, height: 100)
        for upward in [false, true] {
            let target = try #require(ShellRootPanGeometry.startTarget(viewport: viewport, upward: upward))
            #expect(target.minX == viewport.minX)
            #expect(target.size == CGSize(width: 44, height: 44))
            #expect(viewport.contains(target))
        }
    }

    @Test func invalidViewportFailsClosed() {
        for viewport in [
            CGRect.null, .infinite, .zero,
            CGRect(x: 100, y: 100, width: -100, height: 200),
            CGRect(x: 100, y: 200, width: 100, height: -200),
            CGRect(x: 0, y: 0, width: 43, height: 100),
            CGRect(x: 0, y: 0, width: 100, height: 88),
            CGRect(x: CGFloat.nan, y: 0, width: 100, height: 100),
            CGRect(x: 0, y: CGFloat.infinity, width: 100, height: 100),
        ] {
            for upward in [false, true] {
                #expect(ShellRootPanGeometry.startTarget(viewport: viewport, upward: upward) == nil)
            }
        }
    }
    @Test func capturedNative69BottomOverflowRemainsClipped() throws {
        let correction = try #require(
            ShellRootPanGeometry.verticalCorrection(
                target: CGRect(x: 78, y: 255.66666666666663, width: 718, height: 93.33333333333331),
                in: CGRect(x: 0, y: 212, width: 874, height: 126)))
        #expect(correction.upward)
        #expect(correction.overflow == 10.999999999999943)
        let pixels = ShellTextReading.pixelFrame(
            CGRect(x: 78, y: 255.66666666666663, width: 718, height: 93.33333333333331), scale: 3)
        let viewportPixels = ShellTextReading.pixelFrame(CGRect(x: 0, y: 212, width: 874, height: 126), scale: 3)
        #expect(pixels.maxY - viewportPixels.maxY == 33)
    }

    @Test(arguments: [CGFloat(2), CGFloat(3)])
    func capturedPinnedMenuNoiseKeepsItsCompleteRaster(scale: CGFloat) {
        let frame = CGRect(x: 78, y: 212, width: 718, height: 90.66666666666669)
        let viewport = CGRect(x: 0, y: 212.00000000000009, width: 874, height: 125.99999999999991)
        #expect(ShellFrameContainment.contains(frame, in: viewport))
        #expect(ShellRootPanGeometry.contains(frame, in: viewport, scale: scale))
    }

    @Test(arguments: [
        CGRect(x: 78, y: 77.75, width: 718, height: 64),
        CGRect(x: 78, y: 300, width: 718, height: 38.25),
    ])
    func actualQuarterPointClippingIsRejected(frame: CGRect) {
        #expect(!ShellRootPanGeometry.contains(frame, in: CGRect(x: 0, y: 78, width: 874, height: 260), scale: 3))
    }

    @Test func capturedElevenPointOverflowKeepsAllThirtyThreePixelsOutside() {
        let frame = CGRect(x: 78, y: 255.66666666666663, width: 718, height: 93.33333333333331)
        let viewport = CGRect(x: 0, y: 212, width: 874, height: 126)
        #expect(ShellTextReading.pixelFrame(frame, scale: 3).maxY == 1047)
        #expect(ShellTextReading.pixelFrame(viewport, scale: 3).maxY == 1014)
        #expect(!ShellRootPanGeometry.contains(frame, in: viewport, scale: 3))
    }

    @Test func largerPointNoiseIsRejectedEvenWhenTheRasterFits() {
        let frame = CGRect(x: 78, y: 77.999998, width: 718, height: 64)
        let viewport = CGRect(x: 0, y: 78, width: 874, height: 260)
        #expect(ShellTextReading.pixelFrame(viewport, scale: 3).contains(ShellTextReading.pixelFrame(frame, scale: 3)))
        #expect(!ShellRootPanGeometry.contains(frame, in: viewport, scale: 3))
    }

    @Test func onePixelClippingIsRejectedWithinThePointAllowance() {
        let viewport = CGRect(x: 0, y: 78.16666666666667, width: 874, height: 126)
        let frame = CGRect(x: 78, y: 78.16666616666667, width: 718, height: 64)
        #expect(ShellTextReading.pixelFrame(frame, scale: 3).minY == 234)
        #expect(ShellTextReading.pixelFrame(viewport, scale: 3).minY == 235)
        #expect(!ShellRootPanGeometry.contains(frame, in: viewport, scale: 3))
    }

    /// Viewport, revealed control, and pan distance (negative moves upward) logged by native288-final27.2.tp5ohwpp:
    /// catalog Hide amounts, template currency, Russian template account, and the appearance mode picker.
    @Test(
        arguments: [
            (CGRect(x: 0, y: 168, width: 402, height: 706), CGRect(x: 16, y: 151, width: 370, height: 52), 29),
            (
                CGRect(x: 0, y: 168, width: 402, height: 422),
                CGRect(x: 32, y: 561, width: 338, height: 34.33331298828125), -44
            ),
            (
                CGRect(x: 0, y: 189, width: 402, height: 559.6666666666666),
                CGRect(x: 16, y: 163.66666666666663, width: 370, height: 288.6666666666667), 41.33333333333337
            ),
            (
                CGRect(x: 0, y: 168, width: 402, height: 706),
                CGRect(x: 32, y: 165.3333282470703, width: 338, height: 34.33332824707031), 18.666671752929688
            ),
        ] as [(CGRect, CGRect, CGFloat)])
    func capturedRevealStartsClearOfTheControl(viewport: CGRect, control: CGRect, distance: CGFloat) throws {
        let upward = distance < 0
        #expect(ShellRootPanGeometry.startTarget(viewport: viewport, upward: upward)?.intersects(control) == true)
        let target = try #require(
            ShellRootPanGeometry.startTarget(viewport: viewport, upward: upward, blocked: [control], distance: distance)
        )
        #expect(!target.intersects(control))
        #expect(viewport.contains(target))
        #expect(viewport.contains(CGPoint(x: target.midX, y: target.midY + distance)))
        // The one-point scan stops at the first free box, at most one point past the control edge.
        let gap = upward ? control.minY - target.maxY : target.minY - control.maxY
        #expect(gap >= 0 && gap < 1)
    }

    /// The Russian payee rule editor logged by native288-final27.2.7m357kcg: every press at the edge landed on the
    /// account menu button. The free box sits on the "Установить" header band between Add condition and Category.
    @Test func capturedPayeeEditorStartsOnTheFreeHeaderBand() throws {
        let viewport = CGRect(x: 0, y: 132, width: 402, height: 616.6666666666666)
        let blocked = [
            CGRect(x: 32, y: 47.7, width: 301.3, height: 144.7), CGRect(x: 16, y: 207.3, width: 370, height: 155.3),
            CGRect(x: 32, y: 478.7, width: 264.7, height: 144.7), CGRect(x: 16, y: 638.3, width: 370, height: 288.7),
            CGRect(x: 32, y: 653.3, width: 338, height: 258.7), CGRect(x: 369, y: 132, width: 30, height: 592.7),
        ]
        let target = try #require(
            ShellRootPanGeometry.startTarget(viewport: viewport, upward: true, blocked: blocked, distance: -246.7))
        #expect(!blocked.contains { $0.intersects(target) })
        #expect(target.maxY <= 478.7 && target.maxY > 477.7)
        #expect(viewport.contains(CGPoint(x: target.midX, y: target.midY - 246.7)))
    }

    @Test func clearEdgeStartIsKept() throws {
        let viewport = CGRect(x: 0, y: 116, width: 402, height: 675)
        let edge = try #require(ShellRootPanGeometry.startTarget(viewport: viewport, upward: false))
        let indicator = CGRect(x: 369, y: 116, width: 30, height: 675)
        for blocked in [[CGRect(x: 16, y: 600, width: 370, height: 52), indicator], []] {
            #expect(
                ShellRootPanGeometry.startTarget(viewport: viewport, upward: false, blocked: blocked, distance: 40)
                    == edge)
        }
    }

    @Test func coveredViewportFailsClosed() {
        let viewport = CGRect(x: 0, y: 168, width: 402, height: 100)
        for (upward, distance) in [(false, CGFloat(20)), (true, -20)] {
            #expect(
                ShellRootPanGeometry.startTarget(
                    viewport: viewport, upward: upward, blocked: [viewport], distance: distance) == nil)
        }
        let open = CGRect(x: 0, y: 116, width: 402, height: 675)
        for distance in [CGFloat.nan, 0, 700] {
            #expect(
                ShellRootPanGeometry.startTarget(viewport: open, upward: false, blocked: [], distance: distance) == nil)
        }
    }

    /// The largest Russian Settings logged by catalog-reveal-fix-2: every row spans the content width, so the only
    /// free band is the section header near the top, too close for the full 303.2-point drag.
    @Test func capturedLargestSettingsShortensTheDragFromTheHeaderBand() throws {
        let viewport = CGRect(x: 0, y: 116, width: 402, height: 758)
        let blocked = [
            CGRect(x: 16, y: 293.99999999999994, width: 370, height: 155.33333333333331),
            CGRect(x: 16, y: 449.3333333333334, width: 370, height: 217.33333333333331),
            CGRect(x: 16, y: 666.6666666666665, width: 370, height: 93.33333333333337),
            CGRect(x: 16, y: 760, width: 370, height: 93.33333333333337),
            CGRect(x: 16, y: 853.3333333333333, width: 370, height: 217.33333333333326),
            CGRect(x: 369, y: 116.00000000000006, width: 30, height: 696),
        ]
        #expect(
            ShellRootPanGeometry.startTarget(viewport: viewport, upward: true, blocked: blocked, distance: -303.2)
                == nil)
        let start = try #require(
            ShellRootPanGeometry.shortenedStart(viewport: viewport, upward: true, blocked: blocked, distance: -303.2))
        #expect(!blocked.contains { $0.intersects(start.target) })
        #expect(start.target.maxY <= 294 && start.target.maxY >= 293)
        #expect(start.distance < -44 && start.distance > -303.2)
        #expect(viewport.contains(start.target.offsetBy(dx: 0, dy: start.distance)))
    }

    @Test func shortenedStartKeepsDirectionAndFailsClosed() throws {
        let viewport = CGRect(x: 0, y: 116, width: 402, height: 675)
        let row = CGRect(x: 16, y: 300, width: 370, height: 491)
        let down = try #require(
            ShellRootPanGeometry.shortenedStart(viewport: viewport, upward: false, blocked: [row], distance: 700))
        #expect(down.target.minY == viewport.minY && down.distance > 44 && down.distance < 700)
        #expect(viewport.contains(down.target.offsetBy(dx: 0, dy: down.distance)))
        let thin = CGRect(x: 16, y: 116 + 60, width: 370, height: 615)
        for blocked in [thin, viewport] {
            #expect(
                ShellRootPanGeometry.shortenedStart(
                    viewport: viewport, upward: true, blocked: [blocked], distance: -300) == nil)
        }
        for distance in [CGFloat.nan, 0, .infinity] {
            #expect(
                ShellRootPanGeometry.shortenedStart(
                    viewport: viewport, upward: false, blocked: [], distance: distance) == nil)
        }
    }

    @Test(arguments: [CGFloat(0), -1, .nan, .infinity])
    func invalidCaptureScaleFailsClosed(scale: CGFloat) {
        #expect(
            !ShellRootPanGeometry.contains(
                CGRect(x: 78, y: 78, width: 718, height: 64),
                in: CGRect(x: 0, y: 78, width: 874, height: 260), scale: scale))
    }

}
