#if os(iOS)
    import SwiftUI

    enum NativeComorosScene {
        static let volcano: NativeCountryDrawing = { context, ink in
            context.fill(
                .polygon([
                    (62, 132), (84, 106), (106, 86), (124, 64), (136, 50), (144, 42), (149, 45), (162, 45), (168, 41),
                    (180, 50), (200, 66), (220, 78), (220, 132),
                ]), with: .color(ink.slope))
            context.fill(
                .polygon([
                    (149, 45), (162, 45), (168, 41), (180, 50), (200, 66), (220, 78), (220, 132), (150, 132),
                    (160, 100),
                    (154, 72), (158, 54),
                ]), with: .color(ink.mid))
            context.cloud(146, 24, width: 34, ink)
            context.fill(.hill(66...340, peak: CGPoint(x: 206, y: 52)), with: .color(ink.easternAfricaBush))
        }

        static let mosque: NativeCountryDrawing = { context, ink in
            context.palm(146, base: 100, height: 46, lean: -5, ink)
            context.palm(212, base: 90, height: 42, lean: 4, ink)
            context.wall(CGRect(x: 184, y: 52, width: 17, height: 30), ink)
            context.fill(.box(182.6, 50, 19.8, 2.4), with: .color(ink.pale))
            context.fill(.box(182.6, 68, 19.8, 1.6), with: .color(ink.slope))
            context.arches(CGRect(x: 186, y: 55, width: 13, height: 12), count: 2, ink.ridge)
            context.wall(CGRect(x: 187, y: 40, width: 11, height: 10), ink)
            context.arches(CGRect(x: 188.4, y: 42, width: 8, height: 7), count: 1, ink.ridge)
            context.dome(192.5, base: 40, width: 11, height: 9, ink.accent)
            context.fill(.box(192, 26, 1, 6), with: .color(ink.accent))
            context.wall(CGRect(x: 138, y: 80, width: 82, height: 34), ink)
            for index in 0..<14 {
                context.fill(.box(138 + Double(index) * 6, 77, 3, 4), with: .color(ink.pale))
            }
            context.arches(CGRect(x: 139, y: 84, width: 81, height: 11), count: 9, ink.ridge)
            context.arches(CGRect(x: 139, y: 99, width: 81, height: 15), count: 9, ink.ridge)
            context.fill(.box(136.6, 95.6, 84, 1.8), with: .color(ink.pale))
            context.fill(.box(136.6, 97.4, 84, 0.9), with: .color(ink.slope))
        }

        static let harbour: NativeCountryDrawing = { context, ink in
            context.fill(
                .polygon([(126, 122), (132, 113), (220, 113), (220, 122)]), with: .color(ink.deep))
            for (left, top) in [(136.0, 115.0), (152.0, 115.0), (168.0, 115.0), (184.0, 115.0), (200.0, 115.0)] {
                context.fill(.box(left, top, 11, 1.4), with: .color(ink.mid))
            }
            context.water(top: 118, from: 30, ink)
            context.ground(ink)
        }

        static func dhow(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let dhow = context.easternAfricaPlaced(40 + 50 * travel, 127)
            dhow.easternAfricaLine([(17, -6), (20, -40)], 1.4, ink.deep)
            var sail = Path()
            sail.move(to: CGPoint(x: 38, y: -13))
            sail.addLine(to: CGPoint(x: 9, y: -50))
            sail.addQuadCurve(to: CGPoint(x: 6, y: -13), control: CGPoint(x: 3, y: -28))
            sail.addQuadCurve(to: CGPoint(x: 38, y: -13), control: CGPoint(x: 22, y: -8))
            dhow.fill(sail, with: .color(ink.pale))
            var panel = dhow
            panel.clip(to: sail)
            panel.fill(.polygon([(9, -50), (18, -38), (16, -6), (0, -6), (0, -40)]), with: .color(ink.stone))
            dhow.easternAfricaLine([(39, -11.6), (8, -51)], 1.3, ink.deep)
            dhow.fill(
                .easternAfricaCurve([
                    (0, -10), (6, -7), (18, -5.6), (32, -7), (43, -12), (38, -4), (32, 0), (10, 0), (3, -3),
                ]), with: .color(ink.accent))
            dhow.fill(
                .polygon([(2.4, -6), (18, -4), (39.6, -6.6), (38, -4.4), (18, -2.4), (3, -4)]), with: .color(ink.roof))
        }
    }

    enum NativeMadagascarScene {
        static let sunset: NativeCountryDrawing = { context, ink in
            context.disc(CGPoint(x: 130, y: 88), 26, ink.haze)
            context.fill(
                .easternAfricaCurve([
                    (58, 122), (80, 113), (112, 110), (150, 112), (190, 108), (232, 110), (232, 130), (60, 130),
                ]), with: .color(ink.easternAfricaBush))
        }

        static let avenue: NativeCountryDrawing = { context, ink in
            for (center, height, width) in [
                (96.0, 46.0, 7.0), (112.0, 60.0, 9.0), (208.0, 72.0, 12.0), (136.0, 80.0, 12.5), (176.0, 100.0, 18.0),
            ] {
                baobab(context.easternAfricaPlaced(center, 124), CGSize(width: width, height: height), ink)
            }
        }

        private static func baobab(_ context: GraphicsContext, _ size: CGSize, _ ink: NativeCountryInk) {
            let half = size.width / 2, height = size.height, top = -height * 0.84
            for (side, rise, girth) in [
                (-1.7, 0.03, 0.2), (1.7, 0.04, 0.2), (-1.15, 0.12, 0.2), (1.1, 0.13, 0.2), (0.1, 0.15, 0.18),
            ] {
                let tip = (side * half * 1.5, top - rise * height)
                context.easternAfricaLine(
                    [(side * half * 0.4, top + 1), (side * half * 0.9, top - rise * height * 0.4), tip],
                    max(size.width * girth, 1), ink.roof)
                context.fill(
                    Path(
                        ellipseIn: CGRect(
                            x: tip.0 - half * 0.95, y: tip.1 - half * 0.62, width: half * 1.9, height: half * 0.95)),
                    with: .color(ink.leaf))
            }
            context.easternAfricaShade(
                .easternAfricaCurve([
                    (-half * 1.25, 0), (-half, -height * 0.12), (-half * 1.02, -height * 0.5), (-half * 0.72, top),
                    (0, top - 1), (half * 0.72, top), (half * 1.02, -height * 0.5), (half, -height * 0.12),
                    (half * 1.25, 0),
                ]), ink.easternAfricaClay, from: half * 0.2, ink.roof)
        }

        static let road: NativeCountryDrawing = { context, ink in
            context.fill(
                .polygon([(34, 132), (62, 121), (118, 118), (220, 117), (220, 132)]),
                with: .color(ink.easternAfricaStraw))
            context.fill(.polygon([(56, 125.4), (220, 121.6), (220, 122.8), (52, 126.6)]), with: .color(ink.roof))
            for (left, base) in [(82.0, 121.0), (124.0, 120.0), (156.0, 120.0), (194.0, 119.0)] {
                for blade in 0..<5 {
                    let root = left + Double(blade) * 1.8
                    context.fill(
                        .polygon([(root - 0.8, base), (root + 0.8, base), (root + Double(blade) - 2, base - 6)]),
                        with: .color(ink.leaf))
                }
            }
            context.ground(ink)
        }

        static func zebuCart(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let cart = context.easternAfricaPlaced(74 + 66 * travel, 129)
            let step = NativeEasternAfricaGait.step(travel, 1.8)
            cart.fill(.easternAfricaDome(-19, base: -13, width: 27, height: 13), with: .color(ink.accent))
            for post in 0..<5 { cart.fill(.box(-33 + Double(post) * 6.6, -21, 1.2, 8), with: .color(ink.deep)) }
            cart.fill(.box(-34, -18, 29.4, 1.2), with: .color(ink.deep))
            cart.fill(.box(-35, -13.6, 31, 2), with: .color(ink.deep))
            cart.easternAfricaLine([(-5, -12.6), (18, -17)], 1.2, ink.deep)
            let hub = CGPoint(x: -19, y: -8)
            cart.disc(hub, 8, ink.deep)
            cart.disc(hub, 6.4, ink.easternAfricaClay)
            for spoke in 0..<4 {
                let angle = travel * 9 + Double(spoke) * .pi / 4, reach = (cos(angle) * 7, sin(angle) * 7)
                cart.easternAfricaLine(
                    [(hub.x - reach.0, hub.y - reach.1), (hub.x + reach.0, hub.y + reach.1)], 0.9, ink.deep)
            }
            cart.disc(hub, 1.8, ink.deep)
            zebu(cart, ink, step)
        }

        private static func zebu(_ context: GraphicsContext, _ ink: NativeCountryInk, _ step: Double) {
            context.easternAfricaLegs([(5, -10, 2.8), (22, -10, 2.8)], step: step, ink.mid)
            context.fill(
                .easternAfricaCurve([
                    (0, -13), (2, -18), (9, -18.4), (14, -19), (16.4, -24), (20.6, -24), (22, -19.4), (26, -20.6),
                    (30, -20), (34.4, -15), (33, -13), (29, -14), (26, -8.4), (22, -7.4), (8, -8.4), (1, -9.6),
                ]), with: .color(ink.stone))
            context.easternAfricaLegs([(3, -10, 3), (20, -10, 3)], step: -step, ink.stone)
            context.easternAfricaLine([(28.6, -20), (27.4, -25), (30, -28.6)], 1.3, ink.deep)
            context.easternAfricaLine([(0.6, -16), (-1.6, -10), (-1, -6)], 1, ink.mid)
            context.disc(CGPoint(x: 30, y: -17.6), 0.8, ink.deep)
        }
    }
#endif
