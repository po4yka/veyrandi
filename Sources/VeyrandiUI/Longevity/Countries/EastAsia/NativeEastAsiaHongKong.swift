#if os(iOS)
    import SwiftUI

    enum NativeHongKongScene {
        static let peak: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.haze, .eastAsiaLand([(110, 132), (140, 66), (168, 40), (190, 26), (208, 24), (220, 30)]))
            context.eastAsiaFill(
                ink.slope,
                .eastAsiaLand([
                    (36, 132), (62, 106), (82, 78), (100, 52), (116, 34), (132, 28), (146, 30), (162, 25), (178, 34),
                    (198, 52), (220, 58),
                ]))
            context.eastAsiaFill(
                ink.mid.mix(with: ink.pale, by: 0.2),
                .eastAsiaSoft([(162, 27), (178, 35), (198, 53), (220, 60), (220, 90), (160, 90), (172, 62), (164, 46)]))
            for (left, top, width) in [
                (62.0, 82.0, 13.0), (79.0, 58.0, 14.0), (97.0, 70.0, 13.0), (114.0, 46.0, 15.0), (133.0, 60.0, 13.0),
                (150.0, 40.0, 15.0), (170.0, 54.0, 13.0), (188.0, 38.0, 15.0), (207.0, 50.0, 13.0),
            ] {
                block(&context, ink, CGRect(x: left, y: top, width: width, height: 132 - top))
            }
        }

        private static func block(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            let left = Double(frame.minX), top = Double(frame.minY), width = Double(frame.width)
            let light = width > 14
            context.eastAsiaFill(light ? ink.pale : ink.mid, Path(frame))
            context.eastAsiaFill(
                light ? ink.stone : ink.ridge, .box(left + width * 0.66, top, width * 0.34, frame.height))
            context.eastAsiaFill(
                light ? ink.stone : ink.ridge, .box(left + width * 0.24, top - 3.4, width * 0.42, 3.4),
                .box(left - 0.6, top, width + 1.2, 1.2))
            let glass = light ? ink.mid : ink.haze
            for row in 0..<10 {
                for column in 0..<3 {
                    context.eastAsiaFill(
                        glass,
                        .box(left + 1.6 + Double(column) * width * 0.31, top + 4 + Double(row) * 5, width * 0.17, 2.6))
                }
            }
        }

        static let houses: NativeCountryDrawing = { context, ink in
            shophouse(&context, ink, 88, ink.leaf.mix(with: ink.pale, by: 0.62))
            shophouse(&context, ink, 111, ink.roof.mix(with: ink.pale, by: 0.68))
            market(&context, ink)
        }

        private static func shophouse(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ left: Double, _ paint: Color
        ) {
            let top = left < 100 ? 66.0 : 60.0
            context.eastAsiaFill(paint, .box(left, top, 23, 132 - top))
            context.eastAsiaFill(paint.mix(with: ink.mid, by: 0.4), .box(left + 20.6, top, 2.4, 132 - top))
            context.eastAsiaFill(
                ink.pale, .box(left - 0.8, top, 24.6, 1.8),
                .polygon([(left + 5, top), (left + 7, top - 5), (left + 16, top - 5), (left + 18, top)]))
            let floors = left < 100 ? 2 : 3
            for floor in 0..<floors {
                let down = 96 - Double(floors - floor) * 11 + 1
                context.eastAsiaFill(ink.ridge, .box(left + 2.4, down, 17.4, 6.6))
                for bay in 0..<3 {
                    context.eastAsiaFill(ink.haze, .box(left + 3.4 + Double(bay) * 5.6, down + 0.8, 1, 5.8))
                    context.eastAsiaFill(ink.leaf, .box(left + 4.4 + Double(bay) * 5.6, down + 1, 1.5, 5.6))
                }
                context.eastAsiaFill(ink.pale, .box(left + 1.4, down + 6.2, 19.4, 1.2))
                for rail in 0..<7 {
                    context.eastAsiaFill(ink.pale, .box(left + 1.6 + Double(rail) * 3, down + 4, 0.8, 2.4))
                }
            }
            context.eastAsiaFill(ink.pale, .box(left - 0.6, 95, 24.2, 2))
            context.eastAsiaFill(ink.deep, .box(left + 2.6, 98.4, 17.8, 31))
            context.eastAsiaFill(paint, .box(left + 10.4, 97, 2.2, 33))
            context.eastAsiaFill(
                left < 100 ? ink.accent : ink.roof,
                .polygon([(left + 1.6, 97.4), (left + 21.4, 97.4), (left + 23, 102), (left, 102)]))
        }

        private static func market(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            let brick = ink.roof, stone = ink.pale
            context.eastAsiaFill(brick, .box(136, 62, 84, 70), .box(134, 54, 22, 78), .box(200, 54, 22, 78))
            context.eastAsiaFill(
                brick.mix(with: ink.deep, by: 0.24), .box(152, 62, 4, 70), .box(217, 54, 3, 78))
            for (left, width) in [(133.0, 24.0), (199.0, 24.0)] {
                for band in 0..<4 { context.eastAsiaFill(stone, .box(left + 1, 44.6 + Double(band) * 2.6, 3.6, 1.3)) }
                for band in 0..<4 {
                    context.eastAsiaFill(stone, .box(left + width - 4.6, 44.6 + Double(band) * 2.6, 3.6, 1.3))
                }
            }
            turret(&context, ink, 145)
            turret(&context, ink, 211)
            gateway(&context, ink)
            context.eastAsiaFill(stone, .box(133, 95, 87, 2), .box(133, 77.6, 23.6, 1.3), .box(199.4, 77.6, 22, 1.3))
            context.eastAsiaFill(ink.haze, .box(134, 118, 22, 12), .box(200, 118, 20, 12))
            for left in [138.0, 146.6, 203.0, 211.6] {
                for top in [66.0, 81.6] {
                    context.eastAsiaFill(stone, .eastAsiaArch(left - 0.9, top - 0.9, 6.6, 11))
                    context.eastAsiaFill(ink.ridge, .eastAsiaArch(left, top, 4.8, 10))
                    context.eastAsiaFill(stone, .box(left + 2, top + 0.6, 0.8, 9), .box(left, top + 4.6, 4.8, 0.8))
                }
                context.eastAsiaFill(stone, .eastAsiaArch(left - 0.9, 102, 6.6, 27))
                context.eastAsiaFill(ink.deep, .eastAsiaArch(left, 103, 4.8, 26))
            }
        }
    }

    extension NativeHongKongScene {
        private static func turret(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ center: Double) {
            context.eastAsiaFill(ink.roof, .box(center - 11, 47, 22, 9), .box(center - 7, 41, 14, 7))
            for band in 0..<4 {
                let down = 47.6 + Double(band) * 2.4
                context.eastAsiaFill(ink.pale, .box(center - 11, down, 4, 1.2), .box(center + 7, down, 4, 1.2))
            }
            for opening in 0..<3 {
                context.eastAsiaFill(ink.deep, .eastAsiaArch(center - 5.8 + Double(opening) * 4.4, 47.6, 2.8, 6.6))
            }
            context.eastAsiaFill(
                ink.pale, .box(center - 12, 55, 24, 1.8), .box(center - 11.6, 46, 23.2, 1.3),
                .box(center - 7.6, 40.4, 15.2, 1.4))
        }

        private static func gateway(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.eastAsiaFill(ink.haze, .polygon([(156, 64), (178, 54), (200, 64), (200, 67), (156, 67)]))
            context.eastAsiaFill(ink.roof, .polygon([(163, 63.4), (178, 56.6), (193, 63.4)]))
            context.disc(CGPoint(x: 178, y: 61), 1.7, ink.pale)
            for opening in 0..<5 {
                let left = 158.6 + Double(opening) * 8
                context.eastAsiaFill(ink.pale, .eastAsiaArch(left - 0.9, 71, 7.4, 22))
                context.eastAsiaFill(ink.ridge, .eastAsiaArch(left, 72, 5.6, 20))
                context.eastAsiaFill(ink.pale, .box(left, 82, 5.6, 1), .box(left + 2.4, 72.6, 0.8, 19))
            }
            context.eastAsiaFill(ink.pale, .eastAsiaArch(160, 98, 36, 34))
            context.eastAsiaFill(ink.stone, .eastAsiaArch(162.6, 100.6, 30.8, 32))
            context.eastAsiaFill(ink.deep, .eastAsiaArch(165, 103, 26, 29))
            context.eastAsiaFill(ink.accent, .box(168, 116, 9, 14), .box(179, 116, 9, 14))
            context.eastAsiaFill(ink.pale, .box(165, 114, 26, 1.2))
        }

        static let street: NativeCountryDrawing = { context, ink in
            context.eastAsiaCrown(74, base: 130, height: 34, ink)
            context.eastAsiaCrown(56, base: 130, height: 24, ink)
            for (center, down) in [(70.0, 104.0), (80.0, 107.0), (76.0, 98.6), (54.0, 113.0), (60.0, 116.0)] {
                context.disc(CGPoint(x: center, y: down), 1.2, ink.roof.mix(with: ink.pale, by: 0.4))
            }
            context.eastAsiaFill(
                ink.ridge, .box(85, 88, 1.8, 42), .box(79, 90.4, 10, 1), .box(84, 126, 3.8, 4),
                .box(39, 90, 1.4, 40), .box(39, 90, 7, 1), .box(38.2, 127, 3, 3), .box(133, 91.2, 1.6, 2.8))
            context.eastAsiaLine(ink.ridge, [(39, 92.6), (86, 92.6), (133.6, 92.6)], width: 0.7)
            context.eastAsiaFill(ink.stone, .box(30, 128, 190, 1.4))
            context.ground(ink)
        }

        static func tram(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let distance = 70 * travel
            var local = context
            local.translateBy(x: 40 + distance, y: 0)
            local.eastAsiaLine(ink.deep, [(22, 98), (12, 92.8)], width: 0.9)
            local.eastAsiaFill(ink.deep, .box(19, 97.4, 7, 1.4), .box(8, 122, 32, 4))
            for wheel in [14.0, 22, 30] {
                local.disc(CGPoint(x: wheel, y: 126.4), 2.8, ink.deep)
                let angle = distance / 2.8
                local.disc(CGPoint(x: wheel + cos(angle) * 1.4, y: 126.4 + sin(angle) * 1.4), 0.7, ink.pale)
            }
            local.eastAsiaFill(
                ink.accent,
                .polygon([(1, 101), (3, 99), (43, 99), (46, 101), (47, 112), (47, 123), (1, 123)]))
            local.eastAsiaFill(ink.pale, .polygon([(1.6, 100.4), (3.4, 98.4), (43, 98.4), (45.6, 100.4)]))
            local.eastAsiaFill(ink.roof, .box(1, 119, 46, 4))
            local.eastAsiaFill(ink.pale, .box(1, 109.6, 46, 2.6))
            for window in 0..<7 {
                let left = 3 + Double(window) * 5.6
                local.eastAsiaFill(ink.deep, .box(left, 102, 4.2, 6))
                if window > 0, window < 6 { local.eastAsiaFill(ink.deep, .box(left, 113.2, 4.2, 4.8)) }
                local.eastAsiaFill(ink.haze, .box(left, 104.4, 4.2, 0.8))
            }
            local.eastAsiaFill(
                ink.deep, .box(2.6, 113, 4, 9), .box(36.6, 113, 4, 9), .box(42.8, 102, 3.4, 6), .box(43, 113.2, 3.6, 5))
            local.disc(CGPoint(x: 45.4, y: 120.6), 1.1, ink.pale)
        }
    }
#endif
