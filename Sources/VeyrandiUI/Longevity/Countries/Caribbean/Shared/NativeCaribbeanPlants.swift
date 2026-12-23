#if os(iOS)
    import SwiftUI

    extension NativeCaribbeanPen {
        func frond(_ color: Color, from root: CGPoint, to tip: CGPoint, lift: Double, width: Double) {
            let steps = 8, side = tip.x < root.x ? -1.0 : 1.0
            func spot(_ part: Double) -> CGPoint {
                let rest = 1 - part, bend = 2 * rest * part
                let middle = CGPoint(x: (root.x + tip.x) / 2, y: (root.y + tip.y) / 2 - lift)
                return CGPoint(
                    x: rest * rest * root.x + bend * middle.x + part * part * tip.x,
                    y: rest * rest * root.y + bend * middle.y + part * part * tip.y)
            }
            var leaf = Path()
            leaf.move(to: root)
            for step in 1...steps { leaf.addLine(to: spot(Double(step) / Double(steps))) }
            for step in (1..<steps).reversed() {
                let part = Double(step) / Double(steps)
                let drop = width * sin(part * 2.5 + 0.3)
                let vein = spot(part), notch = spot(part - 0.5 / Double(steps))
                leaf.addLine(to: CGPoint(x: vein.x + side * drop * 0.4, y: vein.y + drop))
                leaf.addLine(to: CGPoint(x: notch.x, y: notch.y + drop * 0.34))
            }
            leaf.closeSubpath()
            fill(color, leaf)
        }

        func crown(_ across: Double, _ level: Double, reach: Double) {
            let root = CGPoint(x: across, y: level)
            for (side, drop, lift) in [(-0.86, 0.62, 0.34), (0.86, 0.62, 0.34), (-0.42, 0.86, 0.2), (0.42, 0.86, 0.2)] {
                frond(
                    ink.caribbeanShade, from: root, to: CGPoint(x: across + side * reach, y: level + drop * reach),
                    lift: lift * reach, width: reach * 0.26)
            }
            for (side, drop, lift) in [
                (-1.04, 0.22, 0.46), (1.04, 0.22, 0.46), (-0.66, -0.32, 0.3), (0.66, -0.32, 0.3),
            ] {
                frond(
                    ink.leaf, from: root, to: CGPoint(x: across + side * reach, y: level + drop * reach),
                    lift: lift * reach, width: reach * 0.27)
            }
            frond(
                ink.caribbeanLeaf, from: root, to: CGPoint(x: across + reach * 0.16, y: level - reach * 0.72),
                lift: reach * 0.06, width: reach * 0.16)
        }

        func coconut(_ across: Double, base: Double, height: Double, lean: Double) {
            let top = base - height
            let width = max(height * 0.036, 1.2)
            func trunk(_ part: Double) -> (Double, Double) { (across + lean * part * part, base - height * part) }
            let parts = stride(from: 0.0, through: 1.0, by: 0.125).map { trunk($0) }
            let left = parts.enumerated().map { ($1.0 - width * (1.35 - Double($0) * 0.08), $1.1) }
            let right = parts.enumerated().map { ($1.0 + width * (1.35 - Double($0) * 0.08), $1.1) }
            shape(ink.ridge, left + right.reversed())
            for part in stride(from: 0.12, to: 0.95, by: 0.14) {
                let place = trunk(part)
                box(ink.slope, place.0 - width * 0.9, place.1, width * 1.7, 0.8)
            }
            crown(across + lean, top, reach: max(height * 0.36, 13))
            for (side, drop) in [(-1.5, 1.8), (1.4, 2.0), (0.0, 2.8)] {
                oval(ink.roof, across + lean + side, top + drop, 2.6, 2.8)
            }
        }

        func foliage(_ across: Double, _ base: Double, _ width: Double, _ height: Double) {
            canopy(
                CGRect(x: across - width / 2, y: base - height, width: width, height: height),
                dark: ink.caribbeanShade, body: ink.leaf, light: ink.caribbeanLeaf)
        }

        func canopy(_ frame: CGRect, dark: Color, body: Color, light: Color) {
            let across = frame.midX, base = frame.maxY, width = frame.width, height = frame.height
            let lobes = [
                (-0.33, 0.34, 0.42), (0.33, 0.34, 0.42), (-0.17, 0.66, 0.44), (0.17, 0.7, 0.42), (0.0, 0.4, 0.62),
            ]
            for (side, rise, size) in lobes {
                oval(dark, across + side * width, base - rise * height, size * width, size * height * 1.3)
            }
            bar(dark, across - width * 0.44, base - height * 0.4, width * 0.88, height * 0.42)
            for (side, rise, size) in lobes {
                oval(
                    body, across + (side - 0.03) * width, base - (rise + 0.08) * height, size * width * 0.8,
                    size * height * 0.94)
            }
            for (side, rise, size) in [(-0.38, 0.5, 0.17), (-0.2, 0.86, 0.2), (0.14, 0.92, 0.18), (0.28, 0.52, 0.16)] {
                oval(light, across + side * width, base - rise * height, size * width, size * height * 0.7)
            }
        }

        func grove(_ trees: [(Double, Double, Double)]) {
            for (across, base, width) in trees { foliage(across, base, width, width * 0.72) }
        }

        func agave(_ across: Double, base: Double, reach: Double) {
            for (color, tips) in [
                (ink.leaf, [(-1.0, -0.36), (-0.74, -0.82), (0.0, -1.1), (0.76, -0.8), (1.0, -0.34)]),
                (ink.caribbeanLeaf, [(-0.5, -0.56), (-0.3, -1.0), (0.36, -0.98), (0.54, -0.52)]),
            ] {
                for (side, rise) in tips {
                    let tip = (across + side * reach, base + rise * reach)
                    shape(
                        color,
                        [
                            (across - reach * 0.13, base), (across + side * reach * 0.4, base + rise * reach * 0.62),
                            tip,
                            (across + side * reach * 0.62, base + rise * reach * 0.46), (across + reach * 0.13, base),
                        ])
                }
            }
        }

        func blossoms(_ color: Color, _ places: [(Double, Double)], size: Double = 2.4) {
            for (across, level) in places {
                for (side, rise) in [(-0.4, 0.0), (0.4, 0.0), (0.0, -0.42), (0.0, 0.42)] {
                    oval(color, across + side * size, level + rise * size, size * 0.8, size * 0.8)
                }
                oval(ink.pale, across, level, size * 0.5, size * 0.5)
            }
        }
    }
#endif
