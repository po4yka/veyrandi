import CoreGraphics

/// Test-only whole-target geometry for one existing native root scroll movement.
enum ShellRootPanGeometry {
    static func contains(_ frame: CGRect, in viewport: CGRect, scale: CGFloat) -> Bool {
        guard scale.isFinite, scale > 0, ShellFrameContainment.contains(frame, in: viewport) else { return false }
        return ShellTextReading.pixelFrame(viewport, scale: scale).contains(
            ShellTextReading.pixelFrame(frame, scale: scale))
    }

    static func verticalCorrection(target: CGRect, in viewport: CGRect) -> (upward: Bool, overflow: CGFloat)? {
        guard let compared = ShellFrameContainment.comparisonFrame(target, in: viewport),
            compared.minX >= viewport.minX, compared.maxX <= viewport.maxX
        else { return nil }
        if compared.minY < viewport.minY { return (false, viewport.minY - compared.minY) }
        if compared.maxY > viewport.maxY { return (true, compared.maxY - viewport.maxY) }
        return nil
    }

    static func startTarget(viewport: CGRect, upward: Bool) -> CGRect? {
        guard viewport.origin.x.isFinite, viewport.origin.y.isFinite,
            viewport.size.width.isFinite, viewport.size.height.isFinite,
            viewport.maxX.isFinite, viewport.maxY.isFinite,
            viewport.size.width >= 44, viewport.size.height > 88,
            !viewport.isNull, !viewport.isInfinite
        else { return nil }
        let target = CGRect(
            x: viewport.minX + (viewport.size.width - 44) / 2,
            y: upward ? viewport.maxY - 44 : viewport.minY, width: 44, height: 44)
        guard viewport.contains(target) else { return nil }
        return target
    }

    /// The start target for a pan that must not begin on an interactive element. A press that starts on a button,
    /// switch, menu, or picker moves that control instead of the list, so the scan starts at the drag-side edge, moves
    /// one point at a time across the viewport, and returns the first 44-point box that no `blocked` frame covers and
    /// whose pan end stays inside the viewport. `nil` means that no such box exists.
    static func startTarget(viewport: CGRect, upward: Bool, blocked: [CGRect], distance: CGFloat) -> CGRect? {
        guard distance.isFinite, distance != 0, let edge = startTarget(viewport: viewport, upward: upward) else {
            return nil
        }
        var target = edge
        while viewport.contains(target) {
            let free = !blocked.contains { $0.intersects(target) }
            if free && viewport.contains(CGPoint(x: target.midX, y: target.midY + distance)) { return target }
            target.origin.y += upward ? -1 : 1
        }
        return nil
    }

    /// When no free box allows the full pan, as with the full-width rows at the largest text size, the first free box
    /// from the same edge with the pan shortened so the moved box stays inside the viewport. The shortened pan keeps
    /// its direction and moves at least 44 points; otherwise `nil`.
    static func shortenedStart(
        viewport: CGRect, upward: Bool, blocked: [CGRect], distance: CGFloat
    ) -> (target: CGRect, distance: CGFloat)? {
        guard distance.isFinite, distance != 0, let edge = startTarget(viewport: viewport, upward: upward) else {
            return nil
        }
        var target = edge
        while viewport.contains(target) {
            if !blocked.contains(where: { $0.intersects(target) }) {
                let room = distance < 0 ? viewport.minY - target.minY : viewport.maxY - target.maxY
                let shortened = distance < 0 ? max(distance, room) : min(distance, room)
                if abs(shortened) >= 44 { return (target, shortened) }
            }
            target.origin.y += upward ? -1 : 1
        }
        return nil
    }
}
