import CoreGraphics

/// Test-only comparison of native frame coordinates. Gesture coordinates stay unchanged.
enum ShellFrameContainment {
    /// Same native edges in both directions, under the existing immediate-neighbor policy.
    static func equivalentFrame(_ frame: CGRect, _ other: CGRect) -> Bool {
        contains(frame, in: other) && contains(other, in: frame)
    }

    static func contains(_ frame: CGRect, in viewport: CGRect) -> Bool {
        guard let frame = comparisonFrame(frame, in: viewport) else { return false }
        return viewport.contains(frame)
    }

    /// Coalesces only immediately adjacent shared edges for containment and scroll direction.
    static func comparisonFrame(_ frame: CGRect, in viewport: CGRect) -> CGRect? {
        guard valid(frame), valid(viewport) else { return nil }
        let left = frame.minX == viewport.minX.nextDown ? viewport.minX : frame.minX
        let top = frame.minY == viewport.minY.nextDown ? viewport.minY : frame.minY
        let right = frame.maxX == viewport.maxX.nextUp ? viewport.maxX : frame.maxX
        let bottom = frame.maxY == viewport.maxY.nextUp ? viewport.maxY : frame.maxY
        guard left != frame.minX || top != frame.minY || right != frame.maxX || bottom != frame.maxY else {
            return frame
        }
        let compared = CGRect(x: left, y: top, width: right - left, height: bottom - top)
        return valid(compared) ? compared : nil
    }

    private static func valid(_ frame: CGRect) -> Bool {
        !frame.isNull && !frame.isInfinite && frame.size.width > 0 && frame.size.height > 0
            && frame.minX.isFinite && frame.minY.isFinite && frame.maxX.isFinite && frame.maxY.isFinite
    }
}
