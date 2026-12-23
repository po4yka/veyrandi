#if os(iOS)
    import SwiftUI

    enum NativeBhutanScene {
        static let cliff: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (ink.haze, [(44, 138), (62, 112), (78, 98), (92, 84), (104, 74), (118, 80), (134, 72), (134, 138)])
            ])
            let rock = Path.polygon([
                (92, 138), (98, 112), (104, 98), (102, 86), (109, 70), (108, 56), (116, 42), (121, 31), (131, 25),
                (140, 16),
                (154, 13), (166, 8), (182, 11), (196, 7), (210, 12), (224, 9), (224, 138),
            ])
            context.middleEastInside(rock, ink.slope) { inner in
                inner.middleEastPaint([
                    (
                        ink.stone,
                        [
                            (92, 138), (98, 112), (104, 98), (102, 86), (109, 70), (108, 56), (116, 42), (121, 31),
                            (131, 25), (127, 44), (118, 60), (120, 78), (112, 96), (110, 116), (104, 138),
                        ]
                    ),
                    (
                        ink.mid,
                        [(150, 10), (146, 28), (152, 42), (147, 56), (156, 62), (162, 44), (157, 28), (162, 10)]
                    ),
                    (ink.mid, [(188, 6), (184, 26), (190, 44), (186, 60), (194, 72), (202, 50), (198, 28), (204, 8)]),
                    (ink.stone, [(166, 8), (163, 26), (168, 44), (166, 58), (174, 48), (173, 26), (180, 10)]),
                    (
                        ink.ridge,
                        [(136, 92), (150, 86), (176, 88), (204, 84), (224, 88), (224, 138), (120, 138), (128, 112)]
                    ),
                    (ink.mid, [(128, 96), (142, 98), (138, 116), (146, 138), (114, 138), (120, 114)]),
                    (ink.mid, [(168, 94), (182, 96), (180, 118), (190, 138), (164, 138), (172, 116)]),
                    (ink.pale, [(208.4, 60), (212, 60), (213.4, 92), (216, 124), (206, 124), (208, 92)]),
                    (ink.stone, [(210, 62), (211, 62), (211.4, 92), (213, 124), (210, 124)]),
                ])
            }
        }

        static let monastery: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (ink.stone, [(108, 92), (118, 86.6), (196, 84), (206, 87), (206, 91), (110, 97)]),
                (ink.ridge, [(110, 97), (206, 91), (202, 95), (116, 101)]),
            ])
            temple(context, [160, 45, 30, 24], tiers: 1, bays: 4, ink)
            temple(context, [134, 50, 26, 37], tiers: 2, bays: 3, ink)
            temple(context, [114, 71, 24, 19], tiers: 1, bays: 3, ink)
            temple(context, [154, 65, 26, 21], tiers: 1, bays: 4, ink)
            temple(context, [186, 61, 16, 26], tiers: 2, bays: 2, ink)
            context.middleEastPaint([
                (ink.pale, [(178, 82), (188, 78), (188, 86), (178, 88)]),
                (ink.stone, [(178, 82), (188, 78), (188, 79.4), (178, 83.4)]),
            ])
        }

        static let forest: NativeCountryDrawing = { context, ink in
            let green = ink.middleEastGreen
            context.middleEastMold([
                (
                    green.dark,
                    [(66, 138), (90, 118), (116, 110), (142, 114), (170, 108), (202, 112), (232, 106), (240, 138)]
                )
            ])
            for (center, base, height) in [
                (88.0, 124.0, 20.0), (100.0, 122.0, 27.0), (113.0, 122.0, 22.0), (131.0, 124.0, 25.0),
                (150.0, 122.0, 21.0),
                (168.0, 123.0, 28.0), (186.0, 124.0, 22.0), (202.0, 122.0, 30.0), (216.0, 123.0, 26.0),
            ] { pine(context, [center, base], height: height, green, ink) }
            context.middleEastMold([
                (green.shade, [(24, 138), (52, 126), (92, 121), (140, 123), (190, 121), (234, 123), (240, 138)]),
                (green.base, [(40, 138), (74, 127), (120, 124.6), (160, 127), (200, 125), (236, 128), (240, 138)]),
            ])
            for (center, size) in [(78.0, 8.0), (122.0, 9.0), (176.0, 8.0), (209.0, 10.0)] {
                context.middleEastClump([center, 130], width: size * 1.3, height: size * 0.66, ink.middleEastClay)
            }
            flags(context, ink)
            context.ground(ink)
        }

        static func crane(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var place = context.middleEastPlaced(
                30 + 33 * NativeMiddleEastWing.glide(travel), 106 - 54 * travel + 8 * sin(travel * .pi), scale: 0.88)
            place.rotate(by: .degrees(-12 + 8 * travel))
            NativeMiddleEastFlyers.crane(place, ink, travel)
        }

        private static func temple(
            _ context: GraphicsContext, _ frame: SIMD4<Double>, tiers: Int, bays: Int, _ ink: NativeCountryInk
        ) {
            let left = frame.x, top = frame.y, width = frame.z, foot = top + frame.w, clay = ink.middleEastClay
            context.middleEastPaint([
                (ink.pale, [(left + 0.8, top), (left + width - 0.8, top), (left + width, foot), (left, foot)]),
                (
                    ink.stone,
                    [
                        (left + width * 0.7, top), (left + width - 0.8, top), (left + width, foot),
                        (left + width * 0.7, foot),
                    ]
                ),
                (
                    clay.shade,
                    [
                        (left + 0.6, top + 1), (left + width - 0.6, top + 1), (left + width - 0.6, top + 5),
                        (left + 0.6, top + 5),
                    ]
                ),
            ])
            let step = width / Double(bays)
            for bay in 0..<bays {
                let spot = left + step * (Double(bay) + 0.5)
                context.disc(CGPoint(x: spot, y: top + 3), 0.9, ink.accent)
                for level in stride(from: top + 7.6, to: foot - 5, by: 9.4) {
                    context.middleEastBoxes(clay.dark, [[spot - 1.9, level, 3.8, 5.4]])
                    context.middleEastBoxes(ink.accent, [[spot - 2.4, level - 1, 4.8, 1.2]])
                    context.middleEastBoxes(ink.pale, [[spot - 1, level + 1.4, 2, 2]])
                }
            }
            for tier in 0..<tiers { roof(context, frame, tier, last: tiers - 1, ink) }
        }

        private static func roof(
            _ context: GraphicsContext, _ frame: SIMD4<Double>, _ tier: Int, last: Int, _ ink: NativeCountryInk
        ) {
            let half = (frame.z / 2 + 3.4) * (tier == 0 ? 1 : 0.6), base = frame.y + 1 - Double(tier) * 6.4,
                center = frame.x + frame.z / 2
            let clay = ink.middleEastClay, plain = last == 0, gold = plain ? clay : ink.middleEastSand
            context.middleEastPaint([
                (
                    gold.dark,
                    [
                        (center - half, base), (center + half, base), (center + half - 1, base + 1.4),
                        (center - half + 1, base + 1.4),
                    ]
                ),
                (
                    plain ? clay.base : ink.accent,
                    [
                        (center - half, base), (center - half * 0.46, base - 4.6),
                        (center + half * 0.46, base - 4.6), (center + half, base),
                    ]
                ),
                (
                    gold.shade,
                    [
                        (center + half * 0.3, base), (center + half * 0.2, base - 4.6),
                        (center + half * 0.46, base - 4.6), (center + half, base),
                    ]
                ),
            ])
            if tier < last {
                context.middleEastBoxes(clay.shade, [[center - half * 0.4, base - 6, half * 0.8, 2]])
            } else {
                context.middleEastBoxes(
                    ink.accent,
                    [[center - half * 0.16, base - 6, half * 0.32, 1.6], [center - 0.5, base - 9.4, 1, 4]])
            }
        }

        private static func pine(
            _ context: GraphicsContext, _ base: SIMD2<Double>, height: Double, _ tone: NativeMiddleEastTone,
            _ ink: NativeCountryInk
        ) {
            context.middleEastBoxes(ink.deep, [[base.x - 0.7, base.y - height * 0.2, 1.4, height * 0.24]])
            for tier in 0..<4 {
                let top = base.y - height + Double(tier) * height * 0.19, half = height * (0.1 + 0.045 * Double(tier))
                let foot = top + height * 0.3
                context.middleEastPaint([
                    (
                        tone.base,
                        [(base.x, top), (base.x + half, foot), (base.x, foot - height * 0.05), (base.x - half, foot)]
                    ),
                    (tone.shade, [(base.x, top), (base.x + half, foot), (base.x, foot - height * 0.05)]),
                ])
            }
        }

        private static func flags(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let sag = { (spot: Double) -> Double in 92 + 20 * (1 - pow((spot - 135) / 38, 2)) }
            let line = stride(from: 97.0, through: 173, by: 4).map { ($0, sag($0)) }
            context.middleEastLine(ink.pale, 0.8, line)
            for (index, spot) in stride(from: 103.0, to: 170, by: 6.4).map({ ($0, sag($0)) }).enumerated() {
                let color = [ink.pale, ink.roof, ink.leaf, ink.accent, ink.stone][index % 5]
                context.middleEastPaint([
                    (
                        color,
                        [
                            (spot.0 - 2, spot.1), (spot.0 + 2, spot.1), (spot.0 + 1.8, spot.1 + 5),
                            (spot.0 - 1.8, spot.1 + 5),
                        ]
                    )
                ])
            }
        }
    }
#endif
