#if os(iOS)
    import SwiftUI

    enum NativeJordanScene {
        static let cliff: NativeCountryDrawing = { context, ink in
            let light = ink.roof.mix(with: ink.pale, by: 0.25), shade = ink.roof.mix(with: ink.deep, by: 0.35)
            context.middleEastPaint([
                (
                    ink.roof,
                    [
                        (58, 132), (66, 112), (72, 92), (80, 80), (82, 56), (92, 44), (96, 26), (112, 18), (124, 8),
                        (152, 6), (176, 10), (196, 6), (220, 12), (220, 132),
                    ]
                ),
                (light, [(58, 132), (66, 112), (72, 92), (80, 80), (82, 56), (92, 44), (90, 70), (94, 92), (84, 132)]),
                (light, [(96, 26), (112, 18), (124, 8), (152, 6), (138, 14), (118, 24), (104, 40)]),
                (shade, [(196, 6), (220, 12), (220, 132), (200, 132), (202, 60)]),
            ])
            for (left, top) in [(98.0, 36.0), (94, 54), (90, 78), (82, 100)] {
                context.middleEastLine(shade, 1.2, [(left, top + 6), (left + 6, top + 4), (106, top + 6)])
            }
        }

        static let treasury: NativeCountryDrawing = { context, ink in
            let light = ink.roof.mix(with: ink.pale, by: 0.6), wall = ink.roof.mix(with: ink.pale, by: 0.3)
            let dark = ink.roof.mix(with: ink.deep, by: 0.65), shade = ink.roof.mix(with: ink.deep, by: 0.35)
            context.middleEastPaint([
                (shade, [(104, 122), (105, 30), (116, 21), (150, 17), (186, 20), (197, 30), (198, 122)])
            ])
            context.middleEastBoxes(
                wall, [[108, 44, 24, 24], [138, 44, 26, 24], [170, 44, 24, 24], [108, 82, 86, 36]])
            context.middleEastBoxes(
                dark, [[143, 92, 16, 26], [117, 52, 7, 13], [178, 52, 7, 13], [147, 52, 8, 13]])
            context.middleEastBoxes(shade, [[121, 92, 9, 20], [172, 92, 9, 20]])
            upper(context, light, wall)
            context.middleEastPaint([
                (light, [(106, 82), (106, 77), (196, 77), (196, 82)]), (light, [(126, 77), (151, 67), (176, 77)]),
                (wall, [(134, 76), (151, 69.4), (168, 76)]), (light, [(104, 121), (107, 117), (195, 117), (198, 121)]),
            ])
            context.middleEastBoxes(wall, [[106, 79, 90, 0.9]])
            for left in [109.0, 116, 135, 162, 181, 188] {
                context.middleEastBoxes(light, [[left, 85, 4.6, 32], [left - 1, 82, 6.6, 3]])
                context.middleEastBoxes(wall, [[left + 3.2, 85, 1.4, 32]])
            }
        }

        static let sand: NativeCountryDrawing = { context, ink in
            context.middleEastMold([
                (ink.stone, [(16, 136), (52, 124), (100, 119), (160, 119), (230, 116), (240, 136)]),
                (ink.slope, [(84, 136), (140, 127), (190, 124), (230, 122), (240, 136)]),
            ])
            context.ground(ink)
        }

        static func camel(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastAnimals.camel(
                context.middleEastPlaced(28 + 48 * travel, 128.4), ink, stride: travel * 22, load: ink.mid)
        }

        private static func upper(_ context: GraphicsContext, _ light: Color, _ wall: Color) {
            context.middleEastBoxes(
                light, [[107, 65, 88, 3], [107, 42, 26, 3], [169, 42, 26, 3], [138, 42, 26, 3]])
            context.middleEastPaint([
                (light, [(107, 42), (133, 32), (133, 42)]), (light, [(195, 42), (169, 32), (169, 42)]),
                (light, [(138, 42), (147, 36), (150, 29), (152, 29), (155, 36), (164, 42)]),
                (wall, [(151, 29), (152, 29), (155, 36), (164, 42), (153, 42)]),
            ])
            context.middleEastMold([(light, [(151, 19), (154, 23), (153, 28), (151, 30), (149, 28), (148, 23)])])
            for left in [109.0, 113, 125, 129, 139.6, 143.4, 156, 160, 171, 175, 187, 191] {
                context.middleEastBoxes(light, [[left - 0.6, 45, 3, 20]])
            }
        }
    }

    enum NativeYemenScene {
        static let valley: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 84, y: 52), radius: 15, ink)
            context.middleEastPaint([
                (ink.haze, [(44, 132), (72, 84), (80, 78), (112, 76), (120, 68), (220, 62), (220, 132)]),
                (ink.stone, [(30, 132), (60, 108), (66, 98), (98, 96), (106, 104), (220, 92), (220, 132)]),
            ])
            for left in [84.0, 100, 196, 210] { context.middleEastBoxes(ink.stone, [[left, 80, 1.4, 14]]) }
        }

        static let palace: NativeCountryDrawing = { context, ink in
            context.middleEastMold([
                (
                    ink.mid,
                    [
                        (106, 130), (112, 108), (110, 92), (116, 78), (126, 70), (160, 66), (190, 70), (200, 82),
                        (198, 100), (206, 130),
                    ]
                ),
                (
                    ink.ridge,
                    [(166, 70), (190, 72), (200, 84), (198, 102), (206, 130), (176, 130), (180, 104), (172, 88)]
                ),
                (ink.slope, [(114, 126), (118, 104), (116, 88), (124, 76), (134, 76), (128, 96), (130, 126)]),
            ])
            tower(context, ink, [112, 52, 20, 32], rows: 2)
            tower(context, ink, [178, 46, 20, 34], rows: 2)
            tower(context, ink, [128, 24, 52, 52], rows: 4)
            tower(context, ink, [142, 11, 24, 14], rows: 1)
        }

        static let orchard: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([(ink.ridge, [(76, 132), (92, 120), (220, 118), (220, 132)])])
            for (center, height) in [(196.0, 30.0), (211.0, 38.0), (182.0, 22.0)] {
                context.tree(center, base: 130, height: height, ink)
            }
            context.middleEastBoxes(ink.stone, [[112, 121, 58, 9]])
            context.middleEastMerlons(ink.stone, from: 112, to: 170, top: 121, step: 7)
            context.middleEastBoxes(ink.slope, [[112, 125, 58, 1]])
            context.ground(ink)
        }

        static func goats(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, coat) in [ink.pale, ink.roof, ink.accent].enumerated() {
                NativeMiddleEastAnimals.goat(
                    context.middleEastPlaced(28 + Double(index) * 22 + 56 * travel, 128.6, scale: 0.86), ink,
                    coat: coat,
                    stride: travel * 26 + Double(index))
            }
        }

        private static func tower(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: SIMD4<Double>, rows: Int
        ) {
            let brick = ink.roof.mix(with: ink.pale, by: 0.2), shade = ink.roof.mix(with: ink.deep, by: 0.25)
            let left = frame.x, top = frame.y, width = frame.z, edge = frame.z * 0.68
            context.middleEastBoxes(brick, [[left, top, edge, frame.w]])
            context.middleEastBoxes(shade, [[left + edge, top, width - edge, frame.w]])
            context.middleEastMerlons(ink.pale, from: left, to: left + width, top: top + 0.6, step: 4)
            context.middleEastBoxes(ink.pale, [[left - 0.6, top, width + 1.2, 1.4]])
            let step = (frame.w - 2) / Double(rows), count = max(Int(width / 8), 2), pitch = width / Double(count)
            for row in 0..<rows {
                let sill = top + 2 + step * Double(row)
                context.middleEastBoxes(ink.pale, [[left, sill + step - 1.8, width, 1]])
                for column in 0..<count {
                    let place = left + pitch * (Double(column) + 0.5) - 2.2
                    context.fill(
                        .middleEastArch([place, sill + 1.2, 4.4, step - 3.6], rise: 2.2), with: .color(ink.pale))
                    context.middleEastBoxes(ink.deep, [[place + 1.1, sill + 4, 2.2, step - 7]])
                }
            }
        }
    }
#endif
