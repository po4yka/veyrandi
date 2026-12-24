#if os(iOS)
    import SwiftUI

    enum NativeSomaliaScene {
        static let ocean: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 92, y: 70), radius: 14, ink)
            context.fill(
                Path {
                    $0.move(to: CGPoint(x: 24, y: 132))
                    $0.addQuadCurve(to: CGPoint(x: 98, y: 98), control: CGPoint(x: 42, y: 98))
                    $0.addLine(to: CGPoint(x: 220, y: 98))
                    $0.addLine(to: CGPoint(x: 220, y: 132))
                }, with: .color(ink.mid))
            for (left, top, width) in [(72.0, 102.0, 14.0), (52.0, 107.0, 12.0), (128.0, 107.0, 10.0)] {
                context.fill(.box(left, top, width, 0.9), with: .color(ink.pale))
            }
            for (left, size) in [(88.0, 7.0), (99.0, 6.0), (109.0, 7.0), (120.0, 8.0)] {
                context.easternAfricaShade(
                    .box(left, 104 - size * 0.7, size, size * 0.7 + 1), ink.easternAfricaStraw, from: left + size * 0.6,
                    ink.easternAfricaClay)
                context.fill(.box(left - 1.4, 104.4, size + 2.8, 1), with: .color(ink.pale))
            }
        }

        static let oldTown: NativeCountryDrawing = { context, ink in
            for (left, top, width) in [(202.0, 62.0, 22.0), (180.0, 70.0, 24.0)] {
                block(context, ink, CGRect(x: left, y: top, width: width, height: 112 - top), shade: 0.3)
                for row in [top + 7, top + 21] {
                    for column in 0..<3 {
                        context.fill(
                            .easternAfricaArch(left + 3 + Double(column) * 7.2, row, 3.2, 8), with: .color(ink.deep))
                    }
                }
            }
            tower(context, ink)
            context.fill(
                .polygon([
                    (112, 124), (122, 110), (134, 105), (146, 107), (166, 104), (190, 107), (220, 105), (220, 124),
                ]), with: .color(ink.easternAfricaClay))
            context.fill(
                .polygon([
                    (112, 124), (126, 114), (142, 112), (150, 117), (176, 111), (200, 115), (220, 112), (220, 124),
                ]),
                with: .color(ink.roof))
            for (left, top, width) in [(132.0, 108.0, 7.0), (156.0, 107.0, 9.0), (196.0, 109.0, 8.0)] {
                context.fill(.box(left, top, width, 0.9), with: .color(ink.easternAfricaStraw))
            }
        }

        private static func block(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, shade: Double
        ) {
            let light = ink.easternAfricaStraw, dark = ink.easternAfricaClay
            let split = frame.maxX - frame.width * shade
            context.easternAfricaShade(Path(frame), light, from: split, dark)
            context.easternAfricaShade(
                .easternAfricaMerlons(frame.minX, frame.minY - 2.6, width: frame.width, count: Int(frame.width / 4.4)),
                light, from: split, dark)
            context.fill(.box(frame.minX, frame.minY + 2, frame.width, 1), with: .color(ink.roof))
        }

        private static func tower(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let light = ink.easternAfricaStraw, dark = ink.easternAfricaClay
            context.easternAfricaShade(
                .polygon([(143, 112), (148, 32), (180, 32), (184, 112)]), light, from: 169, dark)
            context.easternAfricaShade(
                .easternAfricaMerlons(146.6, 26, width: 34.8, count: 7), light, from: 169, dark)
            context.easternAfricaShade(.box(146.6, 28.4, 34.8, 4.4), light, from: 169, dark)
            for level in [32.8, 51.0, 69.0, 87.0] {
                let grow = (level - 32) * 0.055
                context.fill(.box(147.6 - grow, level, 33 + grow * 1.8, 1.2), with: .color(ink.roof))
            }
            for (index, row) in [38.0, 56.0, 74.0].enumerated() {
                let spread = 6 + Double(index) * 0.5
                for (column, width) in [(-1.0, 3.2), (0.0, 3.2), (1.0, 3.2)] {
                    let left = 158.4 + column * spread - width / 2
                    context.fill(.box(left - 0.9, row + 9, width + 1.8, 1), with: .color(ink.pale))
                    context.fill(.easternAfricaArch(left, row, width, 9), with: .color(ink.deep))
                }
                context.fill(.easternAfricaArch(173.4, row, 3, 9), with: .color(ink.deep))
            }
            context.fill(.easternAfricaArch(152.6, 92, 9, 16), with: .color(ink.pale))
            context.fill(.easternAfricaArch(154, 93.6, 6.2, 15), with: .color(ink.deep))
            context.easternAfricaShade(.box(160.5, 18, 5, 8), light, from: 163.4, dark)
            context.fill(.polygon([(159.4, 18), (166.6, 18), (163, 13.4)]), with: .color(ink.roof))
        }

        static let beach: NativeCountryDrawing = { context, ink in
            for (left, base, size) in [(60.0, 111.0, 0.8), (118.0, 113.0, 0.9)] {
                let skiff = context.easternAfricaPlaced(left, base, scale: size)
                skiff.fill(
                    .easternAfricaCurve([(-10, -4.6), (-6, 0), (6, 0), (11, -5), (5, -2.6), (-5, -2.6)]),
                    with: .color(ink.pale))
                skiff.fill(.polygon([(-7.4, -1.4), (8, -1.4), (6, 0), (-6, 0)]), with: .color(ink.leaf))
            }
            context.fill(
                .easternAfricaCurve([
                    (38, 136), (62, 122), (96, 118), (134, 119), (176, 117), (232, 116), (232, 138), (120, 138),
                ]), with: .color(ink.pale))
            context.fill(
                .easternAfricaCurve([
                    (42, 137), (66, 124.4), (98, 120.4), (134, 121.4), (176, 119.4), (232, 118.4), (232, 138),
                    (120, 138),
                ]), with: .color(ink.easternAfricaStraw))
            context.easternAfricaGrass(196, base: 127, height: 8, ink.leaf)
            context.easternAfricaGrass(204, base: 128, height: 6, ink.easternAfricaBush)
            context.ground(ink)
        }

        static func camels(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (start, base, size) in [(38.0, 129.0, 0.74), (78.0, 129.4, 0.86)] {
                camel(
                    context.easternAfricaPlaced(start + 36 * travel, base, scale: size), ink,
                    distance: 36 * travel / size + start * 0.31)
            }
        }

        private static func camel(_ context: GraphicsContext, _ ink: NativeCountryInk, distance: Double) {
            let coat = ink.roof.mix(with: ink.deep, by: 0.2), far = ink.roof.mix(with: ink.deep, by: 0.48)
            let walk = NativeEasternAfricaWalk(
                hind: CGPoint(x: -10, y: -18), fore: CGPoint(x: 9, y: -17), width: 4.4, ankle: 1.7, reach: 5, lift: 2.6,
                hock: 1.2, toe: 1.2)
            context.easternAfricaPair(walk, distance, near: false, far, ink.deep)
            context.easternAfricaLine([(-14.4, -23), (-16, -19), (-15.4, -14)], 1.1, far)
            context.fill(
                .easternAfricaCurve([
                    (-14.6, -20), (-12.6, -25), (-6, -28), (0, -33), (6, -28), (11, -25.4), (15.4, -24.6), (19, -29),
                    (20.4, -35), (23, -38), (27, -37), (30, -34.6), (29, -32.6), (25, -32.6), (23.6, -29), (21, -22),
                    (15.6, -17), (10, -14.4), (0, -15), (-8, -16), (-13, -15.4),
                ]), with: .color(coat))
            context.easternAfricaPair(walk, distance, near: true, coat, ink.deep)
            context.fill(.polygon([(21.6, -37), (20.6, -40), (23.2, -38)]), with: .color(coat))
            context.disc(CGPoint(x: 25.4, y: -35.6), 0.7, ink.pale)
            load(context, ink)
        }

        private static func load(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for (rear, rise, front) in [(-16.0, 62.0, 13.0), (-13.0, 58.0, 16.0)] {
                var pole = Path()
                pole.move(to: CGPoint(x: rear, y: -20))
                pole.addQuadCurve(to: CGPoint(x: front, y: -22), control: CGPoint(x: (rear + front) / 2, y: -rise))
                context.stroke(pole, with: .color(ink.deep), style: StrokeStyle(lineWidth: 1.1, lineCap: .round))
            }
            context.fill(
                .easternAfricaCurve([(-9, -30), (-7, -37), (0, -39), (7, -37), (9, -30), (0, -28)]),
                with: .color(ink.accent))
            context.fill(.polygon([(-10, -31), (10, -31), (8.6, -19), (-8.6, -19)]), with: .color(ink.pale))
            context.fill(.box(-9.6, -29, 19.2, 1.8), with: .color(ink.roof))
            context.fill(.box(-9, -23.4, 18, 1.8), with: .color(ink.roof))
            context.easternAfricaLine([(-6, -37), (-6.6, -31)], 0.9, ink.deep)
            context.easternAfricaLine([(5, -37.6), (6, -31)], 0.9, ink.deep)
            context.easternAfricaShade(
                .easternAfricaCurve([(-2.6, -25), (0, -27.4), (2.6, -25), (3, -20), (0, -17.6), (-3, -20)]),
                ink.easternAfricaStraw, from: 0.4, ink.roof)
        }
    }
#endif
