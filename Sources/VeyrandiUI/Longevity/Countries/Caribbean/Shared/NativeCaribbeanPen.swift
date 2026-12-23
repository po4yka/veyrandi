#if os(iOS)
    import SwiftUI

    extension NativeCountryInk {
        var caribbeanSand: Color { accent.mix(with: pale, by: 0.62) }
        var caribbeanRose: Color { roof.mix(with: pale, by: 0.5) }
        var caribbeanMint: Color { leaf.mix(with: pale, by: 0.6) }
        var caribbeanCoral: Color { roof.mix(with: accent, by: 0.35) }
        var caribbeanLagoon: Color { slope.mix(with: leaf, by: 0.4) }
        var caribbeanLeaf: Color { leaf.mix(with: pale, by: 0.22) }
        var caribbeanShade: Color { leaf.mix(with: deep, by: 0.45) }
        var caribbeanWood: Color { accent.mix(with: ridge, by: 0.62) }
        var caribbeanHide: Color { accent.mix(with: ridge, by: 0.34) }
    }

    extension Path {
        static func caribbeanCurve(_ points: [(Double, Double)], closed: Bool = false) -> Path {
            let count = points.count
            func spot(_ index: Int) -> CGPoint {
                let place = closed ? points[(index + count) % count] : points[min(max(index, 0), count - 1)]
                return CGPoint(x: place.0, y: place.1)
            }
            return Path { path in
                path.move(to: spot(0))
                for index in 0..<(closed ? count : count - 1) {
                    let before = spot(index - 1), start = spot(index), end = spot(index + 1), after = spot(index + 2)
                    path.addCurve(
                        to: end,
                        control1: CGPoint(x: start.x + (end.x - before.x) / 6, y: start.y + (end.y - before.y) / 6),
                        control2: CGPoint(x: end.x - (after.x - start.x) / 6, y: end.y - (after.y - start.y) / 6))
                }
            }
        }

        static func caribbeanLand(_ points: [(Double, Double)]) -> Path {
            var land = caribbeanCurve(points)
            land.addLine(to: CGPoint(x: points[points.count - 1].0, y: 132))
            land.addLine(to: CGPoint(x: points[0].0, y: 132))
            land.closeSubpath()
            return land
        }
    }

    struct NativeCaribbeanPen {
        let context: GraphicsContext
        let ink: NativeCountryInk

        static func layer(
            _ draw: @escaping @Sendable (NativeCaribbeanPen, NativeCountryInk) -> Void
        ) -> NativeCountryDrawing {
            { context, ink in draw(NativeCaribbeanPen(context: context, ink: ink), ink) }
        }

        static func flap(_ travel: Double, phase: Double = 0) -> Double {
            cos((1 - travel) * 10 * .pi + phase)
        }

        func moved(_ across: Double, _ level: Double, scale: Double = 1, turn: Double = 0) -> NativeCaribbeanPen {
            var copy = context
            copy.translateBy(x: across, y: level)
            copy.rotate(by: .degrees(turn))
            copy.scaleBy(x: scale, y: scale)
            return NativeCaribbeanPen(context: copy, ink: ink)
        }

        func mirrored() -> NativeCaribbeanPen {
            var copy = context
            copy.scaleBy(x: -1, y: 1)
            return NativeCaribbeanPen(context: copy, ink: ink)
        }

        func within(_ path: Path) -> NativeCaribbeanPen {
            var copy = context
            copy.clip(to: path)
            return NativeCaribbeanPen(context: copy, ink: ink)
        }

        func outside(_ path: Path) -> NativeCaribbeanPen {
            var copy = context
            copy.clip(to: path, options: .inverse)
            return NativeCaribbeanPen(context: copy, ink: ink)
        }

        func fill(_ color: Color, _ path: Path) {
            context.fill(path, with: .color(color))
        }

        func box(_ color: Color, _ left: Double, _ top: Double, _ width: Double, _ height: Double) {
            fill(color, .box(left, top, width, height))
        }

        func shape(_ color: Color, _ points: [(Double, Double)]) {
            fill(color, .polygon(points))
        }

        func blob(_ color: Color, _ points: [(Double, Double)]) {
            fill(color, .caribbeanCurve(points, closed: true))
        }

        func land(_ color: Color, _ points: [(Double, Double)]) {
            fill(color, .caribbeanLand(points))
        }

        func oval(_ color: Color, _ across: Double, _ level: Double, _ width: Double, _ height: Double) {
            fill(
                color,
                Path(ellipseIn: CGRect(x: across - width / 2, y: level - height / 2, width: width, height: height)))
        }

        func bar(_ color: Color, _ left: Double, _ top: Double, _ width: Double, _ height: Double) {
            fill(color, Capsule().path(in: CGRect(x: left, y: top, width: width, height: height)))
        }

        func line(_ color: Color, _ width: Double, _ points: [(Double, Double)]) {
            context.stroke(
                .caribbeanCurve(points), with: .color(color),
                style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }

        func wire(_ color: Color, _ width: Double, _ points: [(Double, Double)]) {
            var path = Path()
            path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
        }

        func sea(_ color: Color, top: Double, from left: Double) {
            var water = Path()
            water.move(to: CGPoint(x: left, y: 132))
            water.addQuadCurve(to: CGPoint(x: left + 30, y: top), control: CGPoint(x: left + 8, y: top + 1))
            water.addLine(to: CGPoint(x: 220, y: top))
            water.addLine(to: CGPoint(x: 220, y: 132))
            water.closeSubpath()
            fill(color, water)
        }

        func ripples(_ places: [(Double, Double, Double)]) {
            for (left, top, width) in places { bar(ink.pale, left, top, width, 0.9) }
        }

        func tower(_ color: Color, _ shade: Color, _ frame: CGRect, taper: Double) {
            let left = frame.minX, right = frame.maxX, split = left + frame.width * 0.58
            shape(
                color,
                [(left, frame.maxY), (left + taper, frame.minY), (right - taper, frame.minY), (right, frame.maxY)])
            shape(shade, [(split, frame.maxY), (split, frame.minY), (right - taper, frame.minY), (right, frame.maxY)])
        }

        func lantern(_ across: Double, base: Double, width: Double, dome: Color) {
            box(ink.ridge, across - width * 0.8, base - 2.4, width * 1.6, 2.4)
            box(ink.ridge, across - width * 0.8, base - 6, width * 1.6, 0.9)
            for post in 0..<5 { box(ink.ridge, across - width * 0.8 + Double(post) * width * 0.36, base - 6, 0.9, 4) }
            box(ink.pale, across - width / 2, base - 11, width, 8.8)
            for part in [-0.2, 0.2] { box(ink.ridge, across + width * part - 0.5, base - 11, 1, 8.8) }
            context.dome(across, base: base - 10.6, width: width * 1.3, height: width * 0.7, dome)
            box(dome, across - 0.5, base - 13.4 - width * 0.7, 1, 4)
        }

        func cactus(_ across: Double, base: Double, height: Double) {
            let width = height * 0.17
            bar(ink.leaf, across - width / 2, base - height, width, height + width)
            for (side, start, rise) in [(-1.0, 0.42, 0.4), (1.0, 0.56, 0.32)] {
                let arm = across + side * width * 1.7, low = base - height * start
                line(
                    ink.leaf, width * 0.8,
                    [(across, low), (arm - side, low), (arm, low - 1.5), (arm, low - height * rise)])
            }
            bar(ink.caribbeanLeaf, across - width * 0.22, base - height + 1.6, 0.9, height - 3)
        }

        func fronds(_ across: Double, _ level: Double, reach: Double, color: Color? = nil) {
            for (side, drop, lift) in [
                (-1.0, 0.5, 0.5), (-0.95, 0.02, 0.5), (-0.6, -0.42, 0.42), (-0.5, 0.78, 0.2), (1.0, 0.5, 0.5),
                (0.95, 0.02, 0.5), (0.6, -0.42, 0.42), (0.5, 0.78, 0.2),
            ] {
                let tip = CGPoint(x: across + side * reach, y: level + drop * reach)
                var leaf = Path()
                leaf.move(to: CGPoint(x: across, y: level))
                leaf.addQuadCurve(to: tip, control: CGPoint(x: across + side * reach * 0.5, y: level - lift * reach))
                leaf.addQuadCurve(
                    to: CGPoint(x: across, y: level),
                    control: CGPoint(x: across + side * reach * 0.42, y: level + drop * reach * 0.2 + 1)
                )
                fill(color ?? ink.leaf, leaf)
            }
        }

        func royalPalm(_ across: Double, base: Double, height: Double) {
            let top = base - height
            shape(
                ink.stone, [(across - 2, base), (across - 1.3, top + 8), (across + 1.3, top + 8), (across + 2, base)])
            shape(
                ink.slope, [(across + 0.5, base), (across + 0.4, top + 8), (across + 1.3, top + 8), (across + 2, base)])
            shape(
                ink.caribbeanLeaf,
                [(across - 1.5, top + 9), (across - 0.8, top), (across + 0.8, top), (across + 1.5, top + 9)])
            crown(across, top, reach: max(height * 0.2, 12))
        }

        func bush(_ across: Double, _ base: Double, _ width: Double) {
            for (part, share, rise) in [(-0.3, 0.55, 0.36), (0.28, 0.6, 0.4), (0.0, 0.66, 0.56)] {
                let size = width * share
                oval(ink.leaf, across + width * part, base - width * rise * 0.6, size, size * 0.9)
            }
        }
    }
#endif
