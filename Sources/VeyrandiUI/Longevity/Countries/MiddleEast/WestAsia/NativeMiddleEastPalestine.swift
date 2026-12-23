#if os(iOS)
    import SwiftUI

    enum NativePalestineScene {
        static let hills: NativeCountryDrawing = { context, ink in
            let green = ink.middleEastGreen, sand = ink.middleEastSand
            context.middleEastMold([
                (ink.haze, [(44, 138), (70, 104), (100, 84), (130, 72), (160, 66), (196, 70), (234, 66), (244, 138)])
            ])
            let slope = Path.middleEastSmooth([
                (48, 138), (70, 114), (92, 98), (112, 88), (140, 83), (176, 82), (234, 78), (244, 138),
            ])
            context.middleEastInside(slope, green.light) { inner in
                for (index, top) in [92.0, 101.0, 110.0, 119.0].enumerated() {
                    let start = 104 - Double(index) * 15
                    inner.middleEastMold([
                        (
                            index.isMultiple(of: 2) ? green.base : green.light,
                            [
                                (start - 14, 140), (start, top + 3), (start + 30, top - 1), (150, top - 2),
                                (190, top - 3), (240, top - 5), (240, 140),
                            ]
                        )
                    ])
                    let wall = [
                        (start - 6, top + 5.4), (start + 6, top + 2), (start + 30, top - 1), (150, top - 2),
                        (190, top - 3), (240, top - 5),
                    ]
                    inner.middleEastLine(sand.shade, 3.4, wall)
                    inner.middleEastLine(sand.light, 1, wall.map { ($0.0, $0.1 - 1.4) })
                    for step in 0..<18 {
                        let left = start + 8 + Double(step) * 7.6 + Double(index % 2) * 3
                        inner.middleEastBoxes(sand.dark, [[left, top - (left - start) * 0.026 - 0.6, 0.8, 2.6]])
                    }
                }
            }
        }

        static let village: NativeCountryDrawing = { context, ink in
            for (left, base, width) in [
                (106.0, 88.0, 15.0), (119.0, 85.0, 17.0), (134.0, 86.0, 14.0), (112.0, 94.0, 15.0), (126.0, 95.0, 17.0),
            ] { house(context, ink, left, base, width) }
            for (spot, height) in [(SIMD2(102.0, 94.0), 17.0), (SIMD2(147.0, 88.0), 21.0)] {
                context.middleEastFlame(spot, width: 5, height: height, ink.middleEastGreen)
            }
            for (spot, size) in [
                (SIMD2(84.0, 112.0), 12.0), (SIMD2(100.0, 108.0), 13.0), (SIMD2(118.0, 108.0), 13.0),
                (SIMD2(92.0, 121.0), 13.0), (SIMD2(112.0, 119.0), 14.0),
            ] {
                context.middleEastBoxes(ink.middleEastClay.dark, [[spot.x - 0.8, spot.y - 4, 1.6, 5]])
                context.middleEastClump([spot.x, spot.y - 2.6], width: size, height: size * 0.62, silver(ink))
            }
        }

        static let grove: NativeCountryDrawing = { context, ink in
            let sand = ink.middleEastSand, green = ink.middleEastGreen
            for (spot, width, height) in [
                (SIMD2(178.0, 87.0), 66.0, 26.0), (SIMD2(150.0, 78.0), 34.0, 24.0), (SIMD2(196.0, 74.0), 38.0, 27.0),
                (SIMD2(174.0, 62.0), 40.0, 26.0),
                (SIMD2(214.0, 92.0), 26.0, 22.0),
            ] {
                let tone = silver(ink)
                context.middleEastClump(
                    spot, width: width, height: height,
                    NativeMiddleEastTone(light: tone.shade, base: tone.shade, shade: tone.dark, dark: tone.dark))
            }
            trunk(context, ink)
            for (spot, width, height) in [
                (SIMD2(140.0, 86.0), 24.0, 16.0), (SIMD2(156.0, 66.0), 30.0, 20.0), (SIMD2(178.0, 50.0), 34.0, 23.0),
                (SIMD2(202.0, 60.0), 32.0, 21.0), (SIMD2(216.0, 80.0), 26.0, 18.0), (SIMD2(172.0, 74.0), 24.0, 14.0),
                (SIMD2(196.0, 82.0), 24.0, 14.0),
            ] {
                context.middleEastClump(spot, width: width, height: height, silver(ink))
                leaves(context, ink, spot, [width, height])
            }
            context.middleEastMold([
                (sand.shade, [(30, 138), (62, 125), (106, 122), (150, 121), (190, 119), (234, 119), (244, 138)]),
                (
                    green.base,
                    [(12, 138), (46, 127.4), (92, 124.6), (136, 125.6), (180, 124.4), (244, 123), (244, 138)]
                ),
            ])
            poppies(context, ink)
            context.ground(ink)
        }

        static func sunbird(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var place = context.middleEastPlaced(
                18 + 48 * NativeMiddleEastWing.glide(travel), 104 - 44 * travel - 4 * sin(travel * .pi * 4), scale: 1)
            place.rotate(by: .degrees(-16 + 10 * travel))
            NativeMiddleEastFlyers.sunbird(place, ink, NativeMiddleEastWing.beat(travel, count: 12.5))
        }

        private static func poppies(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let green = ink.middleEastGreen
            for (place, rise) in [
                (66.0, 5.0), (74.0, 7.0), (108.0, 6.0), (116.0, 4.6), (134.0, 6.4), (208.0, 6.6), (216.0, 5.0),
            ] {
                context.middleEastLine(green.dark, 0.9, [(place, 130), (place + 0.6, 130 - rise)])
                context.middleEastMold([
                    (
                        ink.roof,
                        [
                            (place - 1.6, 129.4 - rise), (place - 1, 127.4 - rise), (place + 0.8, 127 - rise),
                            (place + 2.6, 127.6 - rise), (place + 2.8, 129.6 - rise), (place + 0.6, 130.4 - rise),
                        ]
                    )
                ])
                context.disc(CGPoint(x: place + 0.7, y: 129 - rise), 0.6, ink.deep)
            }
        }

        private static func silver(_ ink: NativeCountryInk) -> NativeMiddleEastTone {
            NativeMiddleEastTone(
                light: ink.leaf.mix(with: ink.pale, by: 0.56), base: ink.leaf.mix(with: ink.stone, by: 0.42),
                shade: ink.leaf.mix(with: ink.mid, by: 0.4), dark: ink.leaf.mix(with: ink.deep, by: 0.44))
        }

        private static func house(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ left: Double, _ base: Double, _ width: Double
        ) {
            let sand = ink.middleEastSand, top = base - width * 0.6
            context.middleEastDome(
                CGPoint(x: left + width * 0.5, y: top + 0.6), width: width * 0.76, height: width * 0.34, sand.light,
                sand.shade)
            context.middleEastBoxes(sand.base, [[left, top, width * 0.68, base - top]])
            context.middleEastBoxes(sand.dark, [[left + width * 0.68, top, width * 0.32, base - top]])
            context.middleEastBoxes(sand.light, [[left - 0.4, top - 0.8, width + 0.8, 1.5]])
            context.fill(
                .middleEastArch([left + width * 0.14, base - width * 0.38, width * 0.18, width * 0.38], rise: 1.4),
                with: .color(ink.ridge))
            context.fill(
                .middleEastArch([left + width * 0.44, top + 3, width * 0.13, 3.4], rise: 1), with: .color(ink.ridge))
            context.fill(
                .middleEastArch([left + width * 0.8, top + 3, width * 0.1, 3.4], rise: 0.8), with: .color(ink.deep))
        }

        private static func trunk(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let bark = ink.middleEastClay, wood = ink.ridge.mix(with: ink.roof, by: 0.3),
                pale = ink.stone.mix(with: ink.roof, by: 0.22)
            let shape = Path.middleEastSmooth([
                (150, 126), (160, 119), (164, 108), (161, 97), (152, 88), (142, 80), (144, 76), (156, 82), (166, 88),
                (168, 76), (162, 62), (166, 58), (174, 70), (180, 82), (188, 79), (193, 73), (197, 75), (195, 81),
                (191, 88), (204, 82),
                (212, 78), (214, 82), (204, 91), (194, 98), (194, 108), (199, 118), (212, 126), (196, 125), (180, 127),
                (166, 125),
            ])
            context.middleEastInside(shape, wood) { inner in
                inner.middleEastMold([
                    (bark.dark, [(186, 126), (184, 108), (188, 92), (198, 78), (222, 70), (222, 130)])
                ])
                for (width, line) in [
                    (2.4, [(158.0, 125.0), (167, 114), (168, 100), (160, 90), (148, 80)]),
                    (2.0, [(172.0, 126.0), (175, 112), (173, 98), (172, 82), (167, 64)]),
                    (1.6, [(190.0, 124.0), (187, 112), (187, 98), (192, 88), (195, 77)]),
                ] { inner.middleEastLine(pale, width, line) }
                inner.middleEastMold([
                    (ink.deep, [(177, 122), (174.6, 113), (177, 104), (181, 101), (183, 108), (182, 117)])
                ])
                inner.middleEastLine(bark.dark, 1, [(164, 124), (171, 113), (170.6, 101), (165, 91)])
            }
        }

        private static func leaves(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ spot: SIMD2<Double>, _ size: SIMD2<Double>
        ) {
            let tone = silver(ink)
            for (index, part) in [
                SIMD2(-0.36, 0.3), SIMD2(-0.16, 0.62), SIMD2(0.08, 0.4), SIMD2(0.26, 0.66), SIMD2(0.36, 0.24),
                SIMD2(-0.06, 0.16),
            ].enumerated() {
                let place = SIMD2(spot.x + size.x * part.x, spot.y - size.y * part.y)
                context.middleEastPaint([
                    (
                        tone.light,
                        [
                            (place.x - 2.6, place.y + 1), (place.x, place.y - 0.6), (place.x + 2.8, place.y - 1.2),
                            (place.x + 0.4, place.y + 0.8),
                        ]
                    )
                ])
                if index.isMultiple(of: 2) { context.disc(CGPoint(x: place.x + 1.6, y: place.y + 2.2), 0.9, ink.deep) }
            }
        }
    }
#endif
