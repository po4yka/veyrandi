#if os(iOS)
    import SwiftUI

    enum NativeEthiopiaScene {
        static let highlands: NativeCountryDrawing = { context, ink in
            context.fill(
                .polygon([
                    (56, 104), (66, 76), (74, 72), (78, 62), (84, 58), (100, 56), (106, 48), (124, 40), (150, 60),
                    (150, 104),
                ]), with: .color(ink.slope))
            context.fill(
                .polygon([(100, 56), (106, 48), (124, 40), (150, 60), (150, 104), (98, 104), (103, 72)]),
                with: .color(ink.mid))
            context.fill(.polygon([(84, 58), (100, 56), (101, 60), (82, 62)]), with: .color(ink.stone))
            context.fill(
                .polygon([(152, 50), (164, 22), (172, 15), (200, 12), (207, 20), (220, 22), (220, 60)]),
                with: .color(ink.slope))
            context.fill(
                .polygon([(200, 12), (207, 20), (220, 22), (220, 60), (194, 60), (203, 34)]), with: .color(ink.mid))
            context.fill(.polygon([(172, 15), (200, 12), (201, 16), (170, 19)]), with: .color(ink.stone))
        }

        static let pit: NativeCountryDrawing = { context, ink in
            context.easternAfricaCrown([(196, 27, 7), (205, 23, 8), (213, 28, 7)], ink)
            context.easternAfricaCrown([(118, 35, 4.6), (124, 31, 5.4), (131, 31, 4.4)], ink)
            context.fill(
                .easternAfricaCurve([
                    (26, 142), (40, 126), (52, 98), (66, 68), (92, 48), (122, 35), (150, 25), (182, 28), (204, 34),
                    (236, 44),
                    (236, 142), (130, 146),
                ]), with: .color(ink.easternAfricaClay))
            let deep = ink.roof.mix(with: ink.deep, by: 0.62), dim = ink.roof.mix(with: ink.deep, by: 0.42)
            context.fill(.polygon([(150, 30), (72, 69), (72, 132), (150, 132)]), with: .color(deep))
            context.fill(.polygon([(150, 30), (228, 69), (228, 132), (150, 132)]), with: .color(dim))
            for (index, drop) in [14.0, 27.0, 39.0].enumerated() {
                let start = 72 + Double(index) * 9
                context.easternAfricaLine(
                    [(start, 69 + drop - (start - 72) / 2), (start + 30, 54 + drop - (start - 72) / 2)], 0.9, dim)
                context.easternAfricaLine([(178, 44 + drop), (216, 63 + drop)], 0.9, deep)
            }
            church(context, ink)
        }

        private static func church(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for (start, end) in [
                ((-3.0, 1.0), (-1.0, 1.0)), ((1.0, -1.0), (1.0, -3.0)), ((-1.0, 3.0), (1.0, 3.0)),
                ((1.0, 3.0), (1.0, 1.0)), ((1.0, 1.0), (3.0, 1.0)), ((3.0, 1.0), (3.0, -1.0)),
            ] {
                side(context, ink, start, end)
            }
            let top = ink.pale.mix(with: ink.roof, by: 0.16)
            for (size, color) in [
                (1.0, top), (0.86, ink.roof), (0.8, top), (0.6, ink.roof), (0.54, top), (0.34, ink.roof), (0.28, top),
            ] {
                let reach = 3 * size, half = 1 - (1 - size) * 0.9
                let cross = [
                    (-half, -reach), (half, -reach), (half, -half), (reach, -half), (reach, half), (half, half),
                    (half, reach), (-half, reach), (-half, half), (-reach, half), (-reach, -half), (-half, -half),
                ].map { spot($0, 0) }
                context.fill(.polygon(cross), with: .color(color))
            }
        }

        private static func spot(_ place: (Double, Double), _ drop: Double) -> (Double, Double) {
            (150 + (place.0 - place.1) * 9, 68 + (place.0 + place.1) * 4.5 + drop)
        }

        private static func side(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ start: (Double, Double), _ end: (Double, Double)
        ) {
            let lit = start.1 == end.1
            func shape(_ points: [(Double, Double)], _ color: Color) {
                context.fill(
                    .polygon(
                        points.map {
                            spot((start.0 + (end.0 - start.0) * $0.0, start.1 + (end.1 - start.1) * $0.0), $0.1)
                        }), with: .color(color))
            }
            func band(_ drops: ClosedRange<Double>, _ color: Color) {
                shape(
                    [(0, drops.lowerBound), (1, drops.lowerBound), (1, drops.upperBound), (0, drops.upperBound)], color)
            }
            let straw = ink.easternAfricaStraw, clay = ink.easternAfricaClay
            let groove = ink.roof.mix(with: ink.deep, by: lit ? 0.12 : 0.36)
            band(0...60, lit ? straw.mix(with: ink.roof, by: 0.42) : ink.roof)
            band(0...19, lit ? straw : clay.mix(with: ink.roof, by: 0.4))
            band(0...2.4, lit ? ink.pale.mix(with: ink.roof, by: 0.22) : clay)
            for level in [19.0, 35.0] { band(level...(level + 1.3), groove) }
            guard start != (-3, 1), start != (1, -1) else { return }
            shape([(0.34, 15.4), (0.34, 10.4), (0.42, 9), (0.5, 6), (0.58, 9), (0.66, 10.4), (0.66, 15.4)], ink.deep)
            shape([(0.26, 15.4), (0.74, 15.4), (0.74, 16.7), (0.26, 16.7)], groove)
            shape([(0.3, 24), (0.7, 24), (0.7, 31), (0.3, 31)], groove)
            shape([(0.38, 25.4), (0.62, 25.4), (0.62, 31), (0.38, 31)], ink.deep)
        }

        static let rim: NativeCountryDrawing = { context, ink in
            for (rise, color) in [(0.0, ink.easternAfricaStraw), (3.4, ink.easternAfricaClay)] {
                context.fill(
                    Path {
                        $0.move(to: CGPoint(x: 72, y: 69))
                        $0.addQuadCurve(
                            to: CGPoint(x: 150, y: 114 + rise), control: CGPoint(x: 88, y: 108 + rise * 1.4))
                        $0.addQuadCurve(to: CGPoint(x: 232, y: 72), control: CGPoint(x: 210, y: 114 + rise * 1.4))
                        $0.addLine(to: CGPoint(x: 232, y: 134))
                        $0.addLine(to: CGPoint(x: 42, y: 134))
                        $0.closeSubpath()
                    }, with: .color(color))
            }
            for (points, color) in [
                ([(52.0, 116.0), (78.0, 109.0), (112.0, 120.0), (90.0, 123.0), (66.0, 119.0)], ink.roof),
                ([(130.0, 123.0), (164.0, 119.0), (200.0, 113.0), (190.0, 120.0), (156.0, 125.0)], ink.roof),
            ] {
                context.fill(.easternAfricaCurve(points), with: .color(color))
            }
            for (center, base, height) in [(62.0, 108.0, 7.0), (118.0, 126.0, 7.0), (182.0, 127.0, 8.0)] {
                context.easternAfricaGrass(center, base: base, height: height, ink.leaf)
            }
            context.fill(.box(210, 82, 2.2, 22), with: .color(ink.deep))
            context.easternAfricaLine([(211, 90), (205, 82)], 1.4, ink.deep)
            context.easternAfricaCrown([(203, 79, 6.6), (212, 72, 8.4), (219, 80, 6.6)], ink)
            context.ground(ink)
        }

        static func vulture(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var bird = context.easternAfricaPlaced(68.6 + 6 * travel, 102 - 77 * sin(travel * .pi / 2), scale: 0.86)
            bird.rotate(by: .degrees(18 + 20 * travel))
            let bend = 1.6 + 1.6 * sin(travel * 11 + 1.4)
            for side in [-1.0, 1.0] {
                bird.fill(
                    .polygon([
                        (side * 1.6, -5), (side * 8, -7.6), (side * 15, -6.8), (side * 23, -3.4 + bend * 0.5),
                        (side * 29, 1 + bend), (side * 23, 1.6 + bend * 0.6), (side * 15, 1), (side * 8, 2.4),
                        (side * 2, 3.4),
                    ]), with: .color(ink.mid))
                bird.fill(
                    .polygon([
                        (side * 1.6, -5), (side * 8, -7.6), (side * 15, -6.8), (side * 23, -3.4 + bend * 0.5),
                        (side * 29, 1 + bend), (side * 16, -3), (side * 8, -2.6), (side * 2, -0.4),
                    ]), with: .color(ink.ridge))
            }
            bird.fill(
                .polygon([(-1.8, 3), (1.8, 3), (4, 11), (1.6, 15), (0, 17), (-1.6, 15), (-4, 11)]),
                with: .color(ink.ridge))
            bird.easternAfricaLine([(0, 6), (0, 15)], 0.8, ink.mid)
            bird.fill(
                .easternAfricaCurve([(0, -8.4), (2.9, -4), (2.6, 2), (0, 6.4), (-2.6, 2), (-2.9, -4)]),
                with: .color(ink.accent))
            bird.disc(CGPoint(x: 0, y: -8.6), 2.1, ink.pale)
            bird.fill(.polygon([(-1, -10), (1, -10), (0, -12.8)]), with: .color(ink.deep))
        }
    }
#endif
