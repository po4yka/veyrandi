#if os(iOS)
    import SwiftUI

    enum NativeSaintKittsScene {
        static let peak = NativeCaribbeanPen.layer { pen, ink in
            let cone = Path.caribbeanLand([
                (52, 124), (72, 108), (88, 88), (102, 66), (114, 50), (121, 47), (126, 51), (132, 48), (144, 62),
                (158, 82),
                (176, 98), (220, 108),
            ])
            pen.fill(ink.slope, cone)
            let face = pen.within(cone)
            face.shape(ink.mid, [(124, 44), (128, 66), (120, 80), (134, 98), (128, 132), (220, 132), (220, 44)])
            face.shape(ink.stone, [(106, 60), (116, 48), (119, 54), (112, 72), (100, 84), (96, 80)])
            face.shape(ink.ridge, [(134, 52), (146, 72), (142, 86), (154, 98), (158, 88), (146, 64)])
            pen.canopy(
                CGRect(x: 92, y: 36, width: 46, height: 18), dark: ink.haze, body: ink.haze, light: ink.pale)
            pen.canopy(CGRect(x: 122, y: 46, width: 26, height: 11), dark: ink.stone, body: ink.haze, light: ink.pale)
        }

        static let fortress = NativeCaribbeanPen.layer { pen, ink in
            let hill = Path.caribbeanLand([
                (62, 118), (92, 110), (118, 102), (136, 90), (150, 76), (164, 68), (186, 66), (220, 66),
            ])
            pen.fill(ink.leaf, hill)
            pen.within(hill).shape(
                ink.caribbeanShade, [(178, 64), (164, 84), (174, 98), (158, 132), (220, 132), (220, 64)])
            pen.within(hill).line(
                ink.caribbeanSand, 1.8, [(176, 72), (158, 78), (172, 85), (150, 92), (160, 99), (130, 105)])
            citadel(pen, ink)
            pen.grove([(120, 108, 22), (142, 104, 22), (190, 84, 20), (213, 88, 24), (186, 104, 26), (212, 108, 28)])
        }

        static let railway = NativeCaribbeanPen.layer { pen, ink in
            pen.shape(ink.caribbeanShade, [(18, 132), (36, 113), (92, 113), (100, 132)])
            pen.shape(ink.leaf, [(18, 132), (36, 113), (56, 113), (44, 132)])
            pen.shape(ink.caribbeanLagoon, [(92, 132), (108, 124), (176, 124), (186, 132)])
            pen.ripples([(116, 127, 12), (146, 126, 14)])
            pen.shape(ink.caribbeanShade, [(176, 132), (186, 113), (220, 113), (220, 132)])
            for across in stride(from: 40.0, to: 92, by: 5.4) {
                for (tip, rise, color) in [
                    (-3.6, 11.0, ink.leaf), (0.4, 15.0, ink.caribbeanLeaf), (4.0, 10.0, ink.leaf),
                ] {
                    pen.shape(color, [(across - 1, 111), (across + tip, 111 - rise), (across + 1.2, 111)])
                }
            }
            for pier in [104.0, 131.0, 158.0] {
                pen.shape(ink.stone, [(pier - 3, 116), (pier + 3, 116), (pier + 5, 129), (pier - 5, 129)])
                pen.shape(ink.slope, [(pier + 0.6, 116), (pier + 3, 116), (pier + 5, 129), (pier + 1, 129)])
                pen.surf(pier - 6, pier + 7, 128, height: 1)
            }
            pen.box(ink.mid, 90, 112.4, 98, 1.6)
            pen.box(ink.mid, 94, 119.4, 90, 1.4)
            for bay in stride(from: 95.0, to: 180, by: 9) {
                pen.wire(ink.mid, 1, [(bay, 113), (bay + 4.5, 120), (bay + 9, 113)])
                pen.box(ink.mid, bay - 0.5, 113, 1, 7)
            }
            for sleeper in stride(from: 38.0, to: 220, by: 4) { pen.box(ink.ridge, sleeper, 111, 2, 1.8) }
            pen.box(ink.roof, 34, 109.8, 186, 1.3)
            pen.context.ground(ink)
        }

        private static func citadel(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.box(ink.slope, 176, 28, 18, 20)
            pen.box(ink.mid, 187, 28, 7, 20)
            pen.box(ink.pale, 174.4, 26.4, 21, 2.4)
            pen.quoins(ink.pale, 176, 30, 14, side: 1)
            pen.box(ink.deep, 180, 33, 4, 5)
            let front = Path.polygon([(160, 72), (166, 45), (198, 42), (202, 72)])
            let side = Path.polygon([(202, 72), (198, 42), (220, 46), (220, 72)])
            pen.fill(ink.mid, front)
            pen.within(front).stones(ink.slope, CGRect(x: 160, y: 47, width: 42, height: 24), course: 3.4, block: 5.4)
            pen.fill(ink.ridge, side)
            pen.within(side).stones(ink.mid, CGRect(x: 202, y: 48, width: 18, height: 22), course: 3.4, block: 5.4)
            pen.shape(ink.pale, [(165, 47), (165.4, 43.6), (198, 40.4), (220, 44.4), (220, 47.6), (198, 43.6)])
            pen.shape(ink.pale, [(160, 72), (165.4, 47), (168, 47), (163, 72)])
            pen.shape(ink.pale, [(200, 72), (196.8, 43.6), (199.8, 43.6), (203.6, 72)])
            pen.arches(ink.pale, [168.6, 178.4, 188.2], CGRect(x: 0, y: 51.6, width: 7.4, height: 14.4))
            pen.arches(ink.deep, [169.8, 179.6, 189.4], CGRect(x: 0, y: 53, width: 5, height: 13))
            pen.arches(ink.deep, [206, 214], CGRect(x: 0, y: 54, width: 4.4, height: 11))
        }

        static func train(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink).moved(28 + 82 * travel, 109.8)
            let roll = travel * 82 / 2.2
            for car in 0..<2 {
                coach(pen.moved(Double(car) * 38.6, 0.25 * sin(travel * 20 * .pi + Double(car) * 2)), ink, roll)
            }
            let cab = pen.moved(77.4, 0.25 * sin(travel * 20 * .pi + 4))
            cab.box(ink.ridge, -1.6, -4.4, 27, 1.8)
            cab.shape(ink.pale, [(0, -19), (12, -19), (13, -12.6), (22.6, -11.6), (24, -4), (0, -4)])
            cab.shape(ink.leaf, [(0, -8), (23.4, -8), (24, -4), (0, -4)])
            cab.box(ink.accent, 0, -9.2, 23.2, 1.5)
            cab.shape(ink.roof, [(17.4, -12.2), (22.6, -11.6), (24, -4), (17.4, -4)])
            cab.box(ink.pale, 17.4, -8.6, 6, 1.4)
            cab.shape(ink.roof, [(-1.4, -20.8), (13, -20.8), (14.4, -18.8), (-1.4, -18.8)])
            cab.boxes(ink.deep, [2, 7.4], CGRect(x: 0, y: -17.4, width: 3.8, height: 5))
            cab.box(ink.ridge, 14.4, -16, 2.2, 3.4)
            cab.oval(ink.pale, 22.4, -10, 2.2, 2.4)
            wheels(cab, ink, [4, 10.6, 18], roll)
        }

        private static func coach(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, _ roll: Double) {
            pen.box(ink.ridge, -1.6, -4.4, 40, 1.6)
            pen.box(ink.pale, 0, -17, 36, 8.4)
            pen.box(ink.accent, 0, -9.4, 36, 1.5)
            pen.box(ink.leaf, 0, -8, 36, 4)
            pen.arches(
                ink.deep, Array(stride(from: 2.0, to: 34, by: 5.6)), CGRect(x: 0, y: -15.6, width: 3.8, height: 5.6)
            )
            pen.box(ink.stone, -0.8, -18.2, 37.6, 1.3)
            pen.boxes(
                ink.leaf, Array(stride(from: 0.0, to: 36, by: 3.2)), CGRect(x: 0, y: -21.4, width: 0.9, height: 3.2)
            )
            pen.box(ink.leaf, 0, -22, 36, 0.9)
            pen.boxes(ink.pale, [0, 8.6, 17.4, 26, 34.8], CGRect(x: 0, y: -27, width: 1.2, height: 9))
            pen.shape(ink.pale, [(-1.8, -26.4), (0, -28.8), (36, -28.8), (37.8, -26.4)])
            pen.box(ink.accent, -1.8, -26.8, 39.6, 1)
            wheels(pen, ink, [5, 10.6, 25.4, 31], roll)
        }

        private static func wheels(
            _ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, _ places: [Double], _ roll: Double
        ) {
            var tyres = Path(), hubs = Path()
            for across in places {
                tyres.addEllipse(in: CGRect(x: across - 2.2, y: -4.4, width: 4.4, height: 4.4))
                hubs.addEllipse(
                    in: CGRect(
                        x: across + cos(roll) * 0.9 - 0.6, y: -2.2 + sin(roll) * 0.9 - 0.6, width: 1.2, height: 1.2))
            }
            pen.fill(ink.deep, tyres)
            pen.fill(ink.stone, hubs)
        }
    }
#endif
