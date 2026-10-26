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
    func coordinatesBeyondTheImmediateNeighborRequireMovement(target: CGRect, viewport: CGRect) throws {
        #expect(!ShellFrameContainment.contains(target, in: viewport))
        let correction = try #require(ShellRootPanGeometry.verticalCorrection(target: target, in: viewport))
        #expect(!correction.upward)
        #expect(correction.overflow > 0)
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
}
