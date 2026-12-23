#if os(iOS)
    import SwiftUI

    enum NativeVirginGordaScene {
        static let bay = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.haze, [(58, 108), (80, 98), (98, 92), (118, 96), (140, 86), (170, 92), (220, 84)])
            pen.land(ink.mid, [(74, 110), (92, 103), (108, 99), (126, 102), (150, 94), (220, 96)])
            pen.sea(ink.caribbeanLagoon, top: 105, from: 16)
            pen.swell(ink.slope, [(42, 109, 26), (76, 113, 34), (52, 121, 30), (100, 108.4, 22)])
            pen.ripples([(40, 112, 10), (64, 117, 14), (46, 125, 16), (98, 122, 12)])
        }

        static let boulders = NativeCaribbeanPen.layer { pen, ink in
            pen.coconut(150, base: 92, height: 58, lean: -13)
            pen.coconut(204, base: 60, height: 40, lean: 6)
            pen.grove([(132, 98, 26), (164, 70, 24), (212, 70, 30)])
            stack(pen)
            pen.shape(ink.deep, [(153, 122), (156, 92), (166, 80), (178, 78), (186, 92), (188, 122)])
            pen.shape(ink.caribbeanLagoon, [(157, 122), (163, 112), (180, 112), (185, 122)])
            pen.blob(
                ink.caribbeanMint, [(164, 112), (163, 103), (167, 95), (173, 93), (178, 100), (178, 112), (171, 113)])
            pen.boulder([
                (122, 118), (119, 102), (124, 86), (136, 75), (150, 74), (160, 84), (161, 102), (156, 119), (138, 123),
            ])
            grain(
                pen,
                [
                    [(129, 88), (126, 95), (127, 101)], [(141, 84), (139, 91), (143, 97), (141, 104)],
                    [(151, 104), (148, 110)],
                ])
            pen.boulder([
                (181, 120), (178, 102), (184, 84), (198, 72), (216, 72), (230, 84), (232, 108), (222, 124), (200, 125),
            ])
            grain(pen, [[(190, 92), (186, 100), (188, 107)], [(206, 84), (202, 91), (206, 98), (203, 106)]])
        }

        static let shore = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.caribbeanSand, [(98, 132), (118, 125.6), (140, 122.4), (166, 121), (194, 122), (220, 119)])
            pen.surf(94, 168, 125.4, height: 1.8)
            pen.land(ink.accent.mix(with: ink.pale, by: 0.45), [(150, 132), (176, 127.4), (198, 126.6), (220, 124)])
            for (across, width) in [(116.0, 17.0), (131.0, 11.0), (172.0, 20.0), (213.0, 26.0)] {
                pen.boulder([
                    (across - width * 0.5, 129.6), (across - width * 0.4, 125 - width * 0.16),
                    (across - width * 0.06, 122 - width * 0.24), (across + width * 0.36, 124 - width * 0.14),
                    (across + width * 0.52, 129.6),
                ])
            }
            pen.agave(192, base: 129.4, reach: 11)
            pen.context.ground(ink)
        }

        static func catamaran(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let sway = 1.6 * sin(travel * 3 * .pi)
            let sea = NativeCaribbeanPen(context: context, ink: ink).moved(46 + 37 * travel, 117.4)
            sea.surf(-34 - 10 * travel, -18, 1.4, height: 1.2)
            let pen = sea.moved(0, 0, scale: 0.92, turn: sway)
            pen.shape(ink.stone, [(-12, -3), (-12, -9), (30, -11.4), (36, -11.6), (31, -2.6), (-10, -2)])
            pen.shape(ink.accent, [(26, -9), (34.8, -9.4), (34, -7.8), (26, -7.4)])
            pen.shape(ink.deep, [(11, -6), (22, -6.6), (28.4, -10.6), (18, -10.4)])
            rig(pen, ink)
            pen.shape(ink.pale, [(-14, -7), (-11, -14.4), (5, -14.4), (12.5, -7)])
            pen.shape(ink.deep, [(-10.8, -12.8), (4.4, -12.8), (9, -8.6), (-12.4, -8.6)])
            for post in [-6.6, -1.4, 3.6] { pen.box(ink.pale, post, -13, 1, 4.6) }
            pen.box(ink.stone, -23, -17, 13, 1.5)
            for post in [-22.0, -16.0] { pen.box(ink.ridge, post, -16, 0.9, 9.4) }
            pen.shape(ink.pale, [(-25, -3), (-23, -7.4), (19, -7.4), (24.6, -8), (20.6, 0.8), (-21, 1), (-25, -0.6)])
            pen.shape(ink.stone, [(-25, -0.8), (21.8, -1.2), (21, 0.8), (-21, 1)])
            pen.shape(ink.accent, [(-24.2, -5), (23.2, -5.4), (22.6, -3.8), (-24.8, -3.4)])
            for port in [-9.0, 0.0, 9.0] { pen.bar(ink.deep, port, -2.9, 5, 1.2) }
            sea.surf(-22, 22, 1.8, height: 1.5)
        }

        private static func rig(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            let main = Path.polygon([(1, -61), (-5.6, -56), (-12.6, -40), (-18.6, -18.6), (1, -17.6)])
            pen.fill(ink.pale, main)
            pen.within(main).shape(ink.stone, [(-20, -30), (1, -28.6), (1, -17), (-20, -17)])
            for level in [-50.0, -41.0, -32.0, -24.4] {
                pen.within(main).wire(ink.mid, 0.8, [(-20, level + 1), (1, level)])
            }
            pen.shape(ink.accent, [(3.6, -57), (13.6, -34), (25.4, -10), (5, -15)])
            pen.shape(ink.caribbeanCoral, [(4.8, -21), (20.2, -20.6), (25.4, -10), (5, -15)])
            pen.wire(ink.ridge, 0.7, [(3.2, -60), (27, -9.4)])
            pen.box(ink.ridge, 1.2, -63, 1.5, 49)
            pen.wire(ink.ridge, 1.3, [(2, -17), (-19, -18)])
        }

        private static func stack(_ pen: NativeCaribbeanPen) {
            pen.boulder([
                (150, 74), (152, 56), (164, 45), (182, 42), (198, 48), (206, 62), (202, 78), (184, 84), (164, 83),
            ])
            grain(pen, [[(162, 54), (158, 61), (160, 67)], [(182, 50), (178, 57), (183, 64), (181, 70)]])
            pen.boulder([(196, 78), (200, 64), (212, 58), (228, 62), (232, 80), (214, 88)])
        }

        private static func grain(_ pen: NativeCaribbeanPen, _ lines: [[(Double, Double)]]) {
            for line in lines { pen.line(pen.ink.slope.mix(with: pen.ink.mid, by: 0.5), 0.9, line) }
        }
    }
#endif
