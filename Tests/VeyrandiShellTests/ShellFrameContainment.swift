import CoreGraphics

/// Test-only comparison of native frame coordinates. Gesture coordinates stay unchanged.
enum ShellFrameContainment {
    private static let maximumDifference: CGFloat = 0.000001

    /// Compare all four raw components of the same observed native frame.
    static func equivalentFrame(_ frame: CGRect, _ other: CGRect) -> Bool {
        guard valid(frame), valid(other) else { return false }
        return abs(frame.origin.x - other.origin.x) <= maximumDifference
            && abs(frame.origin.y - other.origin.y) <= maximumDifference
            && abs(frame.size.width - other.size.width) <= maximumDifference
            && abs(frame.size.height - other.size.height) <= maximumDifference
    }

    /// Compare the raw size of the same observed native frame, so 125.99999999999994 matches 126.
    static func equivalentSize(_ size: CGSize, _ other: CGSize) -> Bool {
        equivalentFrame(CGRect(origin: .zero, size: size), CGRect(origin: .zero, size: other))
    }

    /// A native length meets a minimum within the same roundoff allowance, so 43.99999999999994 meets 44.
    static func meetsMinimum(_ length: CGFloat, _ minimum: CGFloat) -> Bool {
        length.isFinite && minimum.isFinite && length >= minimum - maximumDifference
    }

    static func contains(_ frame: CGRect, in viewport: CGRect) -> Bool {
        guard let frame = comparisonFrame(frame, in: viewport) else { return false }
        return viewport.contains(frame)
    }

    /// Coalesces native coordinate roundoff at shared edges for containment and scroll direction.
    static func comparisonFrame(_ frame: CGRect, in viewport: CGRect) -> CGRect? {
        guard valid(frame), valid(viewport) else { return nil }
        let left = sharedLowerEdge(frame.minX, viewport.minX)
        let top = sharedLowerEdge(frame.minY, viewport.minY)
        let right = sharedUpperEdge(frame.maxX, viewport.maxX)
        let bottom = sharedUpperEdge(frame.maxY, viewport.maxY)
        guard left != frame.minX || top != frame.minY || right != frame.maxX || bottom != frame.maxY else {
            return frame
        }
        let compared = CGRect(x: left, y: top, width: right - left, height: bottom - top)
        return valid(compared) ? compared : nil
    }

    private static func sharedLowerEdge(_ edge: CGFloat, _ boundary: CGFloat) -> CGFloat {
        edge < boundary && boundary - edge <= maximumDifference ? boundary : edge
    }

    private static func sharedUpperEdge(_ edge: CGFloat, _ boundary: CGFloat) -> CGFloat {
        edge > boundary && edge - boundary <= maximumDifference ? boundary : edge
    }

    private static func valid(_ frame: CGRect) -> Bool {
        !frame.isNull && !frame.isInfinite && frame.size.width > 0 && frame.size.height > 0
            && frame.minX.isFinite && frame.minY.isFinite && frame.maxX.isFinite && frame.maxY.isFinite
    }
}
