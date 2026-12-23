#if os(iOS)
    import SwiftUI

    enum NativeEgyptScene {
        static let pyramids: NativeCountryDrawing = { context, ink in
            let far = NativeMiddleEastTone(light: ink.haze, base: ink.haze, shade: ink.stone, dark: ink.slope)
            pyramid(context, [94, 74, 27, 44], ridge: 9, far)
            pyramid(context, [206, 26, 60, 92], ridge: 18, ink.middleEastSand)
            pyramid(context, [147, 13, 66, 105], ridge: 20, ink.middleEastSand)
            casing(context, ink)
        }

        static let sphinx: NativeCountryDrawing = { context, ink in
            let sand = ink.middleEastSand
            context.middleEastMold([
                (sand.shade, [(42, 138), (70, 119), (104, 114), (150, 113), (234, 110), (244, 138)]),
                (sand.light, [(54, 134), (78, 118.4), (108, 115), (130, 116), (112, 119), (82, 122)]),
            ])
            body(context, ink)
            head(context, ink)
        }

        static let nile: NativeCountryDrawing = { context, ink in
            let green = ink.middleEastGreen
            context.middleEastDatePalm([210, 122], height: 50, lean: 3, ink)
            context.middleEastDatePalm([197, 122], height: 33, lean: -4, ink)
            context.middleEastMold([
                (green.shade, [(38, 134), (58, 121.4), (110, 119.4), (170, 119), (232, 116), (240, 134)]),
                (green.base, [(48, 134), (70, 122.4), (120, 121), (180, 121), (232, 118.4), (240, 134)]),
            ])
            for left in stride(from: 176.0, to: 222, by: 6.4) {
                context.middleEastPaint([
                    (
                        green.light,
                        [(left, 123), (left - 2.4, 116.4), (left + 0.6, 119.6), (left + 2, 114.6), (left + 2.6, 123)]
                    )
                ])
            }
            context.middleEastSea(top: 122.4, from: 10, ink)
            context.middleEastSwell(ink.slope, [[58, 126.4, 16], [102, 128, 18], [146, 126.4, 18], [190, 128, 16]])
            context.middleEastSwell(ink.pale, [[82, 128.6, 9], [128, 125.6, 10], [172, 128.8, 9]], height: 1.1)
            context.ground(ink)
        }

        static func felucca(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 21.5 + 34.5 * travel, bob = sin(travel * 12) * 0.5
            context.middleEastWake([left + 3, 128], travel: travel, ink)
            var place = context.middleEastPlaced(left, 128 + bob)
            place.rotate(by: .degrees(sin(travel * 12 + 0.8) * 1.4))
            let belly = 2 + sin(travel * 9) * 0.8
            let sail = Path { path in
                path.move(to: CGPoint(x: 31, y: -8))
                path.addQuadCurve(to: CGPoint(x: 6, y: -64), control: CGPoint(x: 22, y: -38))
                path.addQuadCurve(to: CGPoint(x: 1 - belly, y: -12), control: CGPoint(x: 6 - belly * 2.4, y: -36))
                path.addQuadCurve(to: CGPoint(x: 31, y: -8), control: CGPoint(x: 15, y: -4))
            }
            place.middleEastBoxes(ink.deep, [[18.6, -36, 1.6, 30]])
            place.middleEastInside(sail, ink.pale) { inner in
                inner.middleEastMold([
                    (ink.stone, [(6, -66), (12, -48), (13, -28), (12, -2), (34, -2), (34, -12), (24, -34)])
                ])
                for seam in [-46.0, -32.0, -19.0] {
                    inner.middleEastLine(ink.slope, 0.7, [(-6, seam + 3), (10, seam), (32, seam + 4)])
                }
            }
            place.middleEastLine(ink.middleEastClay.dark, 1.3, [(32.4, -6.6), (24, -26), (15, -45), (5.4, -65.4)])
            place.middleEastLine(ink.deep, 0.7, [(0 - belly * 0.4, -12), (3, -8)])
            let hull = Path.middleEastSmooth([
                (-1, -9), (8, -7), (20, -6.6), (32, -8), (40.6, -12), (38, -5), (31, 0), (18, 1), (5, 0), (0.6, -4),
            ])
            place.middleEastInside(hull, ink.pale) { inner in
                inner.middleEastLine(ink.accent, 1.8, [(-2, -8), (8, -6), (20, -5.6), (32, -7), (41, -11)])
                inner.middleEastMold([(ink.ridge, [(-2, -2.4), (18, -1.6), (38, -4.4), (40, 4), (-2, 4)])])
            }
            place.middleEastLine(ink.deep, 1.1, [(-2.4, -11.4), (-1.4, -5), (-2.2, 0)])
            place.middleEastSwell(ink.pale, [[30, 1, 12]], height: 2.2)
        }

        private static func pyramid(
            _ context: GraphicsContext, _ frame: SIMD4<Double>, ridge: Double, _ tone: NativeMiddleEastTone
        ) {
            let apex = (frame.x, frame.y), foot = frame.y + frame.w
            let whole = Path.polygon([apex, (frame.x + frame.z, foot), (frame.x - frame.z, foot)])
            context.middleEastInside(whole, tone.base) { inner in
                inner.middleEastPaint([(tone.shade, [apex, (frame.x + ridge, foot), (frame.x + frame.z + 2, foot)])])
                for (index, part) in stride(from: 0.22, to: 0.98, by: 0.11).enumerated() {
                    let level = frame.y + frame.w * part, shift = index.isMultiple(of: 2) ? 0.1 : 0.34
                    let half = frame.z * part, edge = frame.x + ridge * part
                    inner.middleEastBoxes(
                        tone.light,
                        [
                            [frame.x - half * (1 - shift), level, half * 0.5, 0.9],
                            [frame.x - half * (0.36 - shift * 0.4), level + 3.4, half * 0.26, 0.9],
                        ])
                    inner.middleEastBoxes(
                        tone.dark,
                        [[edge + (half - ridge * part) * shift, level + 1, (half - ridge * part) * 0.5, 0.9]])
                }
            }
        }

        private static func casing(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.middleEastPaint([
                (ink.pale, [(147, 13), (129.4, 41), (133, 39), (137, 43), (142, 39.4), (147, 44), (152.6, 40)]),
                (ink.stone, [(147, 13), (152.6, 40), (156, 44), (160, 39), (163.4, 41)]),
            ])
        }

        private static func body(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let tone = rock(ink), bark = ink.middleEastClay
            let trunk = Path.middleEastSmooth([
                (140, 117), (141, 104), (142, 93), (150, 88), (162, 89), (176, 92), (192, 93), (204, 91), (213, 95),
                (216, 104), (215, 117),
            ])
            context.middleEastInside(trunk, tone.shade) { inner in
                for (level, dip) in [(95.0, 1.0), (100.0, -1.0), (105.0, 1.4), (110.6, -0.6)] {
                    inner.middleEastLine(
                        tone.dark, 1.2,
                        [(138, level), (156, level + dip), (178, level + 1), (200, level - dip), (220, level)])
                }
                inner.middleEastMold([(tone.base, [(136, 84), (152, 86), (156, 98), (153, 120), (134, 120)])])
                inner.middleEastMold([
                    (tone.base, [(198, 90), (210, 92), (214, 104), (210, 114), (198, 114), (193, 103)])
                ])
                inner.middleEastLine(tone.dark, 0.9, [(196, 96), (193, 104), (197, 113)])
            }
            context.middleEastMold([
                (tone.dark, [(112, 115), (113, 109.6), (118, 107.6), (140, 106.6), (150, 108), (150, 116)]),
                (tone.base, [(104, 119), (105, 112.6), (110, 110), (136, 109), (156, 110), (158, 119)]),
                (tone.light, [(105.4, 113.6), (110, 110.4), (134, 109.6), (150, 111), (132, 112.4), (112, 113.4)]),
            ])
            context.middleEastLine(bark.dark, 0.8, [(104.6, 116), (108, 115.4), (112, 116)])
            context.middleEastLine(bark.dark, 0.8, [(105, 113.6), (108.4, 113), (112, 113.4)])
            for left in stride(from: 116.0, to: 152, by: 8) {
                context.middleEastBoxes(tone.shade, [[left, 113.4, 0.9, 5]])
            }
        }

        private static func head(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let tone = rock(ink)
            let nemes = Path.middleEastSmooth([
                (138, 66), (143, 60.4), (150, 59), (157, 60.6), (161.6, 67), (165, 78), (168.6, 90), (160, 93),
                (157, 88),
                (143, 88), (139, 94), (131, 90), (133.6, 78),
            ])
            context.middleEastInside(nemes, tone.base) { inner in
                for step in 0..<6 {
                    let level = 68 + Double(step) * 4.6
                    inner.middleEastLine(tone.dark, 1.1, [(157, level - 2), (163, level), (170, level + 4)])
                    inner.middleEastLine(tone.shade, 1.1, [(143, level - 2), (137, level), (129, level + 4)])
                }
            }
            context.middleEastPaint([(tone.shade, [(145, 84), (156, 84), (158, 95), (143, 95)])])
            let face = Path.middleEastSmooth([
                (141.6, 69), (144, 65.4), (150, 64.4), (156, 65.6), (158.4, 70), (157.6, 79), (154, 86), (149.6, 88),
                (145, 86), (142, 79),
            ])
            context.middleEastInside(face, tone.light) { inner in
                inner.middleEastMold([(tone.base, [(152, 62), (153, 72), (152, 80), (154, 90), (162, 88), (162, 62)])])
            }
            context.middleEastPaint([
                (tone.dark, [(141, 67.4), (150, 65.6), (159, 67.4), (158.6, 69.4), (150, 67.4), (141.4, 69.4)]),
                (tone.shade, [(148.8, 72), (151, 72), (152.2, 79), (147.4, 79)]),
                (tone.dark, [(147.4, 78), (152.2, 78), (152, 79.6), (147.8, 79.6)]),
            ])
            for eye in [145.8, 153.8] {
                context.middleEastMold([(ink.ridge, [(eye - 2.2, 73.4), (eye, 72.2), (eye + 2.2, 73.4), (eye, 74.6)])])
                context.middleEastLine(tone.dark, 0.7, [(eye - 2.4, 71), (eye, 70), (eye + 2.4, 71)])
            }
            context.middleEastMold([(ink.ridge, [(146.4, 82.4), (149.6, 81.6), (153, 82.4), (149.6, 83.6)])])
            context.middleEastMold([
                (tone.shade, [(139.6, 72), (141.8, 71), (142, 78), (140.4, 78)]),
                (tone.shade, [(158, 71), (160.2, 72), (159.6, 78), (157.8, 78)]),
            ])
        }

        private static func rock(_ ink: NativeCountryInk) -> NativeMiddleEastTone {
            let sand = ink.middleEastSand
            return NativeMiddleEastTone(
                light: sand.base.mix(with: ink.pale, by: 0.3), base: sand.shade.mix(with: ink.roof, by: 0.22),
                shade: sand.dark.mix(with: ink.roof, by: 0.36), dark: sand.dark.mix(with: ink.deep, by: 0.3))
        }
    }
#endif
