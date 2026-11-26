import CoreGraphics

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
