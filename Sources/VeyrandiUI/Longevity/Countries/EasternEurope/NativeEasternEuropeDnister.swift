#if os(iOS)
    import SwiftUI

    enum NativeUkraineScene {
        static let bank: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.sun(CGPoint(x: 104, y: 46), radius: 15, ink)
            brush.land(ink.slope, [(40, 131), (66, 106), (104, 88), (150, 78), (220, 70)])
            for (center, height) in [(122.0, 34.0), (134.0, 40.0), (196.0, 48.0), (210.0, 56.0), (220.0, 44.0)] {
                context.tree(center, base: 100, height: height, ink)
            }
        }

        static let church: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.block(ink.stone, 136, 86, 56, 24)
            context.arches(CGRect(x: 138, y: 90, width: 52, height: 12), count: 6, ink.ridge)
            brush.box(ink.pale, 133, 83.6, 62, 3)
            brush.block(ink.pale, 143, 56, 42, 28)
            brush.shape(ink.pale, [(152, 57), (164, 49), (176, 57)])
            brush.box(ink.stone, 141.6, 55.4, 44.8, 1.6)
            for left in [147.0, 153.4, 172.6, 179.0] { brush.box(ink.accent, left, 58, 1.2, 25) }
            context.arches(CGRect(x: 156, y: 60, width: 16, height: 22), count: 1, ink.ridge)
            context.arches(CGRect(x: 147.4, y: 64, width: 7, height: 13), count: 1, ink.ridge)
            context.arches(CGRect(x: 173.6, y: 64, width: 7, height: 13), count: 1, ink.ridge)
            brush.block(ink.pale, 153, 39, 22, 11)
            context.arches(CGRect(x: 153, y: 41, width: 22, height: 8), count: 5, ink.ridge)
            context.dome(164, base: 39.6, width: 25, height: 16, ink.leaf)
            for bend in [-7.6, 0.0, 7.6] {
                brush.thread(ink.accent, 0.9, [(164 + bend * 1.2, 39), (164 + bend, 31), (164, 24.4)])
            }
            brush.box(ink.pale, 161.6, 19.6, 4.8, 5)
            brush.onion(ink.accent, 164, 20, 8, 9)
            brush.box(ink.accent, 163.5, 6.6, 1, 5)
            brush.box(ink.accent, 162.2, 8, 3.6, 0.9)
            for center in [142.4, 185.6] {
                brush.block(ink.pale, center - 2.6, 46, 5.2, 38)
                brush.box(ink.accent, center - 3.4, 54, 6.8, 1)
                brush.onion(ink.leaf, center, 46.4, 9.4, 10)
                brush.box(ink.pale, center - 1.2, 35, 2.4, 3)
                brush.onion(ink.accent, center, 35.6, 4.4, 6.6)
            }
        }

        static let hill: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(ink.ridge, [(16, 132), (36, 128), (118, 96), (220, 100), (220, 132)])
            brush.shape(ink.stone, [(30, 132), (40, 126.4), (122, 94.4), (126, 97), (48, 132)])
            brush.line(ink.deep, 1, [(40, 126), (122, 94)])
            context.wall(CGRect(x: 119, y: 84, width: 18, height: 20), ink)
            context.gable(CGRect(x: 119, y: 84, width: 18, height: 20), height: 7, ink.roof)
            context.arches(CGRect(x: 119, y: 88, width: 12, height: 12), count: 1, ink.deep)
            for (center, base, height) in [
                (112.0, 126.0, 22.0), (128.0, 130.0, 30.0), (146.0, 122.0, 24.0), (162.0, 130.0, 30.0),
                (180.0, 124.0, 26.0), (198.0, 130.0, 34.0), (214.0, 124.0, 28.0), (92.0, 130.0, 18.0),
            ] {
                context.tree(center, base: base, height: height, ink)
                for (side, drop) in [(-0.1, 0.72), (0.08, 0.86), (0.1, 0.58), (-0.06, 0.5)] {
                    brush.oval(ink.pale, center + side * height - 0.7, base - height * drop - 1.4, 1.5, 2.8)
                }
            }
            context.ground(ink)
        }

        static func funicular(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink)
                .moved(44 + 48 * travel, 124.4 - 48 * travel * 0.39)
            for index in 0..<3 {
                let left = Double(index) * 8, lift = -Double(index) * 3.12
                brush.box(ink.accent, left, lift - 14, 8, 13)
                brush.box(ink.pale, left - 0.4, lift - 15.4, 8.8, 1.8)
                brush.box(ink.deep, left + 1.4, lift - 12, 5.2, 5)
                brush.box(ink.pale, left, lift - 5, 8, 1.1)
            }
            brush.shape(ink.deep, [(0, -1), (0, 0.8), (24, -8.6), (24, -9)])
        }
    }

    enum NativeMoldovaScene {
        static let valley: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.cloud(92, 32, width: 34, ink)
            brush.land(ink.slope, [(36, 131), (58, 104), (82, 86), (124, 74), (180, 68), (220, 66)])
            brush.land(ink.mid, [(28, 131), (52, 114), (90, 100), (140, 96), (220, 92)])
        }

        static let ridge: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.shape(
                ink.pale,
                [(78, 112), (88, 96), (94, 80), (106, 74), (130, 72), (150, 67), (184, 64), (220, 60), (220, 116)])
            for (left, top) in [(92.0, 86.0), (88.0, 95.0)] {
                brush.shape(ink.stone, [(left, top), (220, top - 14), (220, top - 11.6), (left - 1, top + 2)])
            }
            for left in [116.0, 146.0, 178.0, 206.0] {
                brush.shape(
                    ink.stone,
                    [(left, 74), (left + 9, 70), (left + 6, 90), (left + 12, 112), (left - 4, 112), (left + 1, 92)])
            }
            for (left, top) in [
                (104.0, 87.0), (110.0, 86.4), (131.0, 84.0), (137.0, 83.4), (143.0, 83.0), (164.0, 80.0), (170.0, 79.4),
                (193.0, 77.0), (199.0, 76.4),
            ] { context.arches(CGRect(x: left - 1, y: top, width: 6, height: 5.4), count: 1, ink.deep) }
            brush.land(ink.leaf, [(60, 131), (80, 110), (120, 103), (170, 101), (220, 96)])
            brush.block(ink.pale, 110, 62, 7, 12)
            context.arches(CGRect(x: 109, y: 64, width: 9, height: 8), count: 1, ink.deep)
            brush.cone(ink.roof, 113.5, 63, 11, 8)
            brush.block(ink.pale, 163, 46, 36, 20)
            brush.shape(ink.roof, [(160, 47), (167, 39), (195, 39), (202, 47)])
            context.arches(CGRect(x: 166, y: 50, width: 30, height: 9), count: 5, ink.deep)
            brush.block(ink.pale, 176, 30, 14, 10)
            context.arches(CGRect(x: 176, y: 32, width: 14, height: 7), count: 3, ink.deep)
            brush.onion(ink.mid, 183, 30.6, 17, 15)
            brush.block(ink.pale, 151, 34, 13, 33)
            context.arches(CGRect(x: 151, y: 38, width: 13, height: 9), count: 2, ink.deep)
            brush.cone(ink.roof, 157.5, 35, 17, 11)
            for (center, top) in [(183.0, 11.6), (157.5, 19.6), (113.5, 50.6)] {
                brush.box(ink.accent, center - 0.5, top, 1, 5)
                brush.box(ink.accent, center - 1.8, top + 1.4, 3.6, 0.9)
            }
        }

        static let vineyard: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.thread(ink.mid, 5, [(66, 122), (92, 113), (140, 113), (180, 108), (222, 110)])
            brush.land(ink.ridge, [(20, 131), (60, 122), (120, 117), (220, 114)])
            for row in 0..<2 {
                let base = 121 + Double(row) * 6.4, start = 88 - Double(row) * 14
                for index in 0..<(14 + row * 2) {
                    let left = start + Double(index) * 10.4
                    brush.box(ink.deep, left + 4, base - 4, 1, 6)
                    brush.oval(ink.leaf, left, base - 8, 10, 6.4)
                    brush.oval(ink.roof, left + 5.6, base - 4, 2, 3)
                }
            }
            context.ground(ink)
        }

        static func cart(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let brush = NativeEasternEuropeBrush(context, ink).moved(22 + 62 * travel, 129)
            brush.line(ink.deep, 1.2, [(24, -8), (46, -11)])
            for left in [2.0, 13.0] {
                brush.blob(
                    ink.accent,
                    [
                        (left, -20), (left + 5.5, -21), (left + 11, -20), (left + 12, -14), (left + 11, -8),
                        (left, -8), (left - 1, -14),
                    ])
                for top in [-18.0, -12.0] { brush.box(ink.deep, left - 0.2, top, 11.4, 1) }
            }
            brush.shape(ink.roof, [(-2, -12), (29, -12), (26, -6), (1, -6)])
            brush.wheel(4.6, 0, radius: 4.4, spokes: 3)
            brush.wheel(22, 0, radius: 4.4, spokes: 3)
            brush.moved(31, 0, scale: 0.86).horse(ink.stone, ink.deep, phase: travel * 26, reach: 2.2)
        }
    }
#endif
