import CoreGraphics

/// Test-only whole-target geometry for one existing native root scroll movement.
enum ShellRootPanGeometry {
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
}
