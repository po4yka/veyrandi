#if os(iOS)
    import SwiftUI

    enum NativeHondurasScene {
        static let forest: NativeCountryDrawing = { context, ink in
            context.americasLand(
                ink.slope, [(18, 132), (36, 118), (58, 97), (88, 72), (120, 58), (160, 50), (196, 40), (224, 44)])
            ceiba(&context, ink, center: 178, base: 92, height: 74)
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade,
                [
                    (74, 92, 18), (90, 84, 22), (108, 78, 24), (128, 70, 26), (150, 60, 30), (174, 54, 32),
                    (212, 56, 32),
                ], floor: 122)
        }

        private static func ceiba(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, center: Double, base: Double, height: Double
        ) {
            let top = base - height
            context.americasShape(
                ink.stone,
                [(center - 3, base), (center - 1.6, top + 16), (center + 1.6, top + 16), (center + 3, base)])
            for side in [-15.0, -7, 8, 16] {
                context.americasLine(ink.stone, 1.4, [(center, top + 26), (center + side, top + 10)])
            }
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade,
                [
                    (center - 15, top + 3, 17), (center + 16, top + 2, 18), (center - 5, top - 4, 20),
                    (center + 6, top - 5, 18),
                ])
        }

        static let ballCourt: NativeCountryDrawing = { context, ink in
            for (left, top, width) in [(112.0, 82.0, 108.0), (107.0, 87.0, 113.0), (102.0, 92.0, 118.0)] {
                context.americasBox(ink.americasSand.mix(with: ink.mid, by: 0.36), left, top, width, 6)
                context.americasBox(ink.americasSand.mix(with: ink.pale, by: 0.6), left - 1, top, width + 1, 1.5)
                for joint in stride(from: left + 7, to: 220, by: 11) {
                    context.americasBox(ink.slope, joint, top + 2.4, 0.8, 3.6)
                }
            }
            for (left, columns) in [(116.0, 4), (172.0, 4)] {
                temple(&context, ink, left: left, columns: columns)
            }
            bench(&context, ink)
        }

        private static func temple(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, left: Double, columns: Int
        ) {
            let light = ink.americasSand.mix(with: ink.stone, by: 0.42), dark = light.mix(with: ink.mid, by: 0.34)
            context.americasBox(dark, left, 52, 48, 30)
            context.americasShape(
                light,
                [
                    (left, 66), (left, 57), (left + 4, 57), (left + 4, 50), (left + 9, 50), (left + 9, 44),
                    (left + 20, 44),
                    (left + 20, 48), (left + 27, 48), (left + 27, 42), (left + 36, 42), (left + 36, 51),
                    (left + 43, 51),
                    (left + 43, 60), (left + 48, 60), (left + 48, 66),
                ])
            for (offset, top) in [(4.0, 50.0), (20.0, 48.0), (36.0, 51.0)] {
                context.americasGrass(ink.leaf, [(left + offset + 4, top, 6)])
            }
            context.americasBox(light.mix(with: ink.pale, by: 0.5), left - 1.6, 63, 51.2, 2.6)

            for index in 0..<3 {
                let door = left + 5 + Double(index) * 14.4
                context.americasShape(
                    light,
                    [
                        (door - 1.8, 82), (door - 1.8, 73), (door + 2, 66.6), (door + 6.6, 66.6), (door + 10.4, 73),
                        (door + 10.4, 82),
                    ])
                context.americasShape(
                    ink.deep,
                    [(door, 82), (door, 74), (door + 3, 68.6), (door + 5.6, 68.6), (door + 8.6, 74), (door + 8.6, 82)])
                context.americasShape(
                    dark, [(door + 1.6, 62), (door + 1.6, 57.4), (door + 7, 57.4), (door + 7, 62)])
                context.americasBox(ink.ridge, door + 3, 58, 3, 2)
            }
            for (offset, top) in [(13.0, 48.0), (30.0, 46.0), (22.0, 53.0), (38.0, 54.6)] {
                context.americasBox(dark, left + offset, top, 4, 1.4)
            }
        }

        private static func bench(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            let sand = ink.americasSand.mix(with: ink.mid, by: 0.5)
            let rows = [sand, sand.mix(with: ink.pale, by: 0.14), sand.mix(with: ink.pale, by: 0.26)]
            for (row, color) in rows.enumerated() {
                let top = 98 + Double(row) * 8.0, slide = Double(row) * 6.2
                context.americasShape(
                    color, [(103 - slide - 6.2, top + 8), (103 - slide, top), (222, top), (222, top + 8)])
            }
            context.americasShape(ink.slope, [(84, 122), (103, 98), (110, 98), (94, 122)])
            for row in 0..<4 {
                let top = 103 + Double(row) * 4.8, slide = (top - 98) * 0.72
                context.americasBox(ink.slope, 110 - slide, top, 112 + slide, 0.8)
                for joint in stride(from: 116 - slide + Double(row % 2) * 6, to: 220, by: 12) {
                    context.americasBox(ink.slope, joint, top, 0.8, 4.8)
                }
            }
            context.americasBox(ink.pale, 102, 96.6, 120, 2.2)
            for center in [116.0, 163.0, 210.0] { marker(&context, ink, center: center) }
        }

        private static func marker(_ context: inout GraphicsContext, _ ink: NativeCountryInk, center: Double) {
            let light = ink.americasSand.mix(with: ink.pale, by: 0.62),
                dark = ink.americasWood.mix(with: ink.mid, by: 0.5)
            context.americasBox(dark, center - 13, 83.6, 25, 13.4)
            context.americasShape(
                light,
                [
                    (center + 3, 85.4), (center + 8.6, 84.4), (center + 7.6, 87.6), (center + 10.6, 88.4),
                    (center + 8.4, 91), (center + 10.6, 93.6), (center + 8, 97), (center + 1, 97),
                ])
            context.americasBlob(
                light,
                [
                    (center - 2.4, 86.6), (center + 3, 84.8), (center + 7, 88), (center + 7, 95.4), (center + 1, 97.2),
                    (center - 3, 94),
                ])
            context.americasSmooth(
                light,
                [
                    (center - 1.8, 86), (center - 7.8, 86.6), (center - 11.8, 91), (center - 11.2, 98.6),
                    (center - 8.4, 94.4), (center - 2, 94.6), (center - 1.8, 86),
                ])
            context.americasBend(dark, 1, [(center - 2, 85.8), (center - 3.4, 90), (center - 1.8, 94.8)])
            context.americasLine(dark, 0.8, [(center - 9.4, 91.8), (center - 3.4, 91)])
            context.disc(CGPoint(x: center + 2.6, y: 90), 1.7, dark)
        }

        static let court: NativeCountryDrawing = { context, ink in
            context.americasLand(ink.leaf, [(16, 132), (44, 123), (90, 120), (140, 122), (222, 121)])
            context.americasLand(ink.americasLeafShade, [(60, 132), (110, 126.6), (170, 126), (222, 124.6)])
            stela(&context, ink)
            context.americasBush(ink, 208, base: 129, width: 18)
            context.americasGrass(ink.americasLeafShade, [(50, 127, 5), (92, 127, 5), (150, 128, 5)])
            context.ground(ink)
        }

        private static func stela(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.americasBox(ink.slope, 58, 122, 27, 4)
            context.americasBox(ink.stone, 57, 121, 29, 1.8)
            context.americasShape(
                ink.pale,
                [
                    (62, 121), (62, 112), (60.4, 110), (61.4, 103), (60, 100), (61, 94), (63.4, 91), (63, 88),
                    (67, 85.4),
                    (72, 85), (76, 87), (78.6, 91), (77.6, 121),
                ])
            context.americasShape(
                ink.slope, [(77.6, 121), (78.6, 91), (76, 87), (80.4, 89), (82.6, 93.6), (82, 121)])
            for (left, top) in [(63.6, 88.6), (67.2, 87.2), (70.8, 87.2), (74.2, 88.6)] {
                context.americasShape(ink.stone, [(left, 94), (left - 0.4, top), (left + 2.4, top), (left + 2.2, 94)])
            }
            for (left, top, width) in [
                (63.4, 96.4, 6.0), (70.6, 96.4, 5.4), (63.0, 102.8, 5.4), (69.6, 102.8, 6.8), (63.6, 109.2, 6.2),
                (71.0, 109.2, 5.2), (63.4, 115.4, 5.4), (70.0, 115.4, 6.4),
            ] {
                context.americasPill(ink.stone, left, top, width, 5.2)
                context.americasBox(ink.mid, left + 1.5, top + 1.2, width - 3, 0.9)
                context.disc(CGPoint(x: left + width / 2, y: top + 3.3), 0.8, ink.mid)
            }
        }

        static let macaws: NativeCountryTravel = { context, ink, travel in
            for (start, top, phase, scale) in [(8.0, 90.0, 0.0, 0.84), (31.0, 54.0, 0.42, 0.98)] {
                let place = CGPoint(x: start + 40 * travel, y: top - 16 * travel + sin(travel * 9 + phase) * 1.4)
                macaw(context.americasPlaced(place, scale: scale, turn: -10), ink, beat: sin(travel * 34 + phase * 6))
            }
        }

        private static func macaw(_ context: GraphicsContext, _ ink: NativeCountryInk, beat: Double) {
            wing(context.americasPlaced(CGPoint(x: 24, y: -2), turn: 22 - beat * 26), ink, tint: ink.americasSandShade)
            context.americasShape(ink.ridge, [(0, 5.4), (17, -1.6), (18, 0.6), (2, 7)])
            context.americasShape(ink.roof, [(-4, 3), (17, -3), (18, 0), (-3, 5)])
            context.americasBlob(
                ink.roof, [(14, -2), (20, -4.6), (28, -5.4), (34, -5), (35, -1), (29, 2.6), (21, 2.6)])
            context.americasBlob(ink.roof, [(30, -5), (34, -7.4), (38.6, -6), (39.4, -2.4), (36, 0), (31, 0)])
            context.americasBlob(ink.pale, [(35, -5.4), (38.4, -5.2), (39, -2.4), (36.4, -1.4)])
            context.americasBlob(ink.deep, [(38, -5.4), (42.4, -4.4), (42.6, 0.4), (40.4, -1.4), (38.4, -1.6)])
            context.disc(CGPoint(x: 36.6, y: -4), 0.7, ink.deep)
            wing(context.americasPlaced(CGPoint(x: 25, y: -2), turn: 4 - beat * 30), ink, tint: ink.roof)
        }

        private static func wing(_ context: GraphicsContext, _ ink: NativeCountryInk, tint: Color) {
            context.americasShape(
                ink.mid,
                [
                    (-6, -2), (-13, -13), (-15, -20), (-12.4, -19), (-11.6, -22.6), (-9, -20.4), (-7.4, -23.6),
                    (-5.4, -20), (-3, -22), (1, -12), (4, 0),
                ])
            context.americasShape(
                ink.accent, [(-5.4, -1.4), (-9.4, -11), (-7, -14), (-2.6, -13.4), (1.6, -9), (4.4, 0)])
            context.americasShape(tint, [(-4.4, 0), (-5.6, -7.4), (-2, -9.4), (2.4, -6.4), (5, 0.6)])
        }
    }
#endif
