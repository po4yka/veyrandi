#if os(iOS)
    import SwiftUI

    enum NativeSaintLuciaScene {
        static let pitons = NativeCaribbeanPen.layer { pen, ink in
            let gros = Path.caribbeanLand([
                (126, 132), (142, 100), (156, 70), (168, 48), (180, 40), (192, 44), (204, 62), (220, 88),
            ])
            pen.fill(ink.slope, gros)
            pen.within(gros).shape(
                ink.mid, [(182, 36), (180, 58), (188, 72), (182, 94), (190, 132), (220, 132), (220, 36)])
            let petit = Path.caribbeanLand([
                (62, 132), (80, 112), (94, 84), (103, 50), (111, 24), (117, 16), (124, 20), (133, 46), (144, 78),
                (158, 104), (182, 122),
            ])
            pen.fill(ink.mid, petit)
            let inner = pen.within(petit)
            inner.shape(
                ink.ridge, [(118, 12), (116, 36), (124, 58), (118, 84), (128, 104), (126, 132), (190, 132), (190, 12)])
            inner.shape(ink.stone, [(111, 24), (115, 34), (110, 54), (113, 70), (103, 82), (100, 70), (104, 48)])
            inner.shape(ink.mid, [(128, 44), (134, 60), (131, 78), (140, 92), (134, 74), (138, 66)])
            inner.land(
                ink.leaf,
                [(56, 132), (78, 108), (92, 104), (104, 90), (114, 100), (128, 92), (142, 102), (160, 106), (190, 120)])
            pen.within(gros).land(ink.leaf, [(140, 118), (156, 100), (172, 104), (188, 92), (204, 98), (220, 90)])
        }

        static let town = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.caribbeanShade, [(104, 132), (128, 116), (156, 110), (188, 108), (220, 102)])
            for (index, place) in [(148.0, 106.0), (166.0, 103.0), (184.0, 105.0), (203.0, 101.0)].enumerated() {
                let frame = CGRect(x: place.0, y: place.1, width: 15, height: 14)
                pen.context.wall(frame, ink)
                pen.context.gable(frame, height: 8, index % 2 == 0 ? ink.roof : ink.ridge)
                pen.context.windows(frame.insetBy(dx: 1, dy: 2), columns: 2, rows: 1, ink.deep)
            }
        }

        static let shore = NativeCaribbeanPen.layer { pen, ink in
            pen.shape(ink.caribbeanSand, [(118, 122), (140, 115), (220, 114), (220, 122)])
            pen.context.palm(210, base: 118, height: 48, lean: -8, ink)
            pen.context.palm(196, base: 118, height: 32, lean: -6, ink)
            pen.context.water(top: 118, from: 26, ink)
            pen.context.ground(ink)
        }

        static func yacht(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeCountryTraffic.sail(&context, ink, CGPoint(x: 44 + 80 * travel, y: 127))
        }
    }

    enum NativeMartiniqueScene {
        static let coast = NativeCaribbeanPen.layer { pen, ink in
            pen.context.sun(CGPoint(x: 112, y: 52), radius: 16, ink)
            pen.land(
                ink.slope,
                [(40, 132), (58, 114), (72, 106), (84, 100), (96, 104), (112, 94), (130, 98), (180, 92), (220, 84)])
            pen.land(ink.leaf, [(172, 132), (188, 112), (204, 104), (220, 100)])
        }

        static let rock = NativeCaribbeanPen.layer { pen, ink in
            let stack = Path.polygon([
                (110, 124), (114, 104), (122, 92), (125, 72), (134, 60), (138, 44), (148, 34), (158, 23), (170, 20),
                (180, 28), (186, 44), (196, 56), (200, 78), (208, 94), (212, 124),
            ])
            pen.fill(ink.ridge, stack)
            let inner = pen.within(stack)
            for points in [
                [
                    (158.0, 23.0), (148.0, 34.0), (138.0, 44.0), (134.0, 60.0), (143.0, 66.0), (150.0, 48.0),
                    (160.0, 40.0),
                ],
                [(125.0, 72.0), (134.0, 60.0), (143.0, 66.0), (138.0, 88.0), (126.0, 100.0), (114.0, 104.0)],
                [(114.0, 104.0), (126.0, 100.0), (134.0, 112.0), (130.0, 124.0), (110.0, 124.0)],
            ] { inner.shape(ink.stone, points) }
            inner.shape(
                ink.mid, [(160, 40), (150, 48), (143, 66), (138, 88), (150, 100), (160, 82), (156, 62), (166, 50)])
            inner.shape(ink.mid, [(134, 112), (150, 100), (164, 108), (160, 124), (130, 124)])
            inner.shape(ink.mid, [(178, 50), (186, 66), (182, 86), (192, 104), (188, 84), (194, 70)])
            inner.shape(ink.deep, [(166, 124), (168, 110), (174, 105), (180, 111), (182, 124)])
            inner.shape(
                ink.leaf, [(140, 40), (158, 18), (184, 18), (190, 54), (180, 40), (172, 44), (164, 34), (150, 42)])
            for (across, level, width) in [
                (134.0, 62.0, 14.0), (194.0, 60.0, 18.0), (201.0, 84.0, 16.0), (118.0, 98.0, 16.0), (162.0, 60.0, 11.0),
                (180.0, 88.0, 12.0), (148.0, 84.0, 9.0),
            ] { inner.oval(ink.leaf, across, level, width, width * 0.46) }
        }

        static let sea = NativeCaribbeanPen.layer { pen, ink in
            pen.sea(ink.mid, top: 114, from: 16)
            for (across, width) in [(118.0, 28.0), (146.0, 30.0), (178.0, 34.0), (208.0, 26.0)] {
                pen.oval(ink.pale, across, 114.4, width, 4)
            }
            pen.ripples([(40, 119, 14), (92, 125, 18), (150, 121, 18), (188, 125, 16)])
            pen.context.ground(ink)
        }

        static func yole(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(46 + 60 * travel, 127.4, turn: 2.4 * sin((1 - travel) * 8))
            let sail = Path.polygon([(24, -10), (22.4, -41), (46, -48), (50, -13)])
            pen.fill(ink.pale, sail)
            pen.within(sail).shape(ink.accent, [(20, -26), (52, -34), (52, -50), (20, -44)])
            pen.within(sail).shape(ink.roof, [(20, -26), (52, -34), (52, -28), (20, -20)])
            let mizzen = Path.polygon([(5, -10), (4, -32), (18.6, -37), (21, -11)])
            pen.fill(ink.pale, mizzen)
            pen.within(mizzen).shape(ink.leaf, [(0, -20), (24, -26), (24, -40), (0, -34)])
            pen.wire(ink.deep, 1.3, [(24, -5), (22.2, -42)])
            pen.wire(ink.deep, 1.1, [(5, -5), (3.8, -33)])
            for start in [6.0, 15.0, 27.0] { pen.wire(ink.deep, 1, [(start, -6), (start - 9, -13)]) }
            pen.blob(ink.roof, [(-4, -8), (12, -6.4), (30, -6.8), (50, -10), (42, -2), (22, 0.6), (2, -1)])
            pen.line(ink.pale, 1, [(0, -5), (14, -3.4), (30, -3.8), (44, -6)])
        }
    }
#endif
