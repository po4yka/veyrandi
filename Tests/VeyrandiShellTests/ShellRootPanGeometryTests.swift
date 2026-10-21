import CoreGraphics
import Testing

struct ShellRootPanGeometryTests {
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
