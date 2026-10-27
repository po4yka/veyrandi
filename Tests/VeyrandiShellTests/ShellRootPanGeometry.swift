import CoreGraphics

/// Test-only whole-target geometry for one existing native root scroll movement.
enum ShellRootPanGeometry {
    static func contains(_ frame: CGRect, in viewport: CGRect, scale: CGFloat) -> Bool {
        // Reuse finite-frame validation, then compare raw points and the complete raster.
        guard scale.isFinite, scale > 0,
            ShellFrameContainment.comparisonFrame(frame, in: viewport) != nil
        else { return false }
        let noiseLimit: CGFloat = 0.000001
        let overflows = [
            viewport.minX - frame.minX, viewport.minY - frame.minY,
            frame.maxX - viewport.maxX, frame.maxY - viewport.maxY,
        ]
        return overflows.allSatisfy { $0 <= noiseLimit }
            && ShellTextReading.pixelFrame(viewport, scale: scale).contains(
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
}
