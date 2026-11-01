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
            #expect(!ShellFrameContainment.equivalentFrame(frame, viewport))
            #expect(!ShellFrameContainment.equivalentFrame(viewport, frame))
            #expect(!ShellFrameContainment.equivalentFrame(frame, frame))
        }
    }
    @Test("The observed Investment Form shares the immediately adjacent Window bottom")
    func observedInvestmentWindowBoundary() {
        let window = CGRect(x: 0, y: 0, width: 402, height: 874)
        let form = CGRect(x: 0, y: 62, width: 402, height: 812.0000000000001)
        #expect(form.maxY == CGFloat(874).nextUp)
        #expect(!window.contains(form))
        #expect(ShellFrameContainment.contains(form, in: window))
        for bottom in [CGFloat(874.000002), CGFloat(874.01), CGFloat(874) + 1.0 / 3.0] {
            let overflow = CGRect(x: 0, y: 62, width: 402, height: bottom - 62)
            #expect(!ShellFrameContainment.contains(overflow, in: window))
        }
    }

    @Test("Captured Review hosts compare through their actual Window within the approved component bound")
    func observedInvestmentHostWindowComparison() throws {
        let window = CGRect(x: 0, y: 0, width: 402, height: 874)
        let above = CGRect(x: 0, y: 62, width: 402, height: CGFloat(812).nextUp)
        let below = CGRect(x: 0, y: 62, width: 402, height: CGFloat(812).nextDown)
        #expect(above.maxY == window.maxY.nextUp)
        #expect(below.maxY == window.maxY.nextDown)
        #expect(ShellFrameContainment.equivalentFrame(above, below))
        #expect(ShellFrameContainment.equivalentFrame(below, above))
        let normalizedAbove = try #require(ShellFrameContainment.comparisonFrame(above, in: window))
        let normalizedBelow = try #require(ShellFrameContainment.comparisonFrame(below, in: window))
        #expect(window.contains(normalizedAbove))
        #expect(window.contains(normalizedBelow))
        #expect(ShellFrameContainment.equivalentFrame(normalizedAbove, normalizedBelow))
        #expect(ShellFrameContainment.equivalentFrame(normalizedBelow, normalizedAbove))
        for bottom in [
            window.maxY + 0.000002, window.maxY - 0.000002,
            window.maxY + 0.01, window.maxY - 0.01,
            window.maxY + 1.0 / 3.0, window.maxY - 1.0 / 3.0,
        ] {
            let changed = CGRect(x: 0, y: 62, width: 402, height: bottom - 62)
            let normalized = try #require(ShellFrameContainment.comparisonFrame(changed, in: window))
            if bottom > window.maxY { #expect(!window.contains(normalized)) }
            #expect(!ShellFrameContainment.equivalentFrame(normalizedAbove, normalized))
            #expect(!ShellFrameContainment.equivalentFrame(normalized, normalizedAbove))
        }
    }

    @Test("The observed Goal cell cancellation preserves its adjacent bottom edge")
    func observedGoalShapeBoundary() {
        let before = CGRect(x: 16, y: 260.33333333333337, width: 370, height: 93.99999999999994)
        let sameShape = CGRect(x: 16, y: before.minY, width: 370, height: 94)
        #expect(before.size != sameShape.size)
        #expect(before.maxY.nextUp == sameShape.maxY)
        #expect(ShellFrameContainment.equivalentFrame(before, sameShape))
        #expect(ShellFrameContainment.equivalentFrame(sameShape, before))
        for bottom in [before.maxY + 0.000002, before.maxY + 0.01, before.maxY + 1.0 / 3.0] {
            let changed = CGRect(x: before.minX, y: before.minY, width: before.width, height: bottom - before.minY)
            #expect(!ShellFrameContainment.equivalentFrame(before, changed))
            #expect(!ShellFrameContainment.equivalentFrame(changed, before))
        }
        let movedX = CGRect(x: 16.01, y: before.minY, width: 370, height: 94)
        #expect(!ShellFrameContainment.equivalentFrame(before, movedX))
    }

    @Test("Frame equivalence is symmetric within the approved component bound")
    func equivalentSharedEdges() {
        #expect(ShellFrameContainment.equivalentFrame(viewport, viewport))
        for edge in Edge.allCases {
            let original = edge.frame(at: edge.boundary)
            let neighbor = edge.frame(at: edge.outwardNeighbor)
            #expect(ShellFrameContainment.equivalentFrame(original, neighbor))
            #expect(ShellFrameContainment.equivalentFrame(neighbor, original))
            let second =
                edge == .left || edge == .top ? edge.outwardNeighbor.nextDown : edge.outwardNeighbor.nextUp
            let changed = edge.frame(at: second)
            #expect(ShellFrameContainment.equivalentFrame(original, changed))
            #expect(ShellFrameContainment.equivalentFrame(changed, original))
        }
    }

    @Test("Physical edge changes cannot pass frame equivalence", arguments: [CGFloat(0.01), CGFloat(1.0 / 3.0)])
    func inequivalentPhysicalEdges(distance: CGFloat) {
        for edge in Edge.allCases {
            let original = edge.frame(at: edge.boundary)
            let changed = edge.frame(at: edge.boundary + (edge == .left || edge == .top ? -distance : distance))
            #expect(!ShellFrameContainment.equivalentFrame(original, changed))
            #expect(!ShellFrameContainment.equivalentFrame(changed, original))
        }
    }

    @Test("Multiple representable neighbors remain within the approved roundoff bound")
    func multipleNeighborRoundoff() {
        for edge in Edge.allCases {
            let first = edge.outwardNeighbor
            let second = edge == .left || edge == .top ? first.nextDown : first.nextUp
            #expect(ShellFrameContainment.contains(edge.frame(at: second), in: viewport))
        }
    }

    @Test("Native277 binds the same owner despite width roundoff")
    func observedPopupOwnerWidth() {
        let observed = CGRect(x: 129.33333333333334, y: 62, width: 250.00000000000003, height: 874)
        let candidate = CGRect(x: 129.33333333333334, y: 62, width: 249.99999999999997, height: 874)
        #expect(observed != candidate)
        #expect(ShellFrameContainment.equivalentFrame(observed, candidate))
        #expect(ShellFrameContainment.equivalentFrame(candidate, observed))
    }

    @Test("Every raw frame component retains the approved bound")
    func rawComponentBounds() {
        let original = CGRect(x: 0, y: 0, width: 1, height: 1)
        for component in 0..<4 {
            for (difference, expected) in [
                (CGFloat(0.0000005), true), (CGFloat(0.000002), false), (CGFloat(0.01), false),
            ] {
                var values: [CGFloat] = [0, 0, 1, 1]
                values[component] += difference
                let changed = CGRect(x: values[0], y: values[1], width: values[2], height: values[3])
                #expect(ShellFrameContainment.equivalentFrame(original, changed) == expected)
                #expect(ShellFrameContainment.equivalentFrame(changed, original) == expected)
            }
        }
        let limit: CGFloat = 0.000001
        for offset in [limit, -limit] {
            #expect(ShellFrameContainment.equivalentFrame(original, CGRect(x: offset, y: 0, width: 1, height: 1)))
        }
        for offset in [limit.nextUp, (-limit).nextDown] {
            #expect(!ShellFrameContainment.equivalentFrame(original, CGRect(x: offset, y: 0, width: 1, height: 1)))
        }
        let cancelling = CGRect(x: limit, y: 0, width: 1 - 0.000002, height: 1)
        #expect(!ShellFrameContainment.equivalentFrame(original, cancelling))
    }

    /// The captured inline Select All height in native288-final27.2.7m357kcg.
    @Test func capturedMinimumLengthAllowsOnlyRoundoff() {
        #expect(ShellFrameContainment.meetsMinimum(43.99999999999994, 44))
        #expect(ShellFrameContainment.meetsMinimum(44, 44))
        #expect(ShellFrameContainment.meetsMinimum(44 - 0.000001, 44))
        #expect(!ShellFrameContainment.meetsMinimum(44 - 0.000002, 44))
        #expect(!ShellFrameContainment.meetsMinimum(43.75, 44))
        #expect(!ShellFrameContainment.meetsMinimum(.nan, 44))
    }

    @Test("The same expanded Select All row keeps its size across one popup pan despite roundoff")
    func observedPopupPanActionSize() {
        // Captured run3 Trip frames: 125.99999999999994 before the pan, 126.0 after it.
        let before = CGSize(width: 370, height: 125.99999999999994)
        let after = CGSize(width: 370, height: 126)
        #expect(before != after)
        #expect(ShellFrameContainment.equivalentSize(before, after))
        #expect(ShellFrameContainment.equivalentSize(after, before))
        for height in [CGFloat(126.000002), CGFloat(125.999998), CGFloat(127)] {
            #expect(!ShellFrameContainment.equivalentSize(after, CGSize(width: 370, height: height)))
        }
        let invalidSizes = [
            CGSize(width: 370, height: CGFloat.nan), CGSize(width: 0, height: 126), CGSize(width: 370, height: -126),
        ]
        for invalid in invalidSizes {
            #expect(!ShellFrameContainment.equivalentSize(invalid, after))
            #expect(!ShellFrameContainment.equivalentSize(invalid, invalid))
        }
    }
}
