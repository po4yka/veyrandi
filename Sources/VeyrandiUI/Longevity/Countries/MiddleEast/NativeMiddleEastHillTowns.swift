#if os(iOS)
    import SwiftUI

    enum NativePalestineScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 150, y: 38), radius: 14, ink)
            context.fill(.hill(56...300, peak: CGPoint(x: 176, y: 72)), with: .color(ink.haze))
            for level in 0..<5 {
                let inset = Double(level) * 16
                context.fill(
                    .hill((26 + inset)...(214 - inset), peak: CGPoint(x: 116 - inset * 0.1, y: 52 - inset * 0.6)),
                    with: .color(level.isMultiple(of: 2) ? ink.slope : ink.stone))
            }
        }

        static let village: NativeCountryDrawing = { context, ink in
            context.middleEastMold([
                (ink.mid, [(96, 140), (112, 116), (134, 98), (164, 84), (200, 76), (236, 74), (240, 140)])
            ])
            for spot in [
                CGRect(x: 184, y: 44, width: 24, height: 40), CGRect(x: 160, y: 56, width: 22, height: 36),
                CGRect(x: 204, y: 62, width: 26, height: 36), CGRect(x: 138, y: 74, width: 22, height: 32),
                CGRect(x: 176, y: 76, width: 28, height: 32),
            ] { house(context, ink, spot) }
            for (center, base, height) in [(133.0, 108.0, 24.0), (170.0, 110.0, 18.0), (211.0, 110.0, 24.0)] {
                context.cypress(center, base: base, height: height, ink)
            }
        }

        static let grove: NativeCountryDrawing = { context, ink in
            let silver = ink.leaf.mix(with: ink.pale, by: 0.25)
            context.middleEastPaint([(ink.ridge, [(38, 132), (48, 118), (108, 116), (220, 108), (220, 132)])])
            for (index, left) in stride(from: 52.0, to: 214, by: 13).enumerated() {
                let top = 119 - max(0, left - 108) * 0.07
                context.middleEastBoxes(
                    index.isMultiple(of: 2) ? ink.stone : ink.slope,
                    [
                        [left, top, 11, 3.4], [left + 6, top + 4.4, 11, 3.4],
                    ])
            }
            for (points, width) in [
                ([(86.0, 120.0), (83, 108), (88, 98), (82, 88)], 6.0), ([(90, 120), (92, 106), (100, 96)], 4.6),
                ([(85, 104), (76, 98), (70, 92)], 3),
            ] as [([(Double, Double)], Double)] {
                context.middleEastLine(ink.deep, width, points)
            }
            context.middleEastMold([
                (ink.leaf, [(56, 98), (55, 88), (64, 80), (76, 83), (80, 92), (74, 101), (63, 102)]),
                (ink.leaf, [(70, 88), (69, 76), (80, 67), (94, 68), (101, 78), (96, 89), (82, 93)]),
                (ink.leaf, [(92, 98), (91, 87), (100, 79), (112, 83), (117, 93), (110, 102), (99, 103)]),
                (silver, [(58, 90), (64, 82.4), (74, 84.6), (70, 90), (62, 92)]),
                (silver, [(72, 78), (80, 69), (92, 70), (90, 76), (82, 78), (76, 83)]),
                (silver, [(94, 90), (100, 81.4), (110, 84.6), (108, 90), (100, 91)]),
            ])
            context.ground(ink)
        }

        static func sunbird(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastBirds.sunbird(
                context.middleEastPlaced(30 + 78 * travel, 92 - 44 * sin(travel * .pi * 0.56), scale: 1.2), ink,
                flap: 0.25 + 0.75 * cos((1 - travel) * .pi * 10))
        }

        private static func house(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            let left = frame.minX, top = frame.minY, width = frame.width, edge = width * 0.62
            context.middleEastDome(
                CGPoint(x: left + width * 0.5, y: top + 1), width: width * 0.68, height: 9, ink.pale, ink.stone)
            context.middleEastBoxes(ink.pale, [[left, top, edge, frame.height]])
            context.middleEastBoxes(
                ink.stone, [[left + edge, top, width - edge, frame.height], [left, top + 2.4, edge, 0.9]])
            context.middleEastArches(ink.deep, [left + 1, top + 6, edge - 2, 8], count: 2, rise: 0.8)
            context.fill(
                .middleEastArch([left + edge + width * 0.1, top + 7, width * 0.18, 8], rise: 2), with: .color(ink.deep))
            context.fill(
                .middleEastArch([left + edge * 0.34, top + 18, edge * 0.34, 12], rise: 3), with: .color(ink.leaf))
        }
    }

    enum NativeSyriaScene {
        static let town: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (ink.haze, [(48, 132), (62, 100), (80, 100), (80, 90), (98, 90), (98, 100), (220, 100), (220, 132)])
            ])
            for (left, top, width) in [(172.0, 62.0, 22.0), (196, 46, 24)] {
                context.middleEastBoxes(ink.slope, [[left, top, width, 110 - top]])
                context.middleEastArches(ink.ridge, [left + 2, top + 8, width - 4, 10], count: 3)
                context.middleEastBoxes(ink.mid, [[left - 1, top, width + 2, 2.4]])
            }
            context.dome(208, base: 46, width: 18, height: 12, ink.mid)
            context.cypress(191, base: 112, height: 62, ink)
        }

        static let aqueduct: NativeCountryDrawing = { context, ink in
            var channel = Path.polygon([(148, 40), (220, 66), (220, 122), (148, 122)])
            channel.addPath(.middleEastArch([157, 66, 17, 60], rise: 9))
            channel.addPath(.middleEastArch([183, 78, 15, 50], rise: 8))
            channel.addPath(.middleEastArch([205, 88, 12, 40], rise: 6))
            context.fill(channel, with: .color(ink.pale), style: FillStyle(eoFill: true))
            context.middleEastPaint([
                (ink.stone, [(148, 46), (220, 72), (220, 74), (148, 48.4)]),
                (ink.stone, [(148, 40), (153, 42), (153, 122), (148, 122)]),
                (ink.stone, [(157, 75), (160, 70), (160, 122), (157, 122)]),
                (ink.stone, [(183, 86), (186, 81), (186, 122), (183, 122)]),
                (
                    ink.pale,
                    [(92, 122), (100, 100), (107, 100), (107, 86), (114, 86), (114, 74), (124, 74), (124, 122)]
                ),
                (
                    ink.stone,
                    [(124, 74), (130, 74), (130, 86), (137, 86), (137, 100), (144, 100), (150, 122), (124, 122)]
                ),
            ])
            context.middleEastBoxes(
                ink.slope,
                [
                    [104, 104, 12, 1.4], [110, 92, 9, 1.4], [100, 113, 14, 1.4], [128, 104, 9, 1.4], [127, 92, 7, 1.4],
                ])
        }

        static let bank: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([(ink.ridge, [(40, 132), (50, 114), (220, 114), (220, 132)])])
            context.ground(ink)
        }

        static func norias(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            wheel(context.middleEastPlaced(68, 103), ink, radius: 15.5, turn: -travel * 1.7)
            wheel(context.middleEastPlaced(126, 75), ink, radius: 43, turn: travel * 1.1)
            context.water(top: 114, from: 34, ink)
            context.middleEastBoxes(ink.pale, [[58, 113, 28, 1.4], [98, 113, 48, 1.4]])
            context.ground(ink)
        }

        private static func wheel(
            _ context: GraphicsContext, _ ink: NativeCountryInk, radius: Double, turn: Double
        ) {
            let wood = ink.roof.mix(with: ink.deep, by: 0.35), beam = radius * 0.055
            var turned = context
            turned.rotate(by: .radians(turn))
            for (share, width) in [(0.93, 1.6), (0.76, 1.1)] {
                let reach = radius * share
                turned.stroke(
                    Path(ellipseIn: CGRect(x: -reach, y: -reach, width: reach * 2, height: reach * 2)),
                    with: .color(wood), lineWidth: beam * width)
            }
            for index in 0..<24 {
                turned.rotate(by: .radians(.pi / 12))
                turned.middleEastBoxes(
                    index.isMultiple(of: 2) ? ink.accent : wood,
                    [
                        [radius * 0.88, -beam * 0.7, radius * 0.17, beam * 1.6]
                    ])
                if index.isMultiple(of: 3) {
                    turned.middleEastPaint([
                        (
                            wood,
                            [
                                (0, -radius * 0.1), (radius * 0.92, -beam * 0.46), (radius * 0.92, beam * 0.46),
                                (0, -radius * 0.04),
                            ]
                        ),
                        (
                            wood,
                            [
                                (0, radius * 0.1), (radius * 0.92, beam * 0.46), (radius * 0.92, -beam * 0.46),
                                (0, radius * 0.04),
                            ]
                        ),
                    ])
                }
            }
            turned.disc(.zero, radius * 0.15, ink.accent)
            turned.disc(.zero, radius * 0.07, ink.deep)
        }
    }
#endif
