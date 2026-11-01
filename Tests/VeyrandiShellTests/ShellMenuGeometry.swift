import CoreGraphics

/// Test-only geometry for one native menu cancellation; the caller establishes the actual popup owner.
enum ShellMenuGeometry {
    static func outsideTarget(window: CGRect, popup: CGRect) -> CGRect? {
        guard valid(window), valid(popup), (window.width * window.height).isFinite else {
            return nil
        }
        let covered = popup.intersection(window)
        guard valid(covered) else { return nil }
        let bands = [
            CGRect(x: window.minX, y: window.minY, width: covered.minX - window.minX, height: window.height),
            CGRect(x: covered.maxX, y: window.minY, width: window.maxX - covered.maxX, height: window.height),
            CGRect(x: window.minX, y: window.minY, width: window.width, height: covered.minY - window.minY),
            CGRect(x: window.minX, y: covered.maxY, width: window.width, height: window.maxY - covered.maxY),
        ]
        var chosen: CGRect?
        for band in bands where valid(band) && band.width >= 44 && band.height >= 44 {
            if chosen == nil || band.width * band.height > (chosen?.width ?? 0) * (chosen?.height ?? 0) {
                chosen = band
            }
        }
        guard let chosen else { return nil }
        let target = CGRect(x: chosen.midX - 22, y: chosen.midY - 22, width: 44, height: 44)
        let overlap = target.intersection(popup)
        guard window.contains(target), overlap.isNull || overlap.width == 0 || overlap.height == 0 else { return nil }
        return target
    }

    private static func valid(_ frame: CGRect) -> Bool {
        frame.origin.x.isFinite && frame.origin.y.isFinite && frame.size.width.isFinite && frame.size.height.isFinite
            && frame.minX.isFinite && frame.minY.isFinite && frame.maxX.isFinite && frame.maxY.isFinite
            && frame.size.width > 0 && frame.size.height > 0 && !frame.isNull && !frame.isInfinite
    }
}
