#if os(iOS)
    import SwiftUI

    enum NativeArmeniaScene {
        private static func tufa(_ brush: NativeEasternEuropeBrush) -> Color {
            brush.dim(brush.ink.roof.mix(with: brush.sand, by: 0.4), 0.08)
        }

        static let ararat: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.peak(NativeEasternEuropePeak(apex: (88, 50), left: 34, right: 146, base: 126, snow: 0.24))
            brush.peak(NativeEasternEuropePeak(apex: (170, 11), left: 78, right: 268, base: 126, snow: 0.42))
            brush.land(ink.haze, [(18, 131), (40, 121), (70, 110), (120, 106), (180, 104), (221, 104)])
            brush.land(brush.dim(ink.haze, 0.16), [(28, 131), (54, 121), (90, 113), (150, 110), (221, 108)])
        }

        static let monastery: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink), stone = brush.dim(brush.sand, 0.2)
            brush.land(stone, [(92, 122), (118, 108), (150, 97), (182, 82), (204, 70), (221, 66)])
            brush.shape(brush.dim(stone, 0.24), [(204, 70), (221, 66), (221, 122), (176, 122), (190, 96)])
            for (left, base, wide) in [(178.0, 98.0, 12.0), (196, 88, 11), (206, 102, 14)] {
                brush.boulder(brush.dim(stone, 0.12), left, base, wide, 6)
            }
            belfry(brush)
            church(brush)
            let wall = brush.sand
            brush.rampart(wall, (104, 104), (150, 101), height: 14)
            brush.rampart(wall, (150, 101), (206, 98), height: 17)
            brush.shape(brush.dim(wall, 0.2), [(104, 111), (206, 105), (206, 107), (104, 113)])
            brush.drum(wall, (104, 119), 15, 20, top: 0.94)
            brush.crown(wall, 104, 98.6, 14.4, count: 4)
            brush.drum(wall, (206, 117), 16, 24, top: 0.94)
            brush.crown(wall, 206, 92.6, 15.4, count: 4)
            for left in [122.0, 136, 166, 182] { brush.box(ink.deep, left, 107, 1.4, 4) }
            brush.arch(brush.lit(wall, 0.4), 151, 118, 9, 13)
            brush.arch(ink.deep, 151, 118, 6.4, 10.6)
        }

        private static func church(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink, wall = tufa(brush), roof = brush.dim(wall, 0.34)
            brush.block(wall, 142, 76, 44, 28)
            brush.shape(roof, [(139, 77), (146, 69), (182, 69), (189, 77)])
            brush.shape(brush.shade(roof), [(174, 77), (172, 69), (182, 69), (189, 77)])
            brush.block(wall, 153, 72, 21, 32)
            brush.shape(wall, [(153, 73), (163.5, 62), (174, 73)])
            brush.shape(brush.shade(wall), [(163.5, 62), (174, 73), (166, 73)])
            brush.line(roof, 1.6, [(151.4, 74), (163.5, 61.6), (175.6, 74)])
            for (center, top) in [(147.6, 82.0), (180, 82)] {
                brush.arch(brush.shade(wall), center, top + 13, 5, 13)
                brush.box(ink.deep, center - 0.8, top + 3, 1.6, 6.4)
            }
            for center in [159.6, 167.4] {
                brush.arch(brush.lit(wall, 0.3), center, 92, 5, 14)
                brush.arch(ink.deep, center, 92, 2.4, 12)
            }
            brush.box(brush.lit(wall, 0.3), 152, 95, 23, 1.1)
            brush.block(wall, 155, 48, 17, 16)
            brush.box(brush.lit(wall, 0.3), 154, 62, 19, 1.6)
            for (index, center) in [157.8, 161.6, 165.4, 169.2].enumerated() {
                brush.arch(index < 3 ? brush.lit(wall, 0.3) : wall, center, 61.6, 2.9, 11.4)
                brush.arch(ink.deep, center, 60.6, 1.3, 7.4)
            }
            brush.shape(roof, [(152.4, 49), (163.5, 27), (174.6, 49)])
            brush.shape(brush.lit(roof, 0.16), [(155.6, 49), (163.5, 27), (160, 49)])
            brush.shape(brush.shade(roof), [(167.6, 49), (163.5, 27), (174.6, 49)])
            brush.cross(163.5, 27.4, 7.4)
        }

        private static func belfry(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink, wall = tufa(brush), roof = brush.dim(wall, 0.34)
            brush.block(wall, 124, 84, 18, 22)
            brush.arch(ink.deep, 130, 106, 6.4, 17)
            brush.arch(brush.shade(wall), 138.4, 102, 4, 13)
            brush.shape(roof, [(122.4, 85), (133, 77), (143.6, 85)])
            brush.box(ink.deep, 129, 69, 8.4, 9)
            for left in [128.4, 132.2, 136] { brush.box(wall, left, 68.4, 1.9, 10.4) }
            brush.box(brush.lit(wall, 0.3), 127.2, 77.4, 12, 1.4)
            brush.cone(roof, 133.1, 69, 14, 13)
            brush.cross(133.1, 56.6, 5.4)
        }

        static let vineyard: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(brush.dim(ink.leaf, 0.42), [(28, 130), (62, 121), (110, 116.6), (170, 115), (221, 114)])
            for (center, tall) in [(74.0, 26.0), (82, 32), (90, 24), (214, 30)] {
                brush.spindle(center, 121, 7, tall, brush.lit(ink.leaf, 0.06))
            }
            for (row, base, size) in [(0, 121.6, 7.4), (1, 125.4, 9.6), (2, 130, 12.4)] {
                let start = [96.0, 72, 44][row]
                for left in stride(from: start, to: 221, by: size * 1.06) {
                    brush.shrub(left, base, size, size * 0.46, row == 1 ? brush.dim(ink.leaf, 0.12) : nil)
                    if row > 0 {
                        brush.oval(
                            brush.shade(ink.roof), left + size * 0.46, base - size * 0.22, size * 0.16, size * 0.18)
                    }
                }
            }
            context.ground(ink)
        }

        static func cranes(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let climb = 1 - pow(1 - travel, 2)
            for (index, spot) in [(0.0, 0.0), (-17, -8), (-19, 8), (-35, -15), (-38, 15)].enumerated() {
                let flap = sin(travel * 17 + Double(index) * 0.55 + 2.4) * 0.62 + 0.42
                let brush = NativeEasternEuropeBrush(context, ink)
                    .moved(48 + spot.0 * 0.9 + 60 * travel, 108 + spot.1 - 74 * climb, scale: 0.62)
                crane(brush, flap)
            }
        }

        private static func crane(_ brush: NativeEasternEuropeBrush, _ flap: Double) {
            let ink = brush.ink, coat = ink.stone
            let far = NativeEasternEuropeWing(root: (3, -1), span: 13 * flap + 2, chord: 6, sweep: -1)
            brush.shape(
                ink.ridge, [(0, 0), (0.5, -0.12), (0.9, 0), (1, 0.3), (0.8, 0.7), (0.3, 1), (0, 0.9)].map(far.point))
            brush.line(ink.deep, 1.2, [(-6, 0.6), (-17, 2)])
            brush.blob(brush.dim(coat, 0.2), [(-11, 0), (-6, -2.6), (2, -3), (8, -1.6), (6, 1.6), (-2, 2.6), (-8, 2)])
            brush.thread(ink.ridge, 1.8, [(5, -0.8), (10, -1.8), (15, -2.2)])
            brush.shape(ink.accent, [(15.4, -3.2), (21.4, -1.8), (15.4, -1.2)])
            brush.wing(
                NativeEasternEuropeWing(root: (3.4, -0.6), span: 16 * flap, chord: 7.4, sweep: -4), cover: coat,
                flight: ink.deep)
        }
    }
#endif
