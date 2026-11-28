import CoreGraphics

enum ShellMenuGeometry {
    static func outsideTarget(
        window: CGRect, navigation: CGRect, popup: CGRect, avoiding controls: [CGRect] = []
    ) -> CGRect? {
        guard valid(window), valid(navigation), valid(popup), window.contains(navigation),
            (window.width * window.height).isFinite
        else { return nil }
        let surface = CGRect(
            x: window.minX, y: navigation.minY, width: window.width, height: window.maxY - navigation.minY)
        let covered = popup.intersection(surface)
        guard valid(surface), valid(covered) else { return nil }
        let bands = [
            CGRect(x: surface.minX, y: surface.minY, width: covered.minX - surface.minX, height: surface.height),
            CGRect(x: covered.maxX, y: surface.minY, width: surface.maxX - covered.maxX, height: surface.height),
            CGRect(x: surface.minX, y: surface.minY, width: surface.width, height: covered.minY - surface.minY),
            CGRect(x: surface.minX, y: covered.maxY, width: surface.width, height: surface.maxY - covered.maxY),
        ].filter(valid)
        let complete = bands.filter { $0.width >= 44 && $0.height >= 44 }
        let narrow = bands.filter { $0.width > 2 && $0.height > 2 }
        guard let chosen = largest(complete.isEmpty ? narrow : complete) else { return nil }
        let width = min(44, chosen.width - (complete.isEmpty ? 2 : 0))
        let height = min(44, chosen.height - (complete.isEmpty ? 2 : 0))
        let target = CGRect(x: chosen.midX - width / 2, y: chosen.midY - height / 2, width: width, height: height)
        let overlap = target.intersection(popup)
        guard surface.contains(target), overlap.isNull || overlap.width == 0 || overlap.height == 0 else { return nil }
        let blocked = controls.filter(valid) + [popup]
        guard blocked.contains(where: { overlaps(target, $0) }) else { return target }
        return clearTarget(in: complete.isEmpty ? narrow : complete, size: target.size, avoiding: blocked)
    }

    private static func clearTarget(in bands: [CGRect], size: CGSize, avoiding blocked: [CGRect]) -> CGRect? {
        for side in [size.width, 22, 10] where side <= size.width {
            let square = CGSize(width: side, height: min(side, size.height))
            if let target = clearSquare(in: bands, size: square, avoiding: blocked) { return target }
        }
        return nil
    }

    private static func clearSquare(in bands: [CGRect], size: CGSize, avoiding blocked: [CGRect]) -> CGRect? {
        let step: CGFloat = 4
        for band in bands.sorted(by: { $0.width * $0.height > $1.width * $1.height }) {
            var best: (rect: CGRect, distance: CGFloat)?
            var top = band.minY
            while top + size.height <= band.maxY {
                var left = band.minX
                while left + size.width <= band.maxX {
                    let rect = CGRect(origin: CGPoint(x: left, y: top), size: size)
                    if !blocked.contains(where: { overlaps(rect, $0) }) {
                        let distance = hypot(rect.midX - band.midX, rect.midY - band.midY)
                        if best.map({ distance < $0.distance }) ?? true { best = (rect, distance) }
                    }
                    left += step
                }
                top += step
            }
            if let best { return best.rect }
        }
        return nil
    }

    private static func overlaps(_ first: CGRect, _ second: CGRect) -> Bool {
        let overlap = first.intersection(second)
        return !overlap.isNull && overlap.width > 0 && overlap.height > 0
    }

    private static func largest(_ bands: [CGRect]) -> CGRect? {
        bands.reduce(nil) { chosen, band in
            guard let chosen, chosen.width * chosen.height >= band.width * band.height else { return band }
            return chosen
        }
    }

    private static func valid(_ frame: CGRect) -> Bool {
        frame.origin.x.isFinite && frame.origin.y.isFinite && frame.size.width.isFinite && frame.size.height.isFinite
            && frame.minX.isFinite && frame.minY.isFinite && frame.maxX.isFinite && frame.maxY.isFinite
            && frame.size.width > 0 && frame.size.height > 0 && !frame.isNull && !frame.isInfinite
    }
}
