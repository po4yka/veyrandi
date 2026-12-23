#if os(iOS)
    import SwiftUI

    extension NativeEasternEuropeBrush {
        func tree(_ center: Double, _ base: Double, _ width: Double, _ height: Double, _ color: Color? = nil) {
            let leaf = color ?? ink.leaf, fork = base - height * 0.36
            shape(
                ink.deep,
                [
                    (center - width * 0.06, base), (center - width * 0.03, fork), (center + width * 0.03, fork),
                    (center + width * 0.06, base),
                ])
            let lobes = [
                (-0.28, 0.46, 0.22), (0.29, 0.44, 0.21), (-0.2, 0.68, 0.23), (0.21, 0.67, 0.23), (0.0, 0.5, 0.26),
                (0.0, 0.83, 0.21),
            ]
            for (tint, move, grow) in [(dim(leaf, 0.32), 0.0, 1.0), (leaf, -0.045, 0.86)] {
                for (side, lift, size) in lobes {
                    let wide = size * width * grow, tall = size * height * 0.76 * grow
                    oval(
                        tint, center + (side + move) * width - wide, base - (lift - move * 0.5) * height - tall,
                        wide * 2, tall * 2)
                }
            }
            for (side, lift, size) in [(-0.33, 0.52, 0.1), (-0.24, 0.75, 0.11), (-0.04, 0.9, 0.09), (0.12, 0.6, 0.08)] {
                oval(
                    lit(leaf, 0.13), center + (side - size) * width, base - lift * height - size * height * 0.5,
                    size * width * 2, size * height)
            }
        }

        func spindle(_ center: Double, _ base: Double, _ width: Double, _ height: Double, _ color: Color? = nil) {
            let leaf = color ?? ink.leaf.mix(with: ink.deep, by: 0.12)
            box(ink.deep, center - 0.6, base - height * 0.08, 1.2, height * 0.08)
            let edge = (0...16).map { step -> (Double, Double) in
                let part = Double(step) / 16
                return (width / 2 * pow(sin(.pi * pow(part, 0.6)), 0.75), base - height * (0.04 + 0.96 * part))
            }
            shape(leaf, edge.map { (center - $0.0, $0.1) } + edge.reversed().map { (center + $0.0, $0.1) })
            shape(
                dim(leaf, 0.32),
                edge.map { (center + $0.0 * 0.16, $0.1) } + edge.reversed().map { (center + $0.0, $0.1) })
            for (side, low, top) in [(-0.24, 0.24, 0.52), (-0.1, 0.5, 0.78)] {
                line(
                    lit(leaf, 0.24), max(width * 0.09, 0.7),
                    [(center + side * width, base - low * height), (center + side * width * 0.8, base - top * height)])
            }
        }

        func fir(_ center: Double, _ base: Double, _ width: Double, _ height: Double, _ color: Color? = nil) {
            let leaf = color ?? ink.leaf
            box(ink.deep, center - width * 0.06, base - height * 0.14, width * 0.12, height * 0.14)
            for tier in 0..<4 {
                let part = Double(tier), half = width * (0.5 - part * 0.1)
                let foot = base - height * (0.1 + part * 0.2), top = foot - height * (0.36 - part * 0.02)
                if tier > 0 {
                    shape(
                        dim(leaf, 0.5),
                        [(center - half * 0.8, foot), (center, foot + height * 0.07), (center + half * 0.8, foot)])
                }
                for (side, tint) in [(-1.0, leaf), (1.0, dim(leaf, 0.3))] {
                    shape(
                        tint,
                        [
                            (center, top), (center + side * half * 0.42, foot - height * 0.13),
                            (center + side * half, foot), (center + side * half * 0.62, foot - height * 0.015),
                            (center + side * half * 0.34, foot + height * 0.03), (center, foot + height * 0.005),
                        ])
                }
            }
        }

        func birch(_ center: Double, _ base: Double, _ width: Double, _ height: Double) {
            tree(center, base - height * 0.1, width, height * 0.9, lit(ink.leaf, 0.14))
            line(ink.pale, max(width * 0.1, 1), [(center, base), (center + 0.6, base - height * 0.62)])
            for part in [0.1, 0.22, 0.33, 0.48] {
                box(ink.deep, center - 0.5 + part * 0.8, base - height * part, 1, 0.8)
            }
        }

        func shrub(_ left: Double, _ base: Double, _ width: Double, _ height: Double, _ color: Color? = nil) {
            let leaf = color ?? ink.leaf
            for (place, size, tall) in [(0.0, 0.5, 0.7), (0.5, 0.5, 0.62), (0.2, 0.58, 1.0)] {
                for (tint, move, grow) in [(dim(leaf, 0.3), 0.0, 1.0), (leaf, -0.05, 0.84)] {
                    let center = left + width * (place + size / 2 + move * size)
                    let round = CGSize(width: width * size / 2 * grow, height: height * tall * grow)
                    shape(tint, Self.arc(CGPoint(x: center, y: base), round, from: 180, to: 0))
                }
            }
            oval(lit(leaf, 0.2), left + width * 0.34, base - height * 0.8, width * 0.16, height * 0.16)
        }

        func boulder(_ color: Color, _ left: Double, _ base: Double, _ width: Double, _ height: Double) {
            func part(_ tint: Color, _ points: [(Double, Double)]) {
                shape(tint, points.map { (left + $0.0 * width, base - $0.1 * height) })
            }
            part(color, [(0, 0), (0.08, 0.46), (0.3, 0.86), (0.56, 1), (0.82, 0.7), (1, 0)])
            part(lit(color, 0.32), [(0.08, 0.46), (0.3, 0.86), (0.56, 1), (0.48, 0.62), (0.26, 0.42)])
            part(dim(color, 0.3), [(0.56, 1), (0.82, 0.7), (1, 0), (0.62, 0), (0.7, 0.4), (0.48, 0.62)])
        }

        func reeds(_ left: Double, _ base: Double, _ count: Int, _ height: Double) {
            for index in 0..<count {
                let place = left + Double(index) * 2.6, tall = height * (0.7 + 0.3 * abs(sin(Double(index) * 2.1)))
                line(ink.leaf, 0.9, [(place, base), (place + (index % 2 == 0 ? 0.9 : -0.6), base - tall)])
                if index % 3 == 1 {
                    line(shade(ink.roof), 1.6, [(place - 0.6, base - tall), (place - 0.6, base - tall - 2.6)])
                }
            }
        }

        func ripples(_ rows: [(Double, Double, Double)]) {
            for (left, top, width) in rows {
                line(ink.slope, 0.9, [(left, top), (left + width, top)])
                line(ink.slope, 0.7, [(left + width * 0.3, top + 1.9), (left + width * 0.8, top + 1.9)])
            }
        }

        func wake(_ left: Double, _ top: Double, _ length: Double, _ phase: Double) {
            let width = length * min(1, phase / 5)
            guard width > 1 else { return }
            for (row, start) in [(0.0, 0.0), (1.8, 0.24), (3.4, 0.08)] {
                let swell = sin(phase + row * 1.7) * width * 0.08
                line(
                    ink.pale, 0.9,
                    [(left + width * start + swell, top + row), (left + width * (start + 0.62) + swell, top + row)])
            }
        }

        func fluff(_ left: Double, _ top: Double, _ width: Double) {
            let base = top + width * 0.3
            for (place, size) in [(0.02, 0.3), (0.2, 0.44), (0.5, 0.36), (0.74, 0.24)] {
                let round = CGSize(width: width * size / 2, height: width * size * 0.52)
                shape(
                    ink.haze, Self.arc(CGPoint(x: left + width * (place + size / 2), y: base), round, from: 180, to: 0))
            }
        }
    }
#endif
