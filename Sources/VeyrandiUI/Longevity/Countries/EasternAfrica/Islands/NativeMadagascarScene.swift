#if os(iOS)
    import SwiftUI

    enum NativeMadagascarScene {
        static let sunset: NativeCountryDrawing = { context, ink in
            context.disc(CGPoint(x: 118, y: 84), 24, ink.haze)
            context.fill(
                .easternAfricaCurve([
                    (44, 128), (66, 116), (92, 112), (120, 109), (150, 111), (190, 107), (234, 109), (234, 132),
                    (120, 134),
                ]), with: .color(ink.easternAfricaBush))
            context.easternAfricaCrown([(150, 109, 4), (157, 106, 5), (164, 109, 4)], ink)
            context.easternAfricaCrown([(200, 107, 4), (207, 104, 5), (214, 107, 4)], ink)
        }

        static let avenue: NativeCountryDrawing = { context, ink in
            for (center, height, width) in [
                (92.0, 42.0, 6.4), (107.0, 58.0, 8.6), (207.0, 74.0, 11.6), (131.0, 82.0, 12.4), (170.0, 106.0, 18.0),
            ] {
                baobab(context.easternAfricaPlaced(center, 124), CGSize(width: width, height: height), ink)
            }
        }

        private static func baobab(_ context: GraphicsContext, _ size: CGSize, _ ink: NativeCountryInk) {
            let half = size.width / 2, height = size.height, top = -height * 0.84
            for (index, limb) in [
                (-2.5, 0.05), (2.4, 0.06), (-1.7, 0.1), (1.8, 0.11), (-0.8, 0.14), (0.9, 0.145), (0.1, 0.16),
            ].enumerated() {
                let tip = (limb.0 * half, top - limb.1 * height)
                context.easternAfricaLine(
                    [(limb.0 * half * 0.24, top + 2), (limb.0 * half * 0.62, top - limb.1 * height * 0.34), tip],
                    max(size.width * 0.13, 0.9), ink.roof)
                context.easternAfricaUmbrella(
                    tip.0, tip.1 - half * 0.5, width: half * (index.isMultiple(of: 2) ? 1.9 : 1.6), ink)
            }
            let trunk = Path.easternAfricaCurve([
                (-half * 1.5, 1), (-half * 1.04, -height * 0.08), (-half, -height * 0.3),
                (-half * 1.02, -height * 0.56),
                (-half * 0.7, top), (0, top - 1), (half * 0.7, top), (half * 1.02, -height * 0.56),
                (half, -height * 0.3), (half * 1.04, -height * 0.08), (half * 1.5, 1),
            ])
            context.easternAfricaShade(trunk, ink.easternAfricaClay, from: half * 0.2, ink.roof)
            guard size.width > 8 else { return }
            for (level, shift, length) in [
                (0.16, -0.62, 0.7), (0.34, -0.4, 0.5), (0.52, -0.66, 0.6), (0.7, -0.3, 0.5),
            ] {
                context.fill(
                    .box(half * shift, -height * level, half * length, 1), with: .color(ink.roof))
            }
            for level in [0.24, 0.44, 0.62] {
                context.fill(
                    .box(half * 0.4, -height * level, half * 0.4, 1),
                    with: .color(ink.roof.mix(with: ink.deep, by: 0.3)))
            }
        }

        static let road: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([
                    (28, 140), (58, 124), (104, 119), (160, 118.6), (234, 117), (234, 140), (120, 144),
                ]),
                with: .color(ink.easternAfricaStraw))
            context.fill(.polygon([(52, 126), (220, 121.6), (220, 123.2), (46, 128)]), with: .color(ink.roof))
            for (center, base, height) in [
                (84.0, 122.0, 6.0), (150.0, 121.0, 8.0), (190.0, 120.0, 7.0), (214.0, 129.0, 9.0),
            ] {
                context.easternAfricaGrass(center, base: base, height: height, ink.leaf)
            }
            context.ground(ink)
        }

        static func zebuCart(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let cart = context.easternAfricaPlaced(74 + 58 * travel, 129, scale: 0.96), distance = 58 * travel / 0.96
            cart.fill(
                .easternAfricaCurve([(-33, -14), (-31, -22), (-25, -26), (-17, -27), (-10, -24), (-6, -18), (-5, -14)]),
                with: .color(ink.accent))
            for (start, end) in [
                ((-30.0, -20.0), (-26.0, -24.0)), ((-22.0, -20.0), (-17.0, -25.0)), ((-13.0, -18.0), (-9.0, -22.0)),
            ] {
                cart.easternAfricaLine([start, end], 0.9, ink.roof)
            }
            for post in 0..<5 { cart.fill(.box(-33 + Double(post) * 6.6, -22, 1.3, 9), with: .color(ink.deep)) }
            cart.fill(.box(-34, -18.6, 29.4, 1.3), with: .color(ink.deep))
            cart.fill(.box(-35, -13.6, 31, 2.2), with: .color(ink.roof.mix(with: ink.deep, by: 0.5)))
            cart.easternAfricaLine([(-5, -12.6), (19, -21)], 1.3, ink.deep)
            let hub = CGPoint(x: -19, y: -8.4)
            cart.disc(hub, 8.4, ink.deep)
            cart.disc(hub, 6.8, ink.easternAfricaClay)
            for spoke in 0..<4 {
                let angle = distance / 8.4 + Double(spoke) * .pi / 4, reach = (cos(angle) * 7.4, sin(angle) * 7.4)
                cart.easternAfricaLine(
                    [(hub.x - reach.0, hub.y - reach.1), (hub.x + reach.0, hub.y + reach.1)], 0.9, ink.deep)
            }
            cart.disc(hub, 2, ink.deep)
            let cattle = NativeEasternAfricaCattle(coat: ink.stone, spot: ink.slope, hump: 6)
            cattle.draw(cart, ink, distance: distance + 3)
            for side in [-1.0, 1.0] {
                let root = 29.6
                cart.fill(
                    Path {
                        $0.move(to: CGPoint(x: root, y: -24.8))
                        $0.addCurve(
                            to: CGPoint(x: root + side * 4.6, y: -39), control1: CGPoint(x: root + side * 7, y: -27),
                            control2: CGPoint(x: root + side * 7.6, y: -34))
                        $0.addCurve(
                            to: CGPoint(x: root, y: -27.4), control1: CGPoint(x: root + side * 4.8, y: -33),
                            control2: CGPoint(x: root + side * 4, y: -29))
                    }, with: .color(ink.deep))
            }
            cattle.face(cart, ink)
            cart.fill(.polygon([(20.6, -28), (23, -28.4), (25, -20.4), (22.8, -19.8)]), with: .color(ink.roof))
        }
    }
#endif
