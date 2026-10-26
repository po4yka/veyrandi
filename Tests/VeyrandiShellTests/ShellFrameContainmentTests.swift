import CoreGraphics
import Testing

@Suite("Native frame containment")
struct ShellFrameContainmentTests {
    private enum Edge: CaseIterable {
        case left, right, top, bottom

        var boundary: CGFloat {
            switch self {
            case .left: 32
            case .right: 160
            case .top: 64
            case .bottom: 320
            }
        }

        var outwardNeighbor: CGFloat {
            switch self {
            case .left, .top: boundary.nextDown
            case .right, .bottom: boundary.nextUp
            }
        }

        func frame(at coordinate: CGFloat) -> CGRect {
            switch self {
            case .left: CGRect(x: coordinate, y: 80, width: 64, height: 128)
            case .right: CGRect(x: 96, y: 80, width: coordinate - 96, height: 128)
            case .top: CGRect(x: 48, y: coordinate, width: 64, height: 128)
            case .bottom: CGRect(x: 48, y: 192, width: 64, height: coordinate - 192)
            }
        }
    }

    private let viewport = CGRect(x: 32, y: 64, width: 128, height: 256)

    @Test("The actual complete header shares the immediately adjacent viewport boundary")
    func observedHeaderBoundary() {
        let header = CGRect(x: 16, y: 323, width: 370, height: 90.66666666666669)
        let viewport = CGRect(x: 0, y: 323.00000000000006, width: 402, height: 467.99999999999994)
        #expect(viewport.minY == CGFloat(323).nextUp)
        #expect(!viewport.contains(header))
        #expect(ShellFrameContainment.contains(header, in: viewport))
        #expect(ShellFrameContainment.comparisonFrame(header, in: viewport)?.minY == viewport.minY)
    }

    @Test("The retained native259 shared edge is complete despite accumulated roundoff")
    func observedRestoredHeaderBoundary() {
        let header = CGRect(x: 16, y: 189, width: 370, height: 90.66666666666669)
        let viewport = CGRect(x: 0, y: 189.0000000000003, width: 402, height: 601.9999999999997)
        #expect(!viewport.contains(header))
        #expect(ShellFrameContainment.contains(header, in: viewport))
        #expect(ShellFrameContainment.comparisonFrame(header, in: viewport)?.minY == viewport.minY)
    }

    @Test("Exact boundaries and interior frames remain contained")
    func exactBoundaries() {
        #expect(ShellFrameContainment.contains(viewport, in: viewport))
        #expect(ShellFrameContainment.contains(CGRect(x: 48, y: 80, width: 64, height: 128), in: viewport))
        for edge in Edge.allCases {
            #expect(ShellFrameContainment.contains(edge.frame(at: edge.boundary), in: viewport))
        }
    }

    @Test("The immediate representable neighbor is a shared edge")
    func adjacentBoundaries() {
        for edge in Edge.allCases {
            let frame = edge.frame(at: edge.outwardNeighbor)
            #expect(!viewport.contains(frame))
            #expect(ShellFrameContainment.contains(frame, in: viewport))
        }
    }

    @Test("Shared edges inside the approved limit remain contained on every edge")
    func approvedRoundoff() {
        for edge in Edge.allCases {
            let coordinate = edge.boundary + (edge == .left || edge == .top ? -0.0000005 : 0.0000005)
            #expect(ShellFrameContainment.contains(edge.frame(at: coordinate), in: viewport))
        }
    }

    @Test("Coordinates beyond the approved limit remain clipping on every edge")
    func beyondApprovedRoundoff() {
        for edge in Edge.allCases {
            let coordinate = edge.boundary + (edge == .left || edge == .top ? -0.000002 : 0.000002)
            #expect(!ShellFrameContainment.contains(edge.frame(at: coordinate), in: viewport))
        }
    }

    @Test(
        "Subpixel and one physical pixel clipping remain rejected on every edge",
        arguments: [CGFloat(0.01), CGFloat(1.0 / 3.0)])
    func physicalClipping(distance: CGFloat) {
        for edge in Edge.allCases {
            let coordinate = edge.boundary + (edge == .left || edge == .top ? -distance : distance)
            #expect(!ShellFrameContainment.contains(edge.frame(at: coordinate), in: viewport))
        }
    }

    @Test("Invalid target or viewport geometry cannot pass containment")
    func invalidFrames() {
        let invalid: [CGRect] = [
            .null, .infinite, .zero,
            CGRect(x: 32, y: 64, width: 0, height: 10),
            CGRect(x: 32, y: 64, width: 10, height: 0),
            CGRect(x: 32, y: 64, width: -1, height: 10),
            CGRect(x: 32, y: 64, width: 10, height: -1),
            CGRect(x: CGFloat.nan, y: 64, width: 10, height: 10),
            CGRect(x: 32, y: CGFloat.nan, width: 10, height: 10),
            CGRect(x: 32, y: 64, width: CGFloat.infinity, height: 10),
            CGRect(x: 32, y: 64, width: 10, height: CGFloat.infinity),
        ]
        for frame in invalid {
            #expect(!ShellFrameContainment.contains(frame, in: viewport))
            #expect(!ShellFrameContainment.contains(viewport, in: frame))
        }
    }
}
