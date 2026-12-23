#if os(iOS)
    import SwiftUI

    enum NativeEmiratesScene {
        static let quarter: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 92, y: 44), radius: 16, ink)
            context.middleEastPaint([
                (ink.slope, [(62, 112), (66, 88), (90, 88), (90, 78), (118, 78), (118, 112)]),
                (ink.slope, [(182, 112), (182, 56), (220, 56), (220, 112)]),
            ])
            tower(context, ink, [76, 68, 13, 30])
            context.palm(66, base: 112, height: 34, lean: -5, ink)
            context.palm(208, base: 80, height: 40, lean: 3, ink)
        }

        static let towers: NativeCountryDrawing = { context, ink in
            tower(context, ink, [168, 20, 28, 92])
            tower(context, ink, [112, 42, 21, 70])
            context.middleEastBoxes(ink.pale, [[96, 82, 62, 30]])
            context.middleEastBoxes(ink.stone, [[158, 74, 62, 38]])
            context.middleEastMerlons(ink.pale, from: 96, to: 158, top: 82, step: 5)
            context.middleEastMerlons(ink.stone, from: 158, to: 220, top: 74, step: 5)
            context.middleEastBoxes(ink.ridge, [[158, 78, 62, 1]])
            context.middleEastBoxes(ink.stone, [[96, 85.6, 62, 1]])
            for left in [101.0, 111, 137, 147] {
                context.fill(.middleEastArch([left, 91, 5.6, 11], rise: 4), with: .color(ink.ridge))
                context.middleEastBoxes(ink.pale, [[left + 2.4, 91, 0.9, 11]])
            }
            context.fill(.middleEastArch([121, 90, 12, 22], rise: 7), with: .color(ink.ridge))
            context.fill(.middleEastArch([123, 93, 8, 19], rise: 5), with: .color(ink.roof))
            context.middleEastArches(ink.deep, [164, 88, 52, 24], count: 4, rise: 0.8)
        }

        static let creek: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([(ink.ridge, [(50, 116), (56, 108), (220, 108), (220, 116)])])
            context.water(top: 113, from: 30, ink)
            context.ground(ink)
        }

        static func abra(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastBoats.abra(context.middleEastPlaced(42 + 88 * travel, 126.4), ink)
        }

        private static func tower(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: SIMD4<Double>) {
            let left = frame.x, top = frame.y, width = frame.z, edge = frame.z * 0.6,
                slot = min(width * 1.25, frame.w * 0.5)
            context.middleEastBoxes(
                ink.deep,
                [
                    [left - 3, top + slot + 6, width + 6, 0.9], [left - 3, top + slot + 12, width + 6, 0.9],
                ])
            context.middleEastBoxes(ink.pale, [[left, top, edge, frame.w]])
            context.middleEastBoxes(ink.stone, [[left + edge, top, width - edge, frame.w]])
            for index in 0..<3 {
                let place = left + edge * (0.12 + 0.3 * Double(index))
                context.fill(
                    .middleEastArch([place, top + 5, edge * 0.18, slot - 4], rise: 1.6), with: .color(ink.ridge))
            }
            for index in 0..<2 {
                let place = left + edge + (width - edge) * (0.18 + 0.4 * Double(index))
                context.fill(
                    .middleEastArch([place, top + 5, edge * 0.18, slot - 4], rise: 1.6), with: .color(ink.deep))
            }
            context.middleEastBoxes(ink.pale, [[left, top + slot * 0.52, edge, 1.4], [left - 1, top, width + 2, 2]])
            context.middleEastBoxes(
                ink.stone,
                [
                    [left + edge, top + slot * 0.52, width - edge, 1.4], [left + edge, top, width - edge + 1, 2],
                ])
            context.middleEastBoxes(ink.slope, [[left, top + slot + 2.6, width, 1.2]])
            context.middleEastMerlons(ink.pale, from: left, to: left + width, top: top, step: width / 4)
        }
    }

    enum NativeBahrainScene {
        static let desert: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 88, y: 50), radius: 17, ink)
            context.middleEastPaint([
                (ink.haze, [(36, 132), (78, 98), (112, 98), (122, 92), (176, 92), (188, 86), (220, 86), (220, 132)]),
                (ink.stone, [(30, 132), (70, 108), (130, 104), (220, 100), (220, 132)]),
            ])
        }

        static let tree: NativeCountryDrawing = { context, ink in
            let dark = ink.leaf.mix(with: ink.deep, by: 0.4)
            context.middleEastMold([
                (dark, [(82, 86), (88, 72), (104, 64), (124, 66), (134, 76), (128, 88), (108, 92), (92, 94)]),
                (dark, [(112, 60), (122, 44), (146, 36), (170, 42), (182, 56), (172, 70), (144, 74), (122, 72)]),
                (dark, [(164, 78), (172, 62), (192, 56), (212, 64), (218, 80), (206, 90), (184, 90)]),
            ])
            for (width, points) in [
                (6.5, [(152.0, 114.0), (148, 98), (138, 86), (120, 78)]),
                (5.5, [(154, 114), (160, 96), (174, 84), (192, 76)]),
                (5, [(152, 112), (152, 92), (148, 74), (146, 58)]), (2.6, [(138, 86), (122, 90), (106, 86), (98, 80)]),
                (2.6, [(149, 78), (160, 68), (164, 56)]), (2.4, [(147, 70), (136, 62), (132, 54)]),
                (2.6, [(172, 85), (186, 86), (202, 78)]),
            ] as [(Double, [(Double, Double)])] {
                context.middleEastLine(ink.deep, width, points)
            }
            context.middleEastMold([
                (ink.leaf, [(80, 80), (90, 66), (108, 60), (124, 64), (128, 74), (114, 78), (102, 74), (92, 82)]),
                (
                    ink.leaf,
                    [(110, 54), (124, 38), (148, 30), (172, 36), (184, 50), (174, 58), (160, 52), (144, 58), (126, 54)]
                ),
                (ink.leaf, [(166, 70), (178, 56), (196, 50), (214, 60), (220, 76), (208, 78), (196, 70), (180, 76)]),
            ])
        }

        static let sand: NativeCountryDrawing = { context, ink in
            context.middleEastMold([
                (
                    ink.slope,
                    [(22, 134), (54, 122), (96, 114), (150, 110), (196, 114), (230, 112), (240, 134), (130, 140)]
                )
            ])
            context.middleEastPaint([
                (ink.mid, [(150, 132), (178, 122), (204, 118), (220, 119), (220, 132)])
            ])
            for (center, width) in [(198.0, 13.0), (212.0, 9.0), (64.0, 7.0)] {
                context.middleEastShrub(center, base: 130, width: width, ink.leaf)
            }
            context.ground(ink)
        }

        static func gazelle(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let leap = abs(sin(travel * .pi * 3.4))
            NativeMiddleEastAnimals.gazelle(
                context.middleEastPlaced(48 + 46 * travel, 128 - 9 * leap), ink, leap: leap)
        }
    }

    enum NativeKuwaitScene {
        static let coast: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 74, y: 78), radius: 15, ink)
            context.middleEastPaint([(ink.haze, [(44, 118), (52, 106), (220, 104), (220, 118)])])
            context.middleEastBoxes(
                ink.slope,
                [
                    [56, 100, 14, 14], [72, 97, 10, 16], [84, 101, 18, 12], [196, 92, 24, 24], [180, 98, 14, 16],
                ])
            context.middleEastBoxes(
                ink.mid,
                [
                    [59, 103, 2, 4], [64, 103, 2, 4], [75, 100, 2, 4], [88, 104, 2, 4], [94, 104, 2, 4],
                    [201, 96, 3, 6], [209, 96, 3, 6],
                ])
        }

        static let boum: NativeCountryDrawing = { context, ink in
            let wood = ink.roof.mix(with: ink.deep, by: 0.35)
            context.middleEastLine(ink.deep, 2, [(132, 98), (124, 26)])
            context.middleEastLine(ink.deep, 1.6, [(190, 88), (186, 44)])
            context.middleEastSail(ink.pale, CGPoint(x: 92, y: 62), CGPoint(x: 164, y: 10), CGPoint(x: 172, y: 84))
            context.middleEastSail(ink.stone, CGPoint(x: 146, y: 22.6), CGPoint(x: 164, y: 10), CGPoint(x: 172, y: 84))
            context.middleEastSail(ink.pale, CGPoint(x: 172, y: 66), CGPoint(x: 210, y: 34), CGPoint(x: 212, y: 82))
            context.middleEastSail(ink.stone, CGPoint(x: 199, y: 43.2), CGPoint(x: 210, y: 34), CGPoint(x: 212, y: 82))
            context.middleEastLine(ink.deep, 1.5, [(89, 64), (167, 7.8)])
            context.middleEastLine(ink.deep, 1.3, [(170, 67.6), (212.6, 31.8)])
            context.middleEastHull(wood, [76, 74, 218, 84], dip: 106, keel: 126, inset: [28, 12])
            context.middleEastHull(ink.accent, [80, 79, 216.4, 88.6], dip: 110, keel: 112, inset: [44, 38])
            context.middleEastHull(wood, [83, 82.6, 215.6, 91], dip: 113, keel: 126, inset: [21, 9])
            context.middleEastHull(ink.pale, [99, 114, 208.6, 114], dip: 116, keel: 126, inset: [6, 4])
            context.middleEastLine(ink.deep, 2.4, [(72.6, 70), (78, 78)])
            context.middleEastBoxes(
                ink.deep, [[186, 84.6, 28, 1.4], [188, 86, 1.2, 8], [198, 86, 1.2, 6], [208, 86, 1.2, 4]])
        }

        static let sea: NativeCountryDrawing = { context, ink in
            context.water(top: 118, from: 34, ink)
            context.middleEastPaint([(ink.pale, [(94, 119.4), (112, 117.6), (206, 117.6), (214, 119.4)])])
            context.ground(ink)
        }

        static func gulls(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, spot) in [(24.0, 104.0), (42.0, 96.0), (14.0, 92.0)].enumerated() {
                let flap = cos((1 - travel) * .pi * 10 + Double(index) * 0.7) * 0.75 + 0.3
                NativeMiddleEastBoats.gull(
                    context.middleEastPlaced(spot.0 + 40 * travel, spot.1 - 62 * sin(travel * .pi / 2), scale: 1.1),
                    ink, flap: flap)
            }
        }
    }

    enum NativeQatarScene {
        static let desert: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 186, y: 38), radius: 19, ink)
            context.middleEastPaint([(ink.haze, [(34, 132), (70, 104), (120, 98), (220, 96), (220, 132)])])
        }

        static let fort: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (ink.slope, [(112, 76), (140, 72), (196, 74), (196, 84), (112, 86)]),
                (ink.pale, [(102, 80), (146, 74), (146, 120), (102, 116)]),
                (ink.stone, [(150, 74), (212, 79), (212, 117), (150, 120)]),
            ])
            context.middleEastMerlons(ink.pale, from: 112, to: 138, top: 77, step: 4.6)
            context.middleEastMerlons(ink.stone, from: 162, to: 204, top: 77, step: 4.6)
            context.middleEastBoxes(
                ink.ridge,
                [
                    [118, 90, 1.6, 5], [127, 90, 1.6, 5], [168, 90, 1.6, 5], [177, 90, 1.6, 5], [186, 90, 1.6, 5],
                    [195, 90, 1.6, 5],
                ])
            context.fill(.middleEastArch([172, 101, 11, 18], rise: 6), with: .color(ink.deep))
            tower(context, ink, [90, 64, 20, 53])
            tower(context, ink, [136, 50, 26, 71])
            context.middleEastBoxes(ink.pale, [[202, 60, 10, 58]])
            context.middleEastBoxes(ink.stone, [[212, 60, 8, 58]])
            context.middleEastMerlons(ink.pale, from: 201, to: 220, top: 60, step: 4.6)
            context.middleEastBoxes(ink.ridge, [[205, 68, 2, 5], [201, 76, 19, 1]])
        }

        static let sand: NativeCountryDrawing = { context, ink in
            context.middleEastMold([
                (ink.slope, [(90, 134), (120, 112), (150, 116), (200, 113), (232, 115), (240, 134), (130, 140)]),
                (
                    ink.mid,
                    [(20, 136), (44, 118), (72, 101), (100, 102), (126, 116), (170, 122), (230, 121), (240, 136)]
                ),
            ])
            for (center, width) in [(170.0, 9.0), (208.0, 14.0), (198.0, 9.0)] {
                context.middleEastShrub(center, base: 130, width: width, ink.leaf)
            }
            context.ground(ink)
        }

        static func oryx(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastAnimals.oryx(
                context.middleEastPlaced(40 + 44 * travel, 128, scale: 0.92), ink, stride: travel * 26)
        }

        private static func tower(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: SIMD4<Double>) {
            let left = frame.x, top = frame.y, width = frame.z, flare = 1.6
            for (start, end, color) in [(0.0, 0.5, ink.pale), (0.5, 0.8, ink.stone), (0.8, 1.0, ink.slope)] {
                context.middleEastPaint([
                    (
                        color,
                        [
                            (left + width * start, top), (left + width * end, top),
                            (left - flare + (width + flare * 2) * end, top + frame.w),
                            (left - flare + (width + flare * 2) * start, top + frame.w),
                        ]
                    )
                ])
            }
            context.middleEastMerlons(ink.pale, from: left - 0.6, to: left + width * 0.8, top: top, step: 4.4)
            context.middleEastMerlons(ink.stone, from: left + width * 0.8, to: left + width + 0.6, top: top, step: 4.4)
            context.middleEastBoxes(
                ink.ridge,
                [
                    [left - 0.6, top + 12, width + 1.2, 1.2], [left + width * 0.24, top + 4.4, 1.6, 4.6],
                    [left + width * 0.6, top + 4.4, 1.6, 4.6],
                ])
        }
    }
#endif
