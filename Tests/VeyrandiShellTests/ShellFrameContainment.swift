import CoreGraphics

/// Test-only comparison of native frame coordinates. Gesture coordinates stay unchanged.
enum ShellFrameContainment {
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
        edge < boundary && boundary - edge <= 0.000001 ? boundary : edge
    }

    private static func sharedUpperEdge(_ edge: CGFloat, _ boundary: CGFloat) -> CGFloat {
        edge > boundary && edge - boundary <= 0.000001 ? boundary : edge
    }

    private static func valid(_ frame: CGRect) -> Bool {
        !frame.isNull && !frame.isInfinite && frame.size.width > 0 && frame.size.height > 0
            && frame.minX.isFinite && frame.minY.isFinite && frame.maxX.isFinite && frame.maxY.isFinite
    }
}
