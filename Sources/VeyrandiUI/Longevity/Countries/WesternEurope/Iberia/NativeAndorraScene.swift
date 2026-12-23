#if os(iOS)
    import SwiftUI

    enum NativeAndorraScene {
        static let valley: NativeCountryDrawing = { context, ink in
            context.westernEuropeShapes([
                (
                    ink.slope,
                    [
                        (104, 112), (116, 92), (124, 84), (132, 66), (138, 60), (146, 44), (154, 52), (166, 46),
                        (178, 28),
                        (188, 16), (196, 24), (204, 22), (212, 34), (220, 40), (220, 112),
                    ]
                ),
                (
                    ink.mid,
                    [
                        (188, 16), (196, 24), (204, 22), (212, 34), (220, 40), (220, 112), (190, 112), (184, 70),
                        (192, 46),
                    ]
                ),
                (ink.mid, [(146, 44), (154, 52), (150, 70), (156, 90), (140, 112), (142, 76)]),
                (ink.pale, [(178, 28), (188, 16), (190, 26), (184, 36), (186, 44), (176, 40)]),
                (ink.pale, [(204, 22), (212, 34), (208, 42), (203, 32)]),
                (ink.pale, [(138, 60), (146, 44), (147, 54), (141, 64)]),
            ])
            woods(context, ink)
        }

        static func woods(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShapes([
                (
                    ink.leaf,
                    [
                        (62, 126), (74, 107), (86, 100), (98, 90), (106, 86), (116, 74), (124, 78), (134, 70),
                        (146, 80),
                        (160, 76), (178, 64), (194, 56), (208, 60), (220, 52), (220, 126),
                    ]
                ),
                (
                    ink.westernEuropeForest,
                    [
                        (116, 74), (124, 78), (134, 70), (146, 80), (138, 92), (144, 108), (120, 120), (114, 104),
                        (120, 90),
                    ]
                ),
                (
                    ink.westernEuropeForest,
                    [(194, 56), (208, 60), (220, 52), (220, 120), (186, 120), (196, 88), (188, 74)]
                ),
                (ink.stone, [(100, 95), (107, 88), (112, 93), (110, 102), (102, 104)]),
                (ink.slope, [(107, 88), (112, 93), (110, 102), (106, 100)]),
                (ink.stone, [(198, 70), (207, 66), (212, 74), (206, 82), (199, 78)]),
                (ink.slope, [(207, 66), (212, 74), (206, 82), (205, 74)]),
            ])
            for (left, base, height) in [
                (76.0, 116.0, 16.0), (86.0, 112.0, 18.0), (95.0, 116.0, 21.0), (134.0, 100.0, 22.0),
                (176.0, 84.0, 18.0),
                (187.0, 82.0, 21.0), (214.0, 86.0, 24.0),
            ] {
                context.westernEuropeSpruce(CGPoint(x: left, y: base), height: height, ink)
            }
        }

        static let church: NativeCountryDrawing = { context, ink in
            nave(context, ink)
            tower(context, ink)
            belfry(context, ink)
        }

        static func nave(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let light = ink.westernEuropeSand, shade = light.mix(with: ink.mid, by: 0.34)
            context.westernEuropeShapes([
                (light, [(160, 90), (212, 90), (212, 116), (160, 116)]),
                (shade, [(204, 90), (212, 84), (220, 90), (220, 116), (204, 116)]),
                (ink.ridge, [(158, 91), (166, 75), (212, 75), (206, 91)]),
                (ink.deep, [(212, 75), (220, 87), (220, 91), (212, 80), (206, 91)]),
            ])
            for (left, top) in [
                (170.0, 81.0), (184.0, 81.0), (198.0, 81.0), (166.0, 86.0), (177.0, 86.0), (191.0, 86.0),
            ] {
                context.westernEuropeBars(ink.mid, [[left, top, 8, 0.9]])
            }
            context.westernEuropeBars(
                shade, [[176, 95, 5, 1.4], [196, 97, 5, 1.4], [170, 106, 5, 1.4], [197, 109, 5, 1.4]])
            context.westernEuropeArches(ink.deep, [[199, 101, 2.6, 6], [181.4, 101, 8, 15]])
            context.westernEuropeShapes([
                (ink.ridge, [(171, 100), (174, 94), (197, 94), (200, 100)]),
                (ink.westernEuropeBrown, [(170, 100), (201, 100), (201, 101.4), (170, 101.4)]),
            ])
            context.westernEuropeBars(ink.westernEuropeBrown, [[173, 101, 1.6, 15], [196.6, 101, 1.6, 15]])
        }

        static func tower(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let light = ink.westernEuropeSand, shade = light.mix(with: ink.mid, by: 0.34)
            context.westernEuropeShapes([
                (light, [(145, 116), (147, 40), (165, 40), (167, 116)]),
                (light.mix(with: ink.mid, by: 0.14), [(156, 40), (165, 40), (167, 116), (156.4, 116)]),
                (shade, [(161, 40), (165, 40), (167, 116), (162, 116)]),
            ])
            for (left, top, width) in [
                (148.6, 106.0, 5.0), (156.4, 110.0, 4.4), (150.0, 100.0, 4.0), (158.0, 103.0, 4.6), (147.4, 112.0, 4.6),
                (149.0, 86.4, 3.0), (149.4, 72.0, 3.0), (161.8, 90.0, 3.4), (161.6, 76.0, 3.0), (161.4, 62.0, 2.8),
            ] {
                context.westernEuropeBars(shade, [[left, top, width, 1.3]])
            }
            context.westernEuropeShapes([
                (ink.deep, [(142.6, 41.6), (169.4, 41.6), (168.6, 39.6), (143.4, 39.6)]),
                (ink.ridge, [(143.4, 39.6), (156, 27), (168.6, 39.6)]),
                (ink.deep, [(156, 27), (168.6, 39.6), (159.6, 39.6)]),
            ])
            context.westernEuropeBars(ink.mid, [[150, 34.6, 6, 0.8], [147.4, 37.2, 9, 0.8]])
            context.disc(CGPoint(x: 156, y: 26.4), 1.3, ink.deep)
        }

        static func belfry(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let line = ink.westernEuropeSand.mix(with: ink.mid, by: 0.55)
            for (floor, top) in [45.0, 58.0, 71.0, 84.0].enumerated() {
                let center = 156 - Double(floor) * 0.05
                context.westernEuropeArches(ink.pale, [[center - 5.2, top - 0.8, 10.4, 9.6]])
                context.westernEuropeArches(
                    ink.deep, [[center - 4.2, top + 0.8, 3.6, 7.4], [center + 0.6, top + 0.8, 3.6, 7.4]])
                context.westernEuropeBars(ink.pale, [[center - 0.6, top + 1.6, 1.2, 7.2]])
                context.westernEuropeArches(ink.deep, [[147.8 - Double(floor) * 0.3, top + 0.8, 1.3, 7]])
                context.westernEuropeArches(ink.deep, [[163 + Double(floor) * 0.3, top + 0.8, 1.3, 7]])
                guard floor < 3 else { continue }
                let left = 146.6 - Double(floor) * 0.4, width = 18.8 + Double(floor) * 0.8
                context.westernEuropeBars(line, [[left, top + 10, width, 0.9]])
            }
        }
    }
#endif
