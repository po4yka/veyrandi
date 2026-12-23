#if os(iOS)
    import SwiftUI

    enum NativeEritreaScene {
        static let cathedral: NativeCountryDrawing = { context, ink in
            let light = ink.easternAfricaClay, dark = ink.roof
            context.fill(
                .easternAfricaCurve([(70, 136), (96, 116), (130, 104), (170, 108), (232, 98), (232, 138)]),
                with: .color(ink.slope))
            context.easternAfricaShade(
                .polygon([(206, 78), (214, 70), (232, 70), (232, 132), (206, 132)]), dark, from: 230, dark)
            context.fill(.box(206, 78, 14, 1.6), with: .color(ink.pale))
            context.disc(CGPoint(x: 215, y: 87), 3.4, ink.easternAfricaClay)
            context.disc(CGPoint(x: 215, y: 87), 2.2, ink.deep)
            context.easternAfricaShade(.box(186, 50, 18, 82), light, from: 197, dark)
            for level in [50.0, 66.0, 82.0] {
                context.fill(.box(184.6, level, 20.8, 1.8), with: .color(ink.pale))
            }
            for left in [188.0, 192.4, 198.4] {
                context.fill(.easternAfricaArch(left, 54, 2.9, 10.6), with: .color(ink.deep))
            }
            context.disc(CGPoint(x: 192, y: 74), 3.6, ink.pale)
            context.disc(CGPoint(x: 192, y: 74), 2.5, ink.deep)
            context.easternAfricaLine([(192, 72.4), (192, 74), (193.2, 74.8)], 0.7, ink.pale)
            for left in [189.0, 193.4] {
                context.fill(.easternAfricaArch(left, 87, 2.4, 8), with: .color(ink.deep))
            }
            for center in [187.0, 203.0] {
                context.fill(
                    .polygon([
                        (center - 1.7, 50), (center + 1.7, 50), (center + 1.4, 45), (center, 38), (center - 1.4, 45),
                    ]),
                    with: .color(center < 190 ? light : dark))
            }
            context.easternAfricaShade(.box(189, 42, 12, 8), light, from: 196, dark)
            for left in [190.6, 193.6, 197.4] {
                context.fill(.easternAfricaArch(left, 43.4, 1.8, 6), with: .color(ink.deep))
            }
            context.easternAfricaShade(.polygon([(187.6, 42), (195, 15), (202.4, 42)]), light, from: 196, dark)
            context.fill(.box(187.6, 40.8, 14.8, 1.4), with: .color(ink.pale))
        }

        static let station: NativeCountryDrawing = { context, ink in
            context.palm(76, base: 129, height: 52, lean: -3, ink)
            pylon(context, ink)
            cabin(context, ink)
            wings(context, ink)
            office(context, ink)
        }

        private static func slab(_ start: (Double, Double), _ size: (Double, Double), curve: Double) -> Path {
            let (left, top) = start, right = left + size.0, base = top + size.1
            return Path {
                $0.move(to: CGPoint(x: left + curve, y: top))
                $0.addLine(to: CGPoint(x: right - curve, y: top))
                $0.addQuadCurve(to: CGPoint(x: right, y: top + curve), control: CGPoint(x: right, y: top))
                $0.addLine(to: CGPoint(x: right, y: base - curve))
                $0.addQuadCurve(to: CGPoint(x: right - curve, y: base), control: CGPoint(x: right, y: base))
                $0.addLine(to: CGPoint(x: left + curve, y: base))
                $0.addQuadCurve(to: CGPoint(x: left, y: base - curve), control: CGPoint(x: left, y: base))
                $0.addLine(to: CGPoint(x: left, y: top + curve))
                $0.addQuadCurve(to: CGPoint(x: left + curve, y: top), control: CGPoint(x: left, y: top))
            }
        }

        private static func pylon(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for left in [131.8, 145.4] {
                context.fill(.box(left, 22, 1.1, 24), with: .color(ink.ridge))
            }
            context.easternAfricaShade(.box(126.4, 54, 25.2, 24), ink.stone, from: 143, ink.slope)
            context.easternAfricaShade(
                .polygon([(129, 78), (129, 42), (131, 39), (147, 39), (149, 42), (149, 78)]), ink.pale, from: 143,
                ink.stone)
            context.fill(.box(134.4, 42, 9.2, 36), with: .color(ink.haze.mix(with: ink.mid, by: 0.22)))
            for left in [135.4, 138.3, 141.2] {
                context.fill(.box(left, 44, 1.5, 24), with: .color(ink.roof))
            }
            context.fill(.polygon([(136, 69.6), (142, 69.6), (139, 74.6)]), with: .color(ink.roof))
        }

        private static func cabin(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let wall = slab((119, 76), (40, 19), curve: 3.4)
            context.easternAfricaShade(wall, ink.pale, from: 146, ink.stone)
            context.fill(
                slab((121, 80), (36, 8.6), curve: 2),
                with: .color(ink.deep))
            for index in 0..<8 {
                context.fill(.box(124.6 + Double(index) * 4, 80, 0.9, 8.6), with: .color(ink.pale))
            }
            context.fill(.box(121, 84, 36, 0.8), with: .color(ink.pale))
            context.fill(
                slab((116.6, 74.4), (44.8, 2.8), curve: 1.4),
                with: .color(ink.stone))
        }

        private static func wings(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let under = ink.mid, rim = ink.slope
            for side in [-1.0, 1.0] {
                func shape(_ points: [(Double, Double)], _ color: Color) {
                    context.fill(.polygon(points.map { (139 + side * $0.0, $0.1) }), with: .color(color))
                }
                shape([(12, 100), (76, 98.6), (12, 108)], under)
                shape(
                    [(12, 94), (22, 94), (77, 97), (77.4, 98.6), (76, 99.4), (12, 103.4)],
                    side < 0 ? ink.pale : ink.haze)
                shape([(12, 101), (40, 100), (76, 98.8), (76, 99.6), (12, 104.4)], rim)
                for offset in [30.0, 46.0] {
                    shape([(offset, 119), (offset + 5, 119), (offset + 5, 129), (offset, 129)], ink.roof)
                    shape([(offset + 1, 120.6), (offset + 4, 120.6), (offset + 4, 123), (offset + 1, 123)], ink.pale)
                    shape(
                        [(offset - 0.4, 117.4), (offset + 5.4, 117.4), (offset + 5.4, 119), (offset - 0.4, 119)],
                        ink.deep)
                }
            }
            context.fill(.box(126, 95, 13, 9), with: .color(ink.pale))
            context.fill(.box(139, 95, 13, 9), with: .color(ink.haze))
            context.fill(.box(126, 101, 26, 2.4), with: .color(rim))
            context.fill(
                slab((114, 91), (50, 4.6), curve: 2),
                with: .color(ink.pale))
        }

        private static func office(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.easternAfricaShade(.box(121, 103, 36, 27), ink.pale, from: 146, ink.stone)
            context.fill(.box(121, 103, 36, 2.6), with: .color(ink.slope))
            for (left, width) in [(123.4, 6.6), (131.4, 4.0), (143.4, 4.4), (149.2, 5.6)] {
                context.fill(.box(left, 108.6, width, 12), with: .color(ink.deep))
                context.fill(.box(left, 112.4, width, 0.8), with: .color(ink.slope))
            }
            context.fill(.box(136.6, 108.6, 5.6, 21), with: .color(ink.deep))
            context.fill(.box(139, 108.6, 0.8, 21), with: .color(ink.slope))
            context.fill(.box(121, 125.4, 15.6, 4), with: .color(ink.slope))
            context.fill(.box(142.2, 125.4, 14.8, 4), with: .color(ink.mid))
        }

        static let avenue: NativeCountryDrawing = { context, ink in
            context.palm(209, base: 129, height: 40, lean: 2, ink)
            for (left, width) in [(60.0, 12.0), (200.0, 24.0)] {
                context.fill(.box(left, 125, width, 5), with: .color(ink.slope))
                context.fill(.box(left - 1, 124, width + 2, 1.4), with: .color(ink.pale))
                context.easternAfricaCrown(
                    [(left + 3, 121, 3), (left + width / 2, 120, 3.6), (left + width - 3, 121.4, 2.8)], ink)
            }
            context.ground(ink)
        }

        static func car(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let body = context.easternAfricaPlaced(42 + 47 * travel, 129.4, scale: 0.96)
            body.fill(
                .easternAfricaCurve([
                    (1, -4), (0.6, -9), (4, -12), (9, -13), (13, -19), (19, -20.6), (25, -19.6), (29, -13.4), (36, -12),
                    (40, -9), (40.6, -4), (30, -3), (10, -3),
                ]), with: .color(ink.accent))
            body.fill(.polygon([(11, -13), (14.4, -18), (19, -18.8), (19, -13)]), with: .color(ink.pale))
            body.fill(.polygon([(20.4, -13), (20.4, -18.8), (24.4, -18), (27, -13)]), with: .color(ink.pale))
            body.fill(.box(3, -10.6, 34, 0.9), with: .color(ink.pale))
            body.fill(.box(19.4, -12.4, 0.7, 8.4), with: .color(ink.roof))
            body.fill(.box(16, -9, 2.4, 0.9), with: .color(ink.deep))
            body.fill(.box(-0.6, -5.4, 4, 1.4), with: .color(ink.slope))
            body.fill(.box(38, -5.4, 4, 1.4), with: .color(ink.slope))
            body.disc(CGPoint(x: 39, y: -8.6), 1.6, ink.pale)
            body.fill(.box(0.4, -9, 1.2, 2.4), with: .color(ink.roof))
            for center in [9.4, 31.4] {
                body.fill(
                    .easternAfricaDome(center, base: -3.4, width: 12, height: 6.4), with: .color(ink.roof))
                wheel(body, ink, center, turn: travel * 12.2)
            }
        }

        private static func wheel(_ context: GraphicsContext, _ ink: NativeCountryInk, _ center: Double, turn: Double) {
            let hub = CGPoint(x: center, y: -3.9)
            context.disc(hub, 4, ink.deep)
            context.disc(hub, 2.2, ink.pale)
            var spokes = Path()
            for index in 0..<2 {
                let angle = turn + Double(index) * .pi / 2
                spokes.move(to: CGPoint(x: hub.x - cos(angle) * 2, y: hub.y - sin(angle) * 2))
                spokes.addLine(to: CGPoint(x: hub.x + cos(angle) * 2, y: hub.y + sin(angle) * 2))
            }
            context.stroke(spokes, with: .color(ink.mid), lineWidth: 0.8)
        }
    }
#endif
