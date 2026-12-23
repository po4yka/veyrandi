#if os(iOS)
    import SwiftUI

    enum NativeBurundiScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 98, y: 54), radius: 14, ink)
            context.fill(
                .easternAfricaCurve([(40, 136), (64, 104), (88, 82), (112, 72), (136, 62), (170, 76), (190, 136)]),
                with: .color(ink.slope))
            context.fill(
                .easternAfricaCurve([(120, 136), (150, 80), (176, 66), (204, 56), (236, 62), (236, 136)]),
                with: .color(ink.mid))
        }

        static let royalHouse: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([
                    (44, 136), (66, 114), (92, 102), (120, 96), (160, 88), (200, 84), (236, 86), (236, 136), (140, 142),
                ]), with: .color(ink.easternAfricaBush))
            context.fill(.box(207, 60, 2.6, 34), with: .color(ink.deep))
            context.easternAfricaLine([(208, 78), (215, 68)], 1.8, ink.deep)
            context.easternAfricaCrown([(198, 63, 9), (216, 61, 9), (207, 52, 11.6)], ink)
            fence(context, ink, 104...134)
            fence(context, ink, 194...222)
            house(context, ink)
        }

        private static func fence(_ context: GraphicsContext, _ ink: NativeCountryInk, _ span: ClosedRange<Double>) {
            var reeds = Path(), gaps = Path()
            for index in 0..<Int((span.upperBound - span.lowerBound) / 2.5) {
                let left = span.lowerBound + Double(index) * 2.5, top = 87 + Double((index * 7) % 4)
                reeds.addRect(CGRect(x: left, y: top, width: 2.5, height: 26))
                gaps.addRect(CGRect(x: left, y: top + 2, width: 0.8, height: 24))
            }
            context.fill(reeds, with: .color(ink.easternAfricaClay))
            context.fill(gaps, with: .color(ink.roof))
            for level in [94.0, 104.0] {
                context.fill(
                    .box(span.lowerBound, level, span.upperBound - span.lowerBound, 1.8),
                    with: .color(ink.easternAfricaStraw))
            }
        }

        private static func house(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let dome = Path.easternAfricaDome(165, base: 114, width: 82, height: 74)
            for (index, level) in [120.0, 102.0, 89.0, 76.0, 64.0, 53.0].enumerated() {
                let cap = Path {
                    $0.move(to: CGPoint(x: 100, y: -20))
                    $0.addLine(to: CGPoint(x: 230, y: -20))
                    $0.addLine(to: CGPoint(x: 230, y: level - 4))
                    $0.addQuadCurve(to: CGPoint(x: 100, y: level - 4), control: CGPoint(x: 165, y: level + 8))
                }
                let tone = index.isMultiple(of: 2) ? 0.0 : 0.18
                context.easternAfricaShade(
                    dome.intersection(cap), ink.easternAfricaStraw.mix(with: ink.roof, by: tone), from: 180,
                    ink.easternAfricaClay.mix(with: ink.roof, by: 0.15 + tone))
                guard index > 0 else { continue }
                let half = 38 * (1 - pow((114 - level) / 78, 2)).squareRoot()
                for tick in 1..<10 {
                    let left = 165 - half + half * Double(tick) / 5, part = (230 - left) / 130
                    let edge = level - 4 + 24 * part * (1 - part)
                    context.easternAfricaLine([(left, edge + 1), (left, edge + 4.4)], 0.9, ink.roof)
                }
            }
            context.fill(
                .polygon([(159, 43), (171, 43), (167.4, 38.6), (166.2, 33), (163.8, 33), (162.6, 38.6)]),
                with: .color(ink.easternAfricaStraw.mix(with: ink.roof, by: 0.4)))
            context.fill(.box(162, 37.6, 6, 1.7), with: .color(ink.deep))
            context.fill(.box(164.4, 27, 1.3, 6.4), with: .color(ink.deep))
            context.fill(.easternAfricaDome(155, base: 115, width: 34, height: 36), with: .color(ink.easternAfricaClay))
            context.fill(
                .easternAfricaDome(155, base: 115, width: 28, height: 31), with: .color(ink.easternAfricaStraw))
            context.fill(.easternAfricaDome(155, base: 115, width: 20, height: 26), with: .color(ink.deep))
            context.fill(.box(147.4, 105, 1.4, 10), with: .color(ink.roof))
            context.fill(.box(161.2, 105, 1.4, 10), with: .color(ink.roof))
        }

        static let shore: NativeCountryDrawing = { context, ink in
            context.easternAfricaBanana(76, base: 118, height: 36, ink)
            context.easternAfricaBanana(207, base: 118, height: 40, ink)
            context.fill(
                .easternAfricaCurve([
                    (58, 124), (82, 114.6), (120, 112), (180, 113), (236, 111), (236, 126), (140, 128),
                ]),
                with: .color(ink.leaf))
            for (center, base, size) in [(95.0, 114.6, 0.92), (128.0, 114.6, 0.92), (111.0, 116.4, 1.14)] {
                drum(context.easternAfricaPlaced(center, base, scale: size), ink)
            }
            context.water(top: 118.4, from: 34, ink)
            context.ground(ink)
        }

        private static func drum(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.easternAfricaShade(
                .easternAfricaCurve([
                    (-7.4, -23), (7.4, -23), (7.2, -14), (4.6, -7), (3.4, -4.4), (4.2, 0), (-4.2, 0), (-3.4, -4.4),
                    (-4.6, -7), (-7.2, -14),
                ]), ink.roof, from: 2, ink.roof.mix(with: ink.deep, by: 0.3))
            context.fill(.box(-4.4, -5.4, 8.8, 1.2), with: .color(ink.deep))
            context.fill(
                .polygon([
                    (-8, -23.4), (8, -23.4), (7.8, -18), (5.4, -19.8), (3, -17.4), (0.4, -19.8), (-2.4, -17.4),
                    (-5, -19.8), (-7.8, -18),
                ]), with: .color(ink.pale))
            for left in [-6.8, -3.0, 1.0, 4.8] {
                context.fill(.box(left, -17, 1.5, 3), with: .color(ink.deep))
            }
            context.fill(Path(ellipseIn: CGRect(x: -8.2, y: -25.6, width: 16.4, height: 5)), with: .color(ink.haze))
            context.easternAfricaLine([(-5, -24.6), (3, -23)], 1.2, ink.roof)
        }

        static func lampBoat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let boat = context.easternAfricaPlaced(40 + 112 * travel, 128.4 + 0.4 * sin(travel * 21), scale: 0.98)
            for post in [9.0, 34.0] {
                boat.fill(.box(post - 0.5, -11, 1, 6), with: .color(ink.deep))
                boat.fill(.box(post - 4, -11.4, 8, 1.2), with: .color(ink.deep))
                for side in [-3.2, 3.2] {
                    boat.fill(
                        .polygon([
                            (post + side - 1.8, -8), (post + side - 1, -10.4), (post + side + 1, -10.4),
                            (post + side + 1.8, -8),
                        ]),
                        with: .color(ink.pale))
                }
            }
            boat.fill(
                .easternAfricaCurve([(15, -5.4), (17, -9), (23, -10), (29, -8.6), (31, -5.4)]), with: .color(ink.mid))
            boat.easternAfricaLine([(18, -7), (23, -8.4), (28, -7)], 0.8, ink.pale)
            boat.fill(
                .polygon([(-2, -9.4), (6, -6), (37, -6), (46, -9.6), (39, 0), (5, 0)]), with: .color(ink.accent))
            boat.fill(.polygon([(1.4, -5), (42, -5), (40.6, -2.8), (3.2, -2.8)]), with: .color(ink.pale))
            boat.fill(.polygon([(4, -1.4), (39.8, -1.4), (39, 0), (5, 0)]), with: .color(ink.roof))
            for (reach, lift) in [(9.0, 0.0), (24.0, 1.6)] {
                boat.easternAfricaLine(
                    [(12 + reach, -7), (8 + reach + 3 * cos(travel * 42 + lift), 0)], 1, ink.deep)
            }
            boat.fill(.box(-13, -0.2, 13, 1), with: .color(ink.haze))
        }
    }
#endif
