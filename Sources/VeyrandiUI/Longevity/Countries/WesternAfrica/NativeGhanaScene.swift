#if os(iOS)
    import SwiftUI

    enum NativeGhanaScene {
        static let town: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 96, y: 58), radius: 15, ink)
            context.westAfricaShape(ink.mid, [(52, 124), (76, 104), (220, 104), (220, 132)])
            context.westAfricaCurve(
                ink.ridge, [(86, 136), (98, 108), (116, 98), (150, 95), (190, 93), (236, 92), (236, 138)])
            for (left, top, width) in [(168.0, 70.0, 26.0), (197.0, 62.0, 26.0)] {
                let frame = CGRect(x: left, y: top, width: width, height: 100 - top)
                context.wall(frame, ink)
                context.hip(frame, height: 8, ink.roof)
                context.windows(
                    CGRect(x: left + 1, y: top + 3, width: width - 2, height: 10), columns: 4, rows: 1, ink.deep)
                context.westAfricaBox(ink.mid, left - 1, top + 14, width + 2, 1.6)
                context.arches(
                    CGRect(x: left + 1, y: top + 18, width: width - 2, height: 82 - top), count: 3, ink.ridge)
            }
        }

        static let lighthouse: NativeCountryDrawing = { context, ink in
            let foot = 100.0, top = 32.0, bands = 7
            for band in 0..<bands {
                let start = Double(band) / Double(bands), end = Double(band + 1) / Double(bands)
                let high = top + (foot - top) * start, low = top + (foot - top) * end
                let upper = 6.4 + 5 * start, lower = 6.4 + 5 * end
                let red = band.isMultiple(of: 2)
                context.westAfricaShape(
                    red ? ink.roof : ink.pale,
                    [(144 - upper, high), (144 + upper, high), (144 + lower, low), (144 - lower, low)])
                context.westAfricaShape(
                    red ? ink.westAfricaClayShade : ink.stone,
                    [(144 + upper * 0.3, high), (144 + upper, high), (144 + lower, low), (144 + lower * 0.3, low)])
            }
            for level in [47.0, 66.0, 86.0] { context.westAfricaBox(ink.deep, 141.6, level, 3, 5) }
            context.westAfricaBox(ink.deep, 135, 29.6, 18, 2.8)
            for post in 0..<6 { context.westAfricaBox(ink.deep, 135 + Double(post) * 3.44, 25.4, 0.8, 5) }
            context.westAfricaBox(ink.deep, 135, 25, 18, 0.9)
            context.westAfricaBox(ink.accent, 139.4, 19.6, 9.2, 10)
            for bar in [139.0, 143.6, 148.2] { context.westAfricaBox(ink.deep, bar, 19.6, 0.9, 10) }
            context.dome(144, base: 20, width: 12.6, height: 7.4, ink.roof)
            context.westAfricaBox(ink.deep, 143.6, 8, 0.9, 6)
            let cottage = CGRect(x: 112, y: 86, width: 21, height: 15)
            context.wall(cottage, ink)
            context.gable(cottage, height: 8, ink.roof)
            context.windows(CGRect(x: 113, y: 89, width: 19, height: 8), columns: 3, rows: 1, ink.deep)
        }

        static let beach: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(ink.haze, [(84, 134), (108, 110), (140, 104), (180, 103), (236, 102), (236, 136)])
            context.palm(206, base: 112, height: 44, lean: -5, ink)
            for (left, base, tint) in [(178.0, 114.0, 0), (152.0, 113.0, 1)] {
                hull(context.westAfricaLocal(left, base, scale: 0.6), ink, tint == 0 ? ink.roof : ink.leaf)
            }
            context.westAfricaCurve(
                ink.mid, [(28, 140), (46, 118), (92, 117), (140, 119), (190, 116), (236, 117), (236, 142)])
            for (left, top, width) in [(152.0, 123.0, 18.0), (190.0, 121.0, 14.0), (178.0, 126.0, 12.0)] {
                context.westAfricaBox(ink.pale, left, top, width, 0.9)
            }
            context.ground(ink)
        }

        private static func hull(_ local: GraphicsContext, _ ink: NativeCountryInk, _ paint: Color) {
            let shape = Path.westAfricaCurve([
                (0, -15), (6, -9.6), (18, -7.4), (32, -7), (46, -8.4), (55, -15), (52, -6), (44, 0.4), (10, 0.4),
                (3, -5),
            ])
            local.fill(shape, with: .color(paint))
            var clipped = local
            clipped.clip(to: shape)
            clipped.westAfricaBox(ink.deep, -2, -1.8, 60, 4)
            clipped.westAfricaTeeth(ink.pale, CGRect(x: 7, y: -5.8, width: 40, height: 4), count: 8)
        }

        static func canoe(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let local = context.westAfricaLocal(36 + 62 * travel, 127 + 0.7 * sin(travel * 10 * .pi))
            for (left, tint) in [
                (15.0, ink.westAfricaThatchShade), (24.0, ink.leaf), (33.0, ink.westAfricaThatchShade),
            ] {
                local.westAfricaShape(tint, [(left - 1, -13), (left + 8, -13), (left + 7, -6), (left, -6)])
                local.westAfricaBox(ink.pale, left - 1, -13, 9, 1.4)
            }
            hull(local, ink, ink.accent)
        }
    }
#endif
