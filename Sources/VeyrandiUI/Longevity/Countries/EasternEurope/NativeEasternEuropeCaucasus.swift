#if os(iOS)
    import SwiftUI

    enum NativeArmeniaScene {
        static let ararat: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(
                ink.slope,
                [
                    (26, 132), (56, 96), (76, 62), (86, 47), (91, 47), (100, 60), (116, 72), (134, 46), (148, 22),
                    (158, 11),
                    (168, 9), (176, 14), (190, 34), (206, 54), (220, 66), (220, 132),
                ])
            brush.shape(
                ink.mid,
                [
                    (168, 9), (176, 14), (190, 34), (206, 54), (220, 66), (220, 110), (150, 110), (168, 80), (160, 58),
                    (172, 40), (164, 24),
                ])
            brush.shape(ink.mid, [(91, 47), (100, 60), (116, 72), (108, 96), (90, 96), (96, 74), (88, 60)])
            brush.shape(
                ink.pale,
                [
                    (134, 46), (148, 22), (158, 11), (168, 9), (176, 14), (190, 34), (194, 39), (184, 38), (180, 50),
                    (172, 40), (164, 56), (157, 42), (148, 54), (143, 44),
                ])
            brush.shape(
                ink.pale.mix(with: ink.mid, by: 0.25),
                [(168, 9), (176, 14), (190, 34), (194, 39), (184, 38), (180, 50), (172, 40), (164, 24)])
            brush.shape(ink.pale, [(80, 56), (86, 47), (91, 47), (96, 54), (91, 54), (88, 59), (85, 54)])
        }

        static let monastery: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(ink.mid, [(24, 131), (60, 110), (110, 102), (160, 104), (220, 96)])
            brush.shape(
                ink.ridge,
                [(94, 132), (108, 112), (120, 104), (134, 98), (206, 98), (214, 106), (220, 110), (220, 132)])
            brush.rampart(ink.stone, (122, 92), (212, 92), height: 14)
            brush.block(ink.pale, 126, 78, 16, 26)
            brush.shape(ink.roof, [(124, 79), (134, 70), (144, 79)])
            brush.box(ink.deep, 131.4, 83, 2.4, 6)
            brush.block(ink.pale, 149, 72, 42, 30)
            brush.shape(ink.roof, [(146, 73), (153, 64), (187, 64), (194, 73)])
            brush.block(ink.pale, 160, 64, 20, 38)
            brush.shape(ink.pale, [(160, 65), (170, 56), (180, 65)])
            brush.shape(ink.roof, [(157, 67), (170, 54), (183, 67), (179, 67), (170, 58.4), (161, 67)])
            brush.block(ink.pale, 162, 42, 16, 15)
            for left in [163.6, 167.6, 171.6, 175.0] { brush.box(ink.deep, left, 46, 1.7, 7) }
            brush.box(ink.stone, 161, 42, 18, 1.6)
            brush.cone(ink.roof, 170, 42.6, 21, 21)
            brush.box(ink.accent, 169.5, 16.4, 1, 6)
            brush.box(ink.accent, 168, 18, 4, 1)
            context.arches(CGRect(x: 163, y: 70, width: 14, height: 12), count: 2, ink.deep)
            context.arches(CGRect(x: 164, y: 88, width: 12, height: 14), count: 1, ink.deep)
            for left in [153.0, 184.0] { brush.box(ink.deep, left, 80, 2.2, 6) }
            brush.rampart(ink.pale, (114, 103), (150, 101), height: 12)
            brush.rampart(ink.pale, (180, 101), (216, 104), height: 12)
        }

        static let vineyard: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(ink.ridge, [(20, 131), (60, 122), (120, 115), (220, 112)])
            for (center, height) in [(106.0, 30.0), (112.0, 24.0), (214.0, 34.0)] {
                context.cypress(center, base: 118, height: height, ink)
            }
            for index in 0..<13 {
                let far = 78 + Double(index) * 12, near = 24 + Double(index) * 21
                brush.shape(ink.leaf, [(far, 119), (far + 5, 119), (near + 12, 130), (near, 130)])
            }
            context.ground(ink)
        }

        static func cranes(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, place) in [
                (0.0, 0.0), (-10.0, -6.0), (-11.0, 5.0), (-20.0, -11.6), (-22.0, 10.0), (-30.0, -17.0), (-33.0, 15.0),
            ].enumerated() {
                let beat = sin(travel * 24 + Double(index) * 0.8)
                let brush = NativeEasternEuropeBrush(context, ink)
                    .moved(62 + 58 * travel + place.0, 52 - 24 * travel + place.1, scale: 0.8)
                brush.blob(ink.mid, [(-6, 0), (-1, -1.8), (4, 0), (-1, 1.8)])
                brush.line(ink.mid, 1, [(-5, 0), (9, -1)])
                brush.shape(ink.ridge, [(2, 0), (-3, 0), (-5, -9 * beat - 2), (-1, -8 * beat - 2)])
                brush.shape(ink.mid, [(2, 0), (-3, 0), (-4, 7 * beat + 1), (0, 6 * beat + 1)])
            }
        }
    }

    enum NativeAzerbaijanScene {
        static let city: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.sun(CGPoint(x: 100, y: 48), radius: 15, ink)
            brush.land(ink.slope, [(44, 131), (74, 104), (120, 92), (176, 76), (220, 70)])
            brush.block(ink.pale, 203, 40, 8, 50)
            brush.box(ink.pale, 200.6, 50, 12.8, 3)
            for left in [201.0, 204.6, 208.2, 211.4] { brush.box(ink.ridge, left, 53, 1.6, 2) }
            context.dome(207, base: 40, width: 8, height: 7, ink.mid)
            for (left, top, width) in [
                (76.0, 96.0, 20.0), (94.0, 88.0, 20.0), (112.0, 94.0, 22.0), (182.0, 78.0, 22.0), (204.0, 84.0, 18.0),
            ] {
                context.wall(CGRect(x: left, y: top, width: width, height: 122 - top), ink)
                brush.box(ink.roof, left - 1, top - 1.4, width + 2, 2)
                brush.box(ink.ridge, left + 3, top + 4, width - 6, 7.4)
                for index in 0..<3 {
                    brush.box(ink.haze, left + 4.2 + Double(index) * (width - 7) / 3, top + 5.2, (width - 11) / 3, 5)
                }
            }
            context.dome(193, base: 78, width: 18, height: 11, ink.mid)
        }

        static let tower: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            let sand = ink.pale.mix(with: ink.accent, by: 0.24), dark = ink.stone.mix(with: ink.roof, by: 0.4)
            brush.shape(dark, [(166, 36), (182, 38), (186, 118), (164, 118)])
            brush.shape(sand, [(166, 36), (175, 37), (177, 118), (164, 118)])
            brush.shape(sand, [(132, 24), (170, 24), (173, 118), (129, 118)])
            brush.shape(dark, [(156, 24), (170, 24), (173, 118), (157, 118)])
            for index in 0..<17 {
                let top = 48 + Double(index) * 4
                brush.shape(dark, [(131, top), (156.6, top), (156.8, top + 1.7), (130.8, top + 1.7)])
                brush.shape(
                    brush.shade(dark), [(156.6, top), (171, top), (171.4, top + 1.7), (156.8, top + 1.7)])
            }
            brush.box(sand, 130.6, 22, 40.8, 4)
            brush.box(dark, 156, 22, 15.4, 4)
            brush.box(dark, 131, 30, 25, 1.2)
            for (left, top) in [(141.0, 34.0), (148.0, 41.0), (140.0, 58.0), (147.0, 74.0), (140.0, 90.0)] {
                brush.box(ink.deep, left, top, 2.4, 6)
            }
            brush.box(ink.pale, 176, 98, 44, 24)
            brush.box(ink.stone, 176, 112, 44, 10)
            brush.merlons(ink.pale, 186, 98, 34, count: 6)
            brush.keep(CGRect(x: 190, y: 88, width: 15, height: 34))
            brush.box(ink.pale, 84, 108, 46, 14)
            brush.ogee(ink.deep, 212, 121, 9, 16)
            context.arches(CGRect(x: 86, y: 110, width: 42, height: 11), count: 5, ink.ridge)
        }

        static let bay: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            for (center, height) in [(74.0, 22.0), (178.0, 24.0), (184.0, 18.0), (216.0, 26.0)] {
                context.tree(center, base: 119, height: height, ink)
            }
            context.palm(106, base: 119, height: 26, ink)
            context.palm(122, base: 119, height: 20, lean: -3, ink)
            brush.shape(ink.ridge, [(48, 124), (58, 117), (220, 117), (220, 124)])
            context.water(top: 120, from: 16, ink)
            context.ground(ink)
        }

        static func ferry(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink).moved(28 + 66 * travel, 128)
            brush.shape(ink.deep, [(0, -8), (46, -9), (52, -11), (47, 0), (3, 0)])
            brush.shape(ink.accent, [(0.8, -5), (49.4, -5), (48.6, -2.4), (2, -2.4)])
            brush.box(ink.pale, 3, -13.4, 40, 5.4)
            brush.box(ink.pale, 8, -18.4, 28, 5.2)
            brush.box(ink.pale, 28, -22.4, 9, 4.4)
            for index in 0..<9 { brush.box(ink.deep, 5 + Double(index) * 4.2, -12, 2.2, 2.2) }
            for index in 0..<5 { brush.box(ink.deep, 10 + Double(index) * 4.6, -17, 2.8, 2.2) }
            brush.box(ink.deep, 29.6, -21.2, 6.4, 2)
            brush.shape(ink.roof, [(14, -18), (15, -25), (21, -25), (21, -18)])
            brush.box(ink.pale, 14.6, -23.2, 6.4, 1.4)
        }
    }
#endif
