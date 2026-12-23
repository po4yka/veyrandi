#if os(iOS)
    import SwiftUI

    enum NativeGreeceScene {
        static let hills: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(ink.slope, [(44, 131), (62, 108), (80, 76), (90, 66), (100, 74), (124, 96), (160, 100)])
            brush.block(ink.pale, 87, 60, 6, 7)
            brush.shape(
                ink.ridge,
                [(66, 132), (80, 116), (88, 100), (98, 94), (104, 84), (220, 82), (220, 132)])
            brush.shape(ink.mid, [(104, 86), (128, 86), (120, 98), (110, 94), (104, 108), (88, 116), (98, 94)])
            brush.shape(ink.mid, [(140, 86), (174, 86), (166, 102), (156, 94), (146, 106)])
            brush.shape(ink.mid, [(188, 86), (220, 86), (220, 96), (206, 104), (198, 94)])
            brush.box(ink.stone, 104, 82, 116, 6)
            brush.box(ink.pale, 104, 81, 116, 1.6)
        }

        static let temple: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            for (inset, top) in [(0.0, 78.4), (2.6, 75.6), (5.2, 72.8)] {
                brush.box(ink.pale, 108 + inset, top, 104 - inset * 2, 2.9)
                brush.box(ink.stone, 108 + inset, top + 2, 104 - inset * 2, 0.9)
            }
            brush.box(ink.ridge, 117, 46, 86, 27)
            brush.box(ink.mid, 134, 50, 52, 23)
            brush.box(ink.deep, 153, 54, 14, 19)
            for index in 0..<8 {
                let left = 114.6 + Double(index) * 12.1
                brush.shape(
                    ink.pale, [(left + 0.7, 47), (left + 5.7, 47), (left + 6.4, 73), (left, 73)])
                brush.shape(
                    ink.stone, [(left + 3.8, 47), (left + 5.7, 47), (left + 6.4, 73), (left + 4, 73)])
                brush.box(ink.pale, left - 0.6, 45, 7.6, 2.4)
            }
            brush.box(ink.pale, 112, 36, 96, 9.2)
            brush.box(ink.stone, 112, 39.6, 96, 0.9)
            for index in 0..<16 { brush.box(ink.stone, 113.4 + Double(index) * 6.12, 40.2, 2.4, 3) }
            brush.box(ink.pale, 109.6, 34, 100.8, 2.4)
            brush.shape(
                ink.pale,
                [(109, 34.4), (146, 21.4), (150, 25), (145, 28), (147, 31), (142, 34.4)])
            brush.shape(ink.stone, [(118, 34), (139, 26.6), (141, 30), (138, 34)])
            brush.shape(ink.pale, [(211, 34.4), (184, 25), (181, 28), (177, 27), (173, 31), (176, 34.4)])
            brush.shape(ink.stone, [(202, 34), (186, 28.4), (182, 34)])
        }

        static let plaka: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            for (center, height) in [(88.0, 26.0), (128.0, 34.0), (134.0, 26.0), (172.0, 32.0), (216.0, 36.0)] {
                context.cypress(center, base: 124, height: height, ink)
            }
            for (left, top, width) in [(98.0, 110.0, 26.0), (140.0, 106.0, 28.0), (180.0, 108.0, 30.0)] {
                let frame = CGRect(x: left, y: top, width: width, height: 130 - top)
                context.wall(frame, ink)
                context.gable(frame, height: 7, ink.roof)
                context.windows(
                    CGRect(x: left + 1, y: top + 3, width: width - 2, height: 9), columns: 4, rows: 1, ink.deep)
                brush.box(ink.deep, frame.midX - 2, 121, 4, 9)
            }
            for (center, height) in [(76.0, 20.0), (92.0, 16.0), (132.0, 17.0), (174.0, 18.0), (214.0, 20.0)] {
                brush.box(ink.deep, center - 1, 124, 2, 6)
                let crown = ink.leaf.mix(with: ink.pale, by: 0.25)
                brush.oval(crown, center - height * 0.5, 130 - height, height, height * 0.62)
                brush.oval(crown, center - height * 0.2, 126 - height, height * 0.7, height * 0.6)
            }
            context.ground(ink)
        }

        static func owl(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let beat = sin(travel * 26)
            let brush = NativeEasternEuropeBrush(context, ink).moved(
                188 - 108 * travel, 10 + 32 * pow(travel, 4))
            for side in [-1.0, 1.0] {
                let lift = 7 * beat
                brush.blob(
                    side < 0 ? ink.accent : brush.shade(ink.accent),
                    [
                        (side * 2, -3), (side * 10, -6 - lift), (side * 20, -3 - lift), (side * 17, 1 - lift * 0.6),
                        (side * 10, 4), (side * 2, 5),
                    ])
            }
            brush.shape(ink.ridge, [(-3, 7), (3, 7), (4, 13), (0, 11.4), (-4, 13)])
            brush.oval(ink.accent, -5, -6, 10, 16)
            brush.oval(ink.pale, -3, 0, 6, 8)
            brush.shape(ink.accent, [(-5.4, -9), (-1, -6), (1, -6), (5.4, -9), (5, -2), (-5, -2)])
            for side in [-1.0, 1.0] {
                brush.oval(ink.pale, side * 2.3 - 2.1, -6, 4.2, 4.2)
                brush.oval(ink.deep, side * 2.3 - 1.1, -5, 2.2, 2.2)
            }
            brush.shape(ink.deep, [(-1, -2.4), (1, -2.4), (0, -0.2)])
        }
    }
#endif
