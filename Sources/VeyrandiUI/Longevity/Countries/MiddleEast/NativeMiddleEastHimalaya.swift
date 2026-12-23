#if os(iOS)
    import SwiftUI

    enum NativeBhutanScene {
        static let cliff: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (ink.haze, [(34, 132), (62, 104), (76, 92), (90, 98), (104, 80), (130, 100), (130, 132)]),
                (
                    ink.mid,
                    [
                        (100, 132), (106, 108), (103, 94), (112, 78), (110, 62), (119, 46), (117, 34), (129, 20),
                        (146, 14), (160, 7), (190, 10), (220, 6), (220, 132),
                    ]
                ),
                (ink.slope, [(119, 46), (117, 34), (129, 20), (146, 14), (138, 34), (142, 60), (130, 80), (128, 60)]),
                (ink.slope, [(103, 94), (112, 78), (122, 90), (118, 110), (124, 132), (100, 132), (106, 108)]),
                (ink.ridge, [(160, 7), (176, 9), (170, 28), (176, 60), (166, 86), (162, 50), (154, 28)]),
                (ink.ridge, [(200, 8), (220, 6), (220, 132), (208, 132), (202, 84), (208, 44)]),
                (ink.ridge, [(150, 92), (166, 88), (176, 104), (172, 132), (146, 132), (154, 112)]),
            ])
            for (center, base, width) in [(134.0, 24.0, 16.0), (186, 12, 20), (212, 30, 16), (114, 80, 11)] {
                context.middleEastShrub(center, base: base, width: width, ink.leaf)
            }
        }

        static let monastery: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (
                    ink.ridge,
                    [(114, 96), (124, 85), (150, 87), (184, 84), (220, 78), (220, 100), (176, 106), (140, 100)]
                )
            ])
            hall(context, ink, [196, 36, 20, 46], tiers: 2)
            hall(context, ink, [152, 40, 26, 48], tiers: 2)
            hall(context, ink, [178, 58, 19, 28], tiers: 1)
            hall(context, ink, [128, 60, 21, 27], tiers: 1)
            for (center, base, width) in [(126.0, 91.0, 11.0), (150, 92, 12), (182, 90, 14), (204, 88, 18)] {
                context.middleEastShrub(center, base: base, width: width, ink.leaf)
            }
        }

        static let forest: NativeCountryDrawing = { context, ink in
            context.cloud(128, 98, width: 74, ink)
            context.middleEastMold([
                (ink.ridge, [(26, 140), (62, 122), (104, 116), (150, 119), (196, 110), (236, 108), (240, 140)])
            ])
            for (center, base, height) in [
                (78.0, 129.0, 26.0), (91, 128, 36), (104, 129, 28), (170, 126, 30), (184, 124, 40), (199, 124, 34),
                (212, 122, 44),
            ] { context.conifer(center, base: base, height: height, ink) }
            context.middleEastFlags(ink, from: CGPoint(x: 91, y: 93), to: CGPoint(x: 129, y: 84), sag: 7, count: 7)
            context.ground(ink)
        }

        static func crane(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastBirds.crane(
                context.middleEastPlaced(32 + 44 * travel, 100 - 52 * travel), ink,
                flap: 0.25 + 0.75 * cos((1 - travel) * .pi * 10))
        }

        private static func hall(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: SIMD4<Double>, tiers: Int
        ) {
            let left = frame.x, top = frame.y, wide = frame.z, base = top + frame.w, edge = left + wide * 0.64
            let tile = ink.roof.mix(with: ink.deep, by: 0.3)
            context.middleEastPaint([
                (ink.pale, [(left + 1, top), (edge, top), (edge, base), (left, base)]),
                (ink.stone, [(edge, top), (left + wide - 1, top), (left + wide, base), (edge, base)]),
            ])
            context.middleEastBoxes(ink.roof, [[left + 0.8, top, wide - 1.6, 6]])
            let count = max(Int(wide / 6.4), 2), pitch = (wide - 3) / Double(count)
            for row in 0..<max(Int((frame.w - 10) / 11), 1) {
                for column in 0..<count {
                    let place = left + 1.5 + pitch * (Double(column) + 0.5), sill = top + 9 + Double(row) * 11
                    context.middleEastBoxes(ink.accent, [[place - 2, sill - 1.2, 4, 1.4]])
                    context.middleEastBoxes(ink.deep, [[place - 1.5, sill, 3, 5.4]])
                }
            }
            for tier in 0..<tiers {
                let eave = top - Double(tier) * 8.4, half = (wide / 2 + 4) * (1 - Double(tier) * 0.36),
                    middle = left + wide / 2
                if tier > 0 { context.middleEastBoxes(ink.roof, [[middle - half * 0.6, eave - 1, half * 1.2, 5]]) }
                context.middleEastPaint([
                    (
                        tile,
                        [
                            (middle - half - 1, eave - 0.6), (middle - half * 0.5, eave - 4.6),
                            (middle + half * 0.5, eave - 4.6),
                            (middle + half + 1, eave - 0.6), (middle + half - 1, eave + 1.2),
                            (middle - half + 1, eave + 1.2),
                        ]
                    )
                ])
                context.middleEastBoxes(ink.accent, [[middle - half + 1, eave + 0.6, half * 2 - 2, 1.1]])
            }
            let crown = top - Double(tiers - 1) * 8.4 - 4.6
            context.middleEastPaint([
                (
                    ink.accent,
                    [(left + wide / 2 - 2.4, crown), (left + wide / 2, crown - 6), (left + wide / 2 + 2.4, crown)]
                )
            ])
        }
    }

    enum NativeNepalScene {
        static let mountain: NativeCountryDrawing = { context, ink in
            context.middleEastPaint([
                (
                    ink.pale,
                    [
                        (36, 132), (58, 106), (74, 90), (88, 66), (96, 58), (106, 40), (114, 50), (121, 36), (128, 14),
                        (134, 8), (141, 20), (146, 40), (158, 54), (170, 50), (188, 70), (204, 72), (220, 86),
                        (220, 132),
                    ]
                ),
                (
                    ink.slope,
                    [
                        (134, 8), (141, 20), (146, 40), (158, 54), (170, 50), (188, 70), (204, 72), (220, 86),
                        (220, 132),
                        (140, 132), (146, 100), (134, 78), (140, 54), (131, 34),
                    ]
                ),
                (ink.stone, [(106, 40), (114, 50), (121, 36), (120, 58), (128, 80), (112, 92), (116, 70), (108, 58)]),
                (
                    ink.mid,
                    [
                        (36, 132), (58, 106), (74, 90), (80, 98), (90, 82), (98, 98), (108, 88), (120, 104), (132, 90),
                        (144, 106), (158, 88), (170, 98), (184, 84), (200, 96), (220, 92), (220, 132),
                    ]
                ),
            ])
        }

        static let stupa: NativeCountryDrawing = { context, ink in
            let center = 172.0
            for (half, top) in [(46.0, 116.0), (39.0, 110.0), (32.0, 104.0)] {
                context.middleEastBoxes(ink.pale, [[center - half, top, half * 1.36, 7]])
                context.middleEastBoxes(ink.stone, [[center + half * 0.36, top, half * 0.64, 7]])
                context.middleEastBoxes(ink.roof, [[center - half, top, half * 2, 1.4]])
            }
            context.middleEastDome(CGPoint(x: center, y: 104.4), width: 54, height: 31, ink.pale, ink.stone)
            context.middleEastBoxes(ink.accent, [[center - 26.6, 98, 53.2, 1.8]])
            context.middleEastBoxes(ink.pale, [[center - 10, 60, 13, 15]])
            context.middleEastBoxes(ink.stone, [[center + 3, 60, 7, 15]])
            context.middleEastBoxes(ink.accent, [[center - 11.4, 58, 22.8, 2.6]])
            for side in [-5.4, 3.4] {
                context.middleEastMold([
                    (
                        ink.deep,
                        [
                            (center + side - 3, 67.4), (center + side, 65), (center + side + 3.4, 66.6),
                            (center + side, 68.6),
                        ]
                    )
                ])
                context.disc(CGPoint(x: center + side + 0.2, y: 67), 0.9, ink.accent)
            }
            context.middleEastLine(
                ink.roof, 1, [(center - 1.4, 68.6), (center - 0.2, 70.6), (center - 1.6, 71.6), (center, 73)])
            for ring in 0..<8 {
                let half = 8.6 - Double(ring) * 0.9
                context.middleEastBoxes(
                    ring.isMultiple(of: 2) ? ink.accent : ink.roof,
                    [
                        [center - half, 55.4 - Double(ring) * 2.6, half * 2, 2.7]
                    ])
            }
            context.middleEastPaint([
                (ink.accent, [(center - 5, 37), (center + 5, 37), (center + 3, 33.4), (center - 3, 33.4)]),
                (ink.accent, [(center - 1.6, 33.6), (center, 25), (center + 1.6, 33.6)]),
            ])
        }

        static let trail: NativeCountryDrawing = { context, ink in
            context.middleEastFlags(ink, from: CGPoint(x: 172, y: 32), to: CGPoint(x: 98, y: 110), sag: 9, count: 15)
            context.middleEastFlags(ink, from: CGPoint(x: 172, y: 32), to: CGPoint(x: 230, y: 92), sag: 8, count: 11)
            context.middleEastMold([
                (ink.slope, [(16, 140), (50, 124), (88, 117), (130, 122), (180, 121), (234, 118), (240, 140)])
            ])
            for (center, width) in [(196.0, 18.0), (212, 24), (146, 12)] {
                context.middleEastShrub(center, base: 130, width: width, ink.leaf)
                for (shift, lift) in [(-0.24, 0.24), (0.04, 0.36), (0.26, 0.2)] {
                    context.disc(CGPoint(x: center + width * shift, y: 130 - width * lift), 1.5, ink.roof)
                }
            }
            context.ground(ink)
        }

        static func yak(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastAnimals.yak(context.middleEastPlaced(32 + 46 * travel, 128), ink, stride: travel * 20)
        }
    }

    extension GraphicsContext {
        func middleEastFlags(_ ink: NativeCountryInk, from start: CGPoint, to end: CGPoint, sag: Double, count: Int) {
            func spot(_ part: Double) -> CGPoint {
                CGPoint(
                    x: start.x + (end.x - start.x) * part,
                    y: start.y + (end.y - start.y) * part + sag * 4 * part * (1 - part))
            }
            middleEastLine(ink.ridge, 0.7, (0...12).map { (spot(Double($0) / 12).x, spot(Double($0) / 12).y) })
            let colors = [ink.mid, ink.pale, ink.roof, ink.leaf, ink.accent]
            for index in 0..<count {
                let place = spot((Double(index) + 0.8) / (Double(count) + 0.6))
                middleEastBoxes(colors[index % 5], [[place.x - 1.6, place.y, 3.2, 3.8]])
            }
        }
    }
#endif
