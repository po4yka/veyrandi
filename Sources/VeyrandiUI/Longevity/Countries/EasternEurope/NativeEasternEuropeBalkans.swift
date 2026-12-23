#if os(iOS)
    import SwiftUI

    enum NativeMacedoniaScene {
        static let shore: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.sun(CGPoint(x: 112, y: 42), radius: 14, ink)
            brush.land(ink.slope, [(46, 131), (80, 100), (116, 82), (164, 60), (198, 48), (220, 54)])
            brush.land(ink.mid, [(30, 131), (64, 112), (104, 104), (150, 106), (200, 108)])
        }

        static let church: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            for (center, height) in [(125.0, 28.0), (132.0, 38.0), (208.0, 44.0), (216.0, 34.0)] {
                context.cypress(center, base: 92, height: height, ink)
            }
            brush.block(ink.pale, 142, 66, 54, 26)
            brush.shape(ink.roof, [(139, 67), (145, 59), (193, 59), (199, 67)])
            brush.block(ink.pale, 157, 56, 24, 36)
            brush.shape(ink.pale, [(157, 57), (169, 44), (181, 57)])
            brush.shape(ink.roof, [(153, 59), (169, 41), (185, 59), (180, 59), (169, 46.6), (158, 59)])
            for top in [71.0, 76.0, 81.0] { brush.box(ink.roof, 142, top, 54, 1) }
            brush.block(ink.pale, 159, 30, 20, 17)
            context.arches(CGRect(x: 159, y: 34, width: 20, height: 11), count: 4, ink.deep)
            brush.cone(ink.roof, 169, 31, 26, 15)
            for index in 0..<5 {
                let left = 156 + Double(index) * 5.2
                brush.shape(ink.roof, [(left, 30.6), (left + 5.2, 30.6), (left + 2.6, 34)])
            }
            brush.box(ink.accent, 168.5, 10, 1, 6.4)
            brush.box(ink.accent, 166.8, 11.8, 4.4, 1)
            context.arches(CGRect(x: 162, y: 60, width: 14, height: 9), count: 2, ink.deep)
            context.arches(CGRect(x: 164, y: 80, width: 10, height: 12), count: 1, ink.deep)
            for left in [147.0, 188.0] { brush.box(ink.deep, left, 77, 2.4, 6) }
        }

        static let lake: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(
                ink.ridge,
                [(84, 132), (94, 114), (104, 108), (108, 94), (122, 91), (140, 92), (170, 91), (220, 90), (220, 132)])
            brush.shape(
                ink.mid,
                [(108, 94), (122, 91), (140, 92), (134, 102), (124, 98), (116, 110), (104, 108)])
            brush.shape(ink.mid, [(158, 91.4), (200, 90.4), (192, 102), (182, 97), (172, 108), (164, 100)])
            for (center, height) in [(150.0, 14.0), (206.0, 18.0), (144.0, 11.0)] {
                context.tree(center, base: 104, height: height, ink)
            }
            context.water(top: 115, from: 18, ink)
            brush.shape(ink.ridge, [(134, 122), (140, 116), (150, 114), (162, 116), (170, 122)])
            context.ground(ink)
        }

        static func boat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeCountryTraffic.boat(&context, ink, CGPoint(x: 32 + 58 * travel, y: 126))
        }
    }

    enum NativeKosovoScene {
        static let range: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(
                ink.slope,
                [
                    (34, 132), (58, 92), (74, 72), (86, 78), (108, 34), (118, 42), (136, 12), (154, 38), (166, 30),
                    (190, 62), (204, 54), (220, 70), (220, 132),
                ])
            brush.shape(
                ink.mid,
                [
                    (136, 12), (154, 38), (166, 30), (190, 62), (204, 54), (220, 70), (220, 132), (140, 132), (152, 90),
                    (138, 66), (142, 40),
                ])
            brush.shape(
                ink.pale,
                [
                    (98, 54), (108, 34), (118, 42), (136, 12), (154, 38), (166, 30), (178, 46), (168, 44), (160, 52),
                    (150, 44), (142, 58), (134, 40), (124, 56), (114, 48), (106, 58),
                ])
            brush.shape(
                ink.pale.mix(with: ink.mid, by: 0.25),
                [
                    (136, 12), (154, 38), (166, 30), (178, 46), (168, 44), (160, 52), (150, 44), (142, 58), (139, 46),
                    (142, 36),
                ])
        }

        static let meadow: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(ink.ridge, [(22, 131), (62, 108), (110, 96), (160, 94), (220, 86)])
            for (center, base, height) in [
                (74.0, 112.0, 22.0), (84.0, 110.0, 30.0), (97.0, 108.0, 24.0), (110.0, 107.0, 34.0),
                (122.0, 106.0, 26.0),
                (206.0, 104.0, 36.0), (217.0, 104.0, 28.0),
            ] { context.conifer(center, base: base, height: height, ink) }
            brush.land(ink.leaf, [(14, 131), (60, 121), (120, 114), (170, 112), (220, 110)])
        }

        static let kulla: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.box(ink.stone, 190, 108, 30, 22)
            brush.box(ink.roof, 188, 105, 32, 3.4)
            context.wall(CGRect(x: 144, y: 58, width: 46, height: 72), ink)
            for step in 0..<9 {
                let top = 78 + Double(step) * 5.6, reach = step.isMultiple(of: 2) ? 5.0 : 3.0
                brush.box(ink.stone, 144, top, reach, 2.8)
                brush.box(ink.pale, 190 - reach, top, reach, 2.8)
            }
            brush.shape(ink.roof, [(138, 59), (158, 43), (176, 43), (196, 59)])
            brush.shape(brush.shade(ink.roof), [(173, 59), (170, 43), (176, 43), (196, 59)])
            context.arches(CGRect(x: 145, y: 63, width: 44, height: 11), count: 5, ink.deep)
            brush.box(ink.ridge, 141, 73, 52, 3)
            for left in [143.0, 152.4, 161.8, 171.2, 180.6, 190.0] { brush.box(ink.ridge, left, 76, 1.6, 3) }
            for (left, top) in [(155.0, 88.0), (176.0, 88.0), (155.0, 103.0), (176.0, 103.0)] {
                brush.box(ink.deep, left, top, 2.4, 6)
            }
            brush.shape(ink.stone, [(158, 130), (158, 114), (176, 114), (176, 130)])
            context.arches(CGRect(x: 157, y: 116, width: 20, height: 14), count: 1, ink.deep)
            context.ground(ink)
        }

        static func sheep(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, place) in [(0.0, 0.0), (17.0, -3.4), (33.0, 0.4), (49.0, -2.4)].enumerated() {
                let bob = 0.7 * sin(travel * 30 + Double(index) * 2)
                let brush = NativeEasternEuropeBrush(context, ink)
                    .moved(32 + 42 * travel + place.0, 128.6 + place.1 + bob * 0.4)
                for left in [2.4, 5.0, 9.0, 11.4] { brush.box(ink.deep, left, -4, 1.1, 4) }
                brush.oval(ink.pale, 0, -11, 8, 8)
                brush.oval(ink.pale, 4, -12, 8, 9)
                brush.oval(ink.pale, 7.6, -10.8, 7.4, 7.6)
                brush.oval(ink.deep, 12.6, -11.6 + bob, 5.4, 4.2)
                brush.oval(ink.pale, 11.4, -13 + bob, 3.8, 3.4)
            }
        }
    }
#endif
