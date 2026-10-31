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

    /// The start target for a pan that reveals `avoiding`. A press that starts on a switch, menu, or picker moves
    /// that control instead of the list, so the edge target is used only when it is clear of the control; otherwise
    /// the start sits just past the control, away from the pan direction. The pan end stays inside the viewport.
    static func startTarget(viewport: CGRect, upward: Bool, avoiding: CGRect, distance: CGFloat) -> CGRect? {
        // shortcut: the clear start can still land on a neighbouring control; pick an empty region if a test needs one.
        guard distance.isFinite, let edge = startTarget(viewport: viewport, upward: upward) else { return nil }
        func usable(_ target: CGRect) -> Bool {
            viewport.contains(target) && !target.intersects(avoiding)
                && viewport.contains(CGPoint(x: target.midX, y: target.midY + distance))
        }
        if usable(edge) { return edge }
        let clear = CGRect(x: edge.minX, y: upward ? avoiding.minY - 44 : avoiding.maxY, width: 44, height: 44)
        return usable(clear) ? clear : nil
    }
}
