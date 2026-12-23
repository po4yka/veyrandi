#if os(iOS)
    import SwiftUI

    enum NativeChinaScene {
        static let ranges: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.haze,
                .polygon([
                    (96, 132), (112, 92), (124, 70), (136, 62), (150, 46), (160, 50), (172, 34), (184, 40), (198, 30),
                    (210, 38), (220, 34), (220, 132),
                ]))
            let crest = [
                (62.0, 132.0), (84, 108), (102, 92), (118, 82), (130, 68), (142, 60), (154, 66), (168, 54), (182, 46),
                (196, 56), (208, 52), (220, 58),
            ]
            context.eastAsiaFill(ink.slope, .polygon(crest + [(220, 132)]))
            context.eastAsiaFill(
                ink.mid.mix(with: ink.pale, by: 0.22),
                .polygon([(142, 60), (154, 66), (162, 82), (158, 132), (134, 132), (150, 90)]),
                .polygon([(182, 46), (196, 56), (202, 74), (204, 132), (176, 132), (190, 80)]),
                .polygon([(118, 82), (130, 68), (128, 92), (136, 132), (110, 132), (122, 102)]))
            wall(&context, ink, Array(crest.dropFirst(2)), height: 2.6...4.4)
            tower(&context, ink, CGPoint(x: 142, y: 60), size: 10)
            tower(&context, ink, CGPoint(x: 182, y: 46), size: 12)
        }

        static let ridge: NativeCountryDrawing = { context, ink in
            let crest = [
                (18.0, 132.0), (40, 121), (60, 110), (78, 104), (98, 109), (120, 101), (140, 90), (154, 85),
                (180, 85), (196, 92), (208, 90), (220, 84),
            ]
            walkway(&context, ink)
            context.eastAsiaFill(ink.eastAsiaGrove, .polygon(crest + [(220, 132)]))
            context.eastAsiaFill(
                ink.leaf,
                .polygon([(44, 122), (62, 113), (60, 122), (66, 132), (30, 132)]),
                .polygon([(100, 111), (126, 101), (118, 112), (124, 126), (86, 130), (98, 120)]),
                .polygon([(186, 91), (196, 96), (192, 106), (198, 120), (172, 122), (184, 106)]))
            wall(&context, ink, crest, height: 1.6...10)
            tower(&context, ink, CGPoint(x: 78, y: 105), size: 15)
            tower(&context, ink, CGPoint(x: 167, y: 87), size: 27)
            lodge(&context, ink, CGPoint(x: 167, y: 60), width: 20)
        }

        private static func walkway(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.eastAsiaFill(
                ink.stone,
                .polygon([(180, 71), (196, 77), (208, 74), (220, 67), (220, 90), (180, 90)]))
            for merlon in 0..<7 {
                let across = 183 + Double(merlon) * 5.6
                let down = merlon < 3 ? 70.6 + Double(merlon) * 2.1 : 78 - Double(merlon) * 1.4
                context.eastAsiaFill(ink.stone, .box(across, down, 3, 5))
            }
            context.eastAsiaFill(
                ink.haze, .polygon([(180, 77), (196, 83), (208, 80.6), (220, 74), (220, 90), (180, 90)]))
        }

        static let pines: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.leaf.mix(with: ink.pale, by: 0.3),
                .eastAsiaLand([(60, 132), (96, 125), (132, 121), (166, 114), (196, 116), (220, 109)]))
            context.eastAsiaFill(
                ink.stone, .eastAsiaPad(150, 126, 17, 9), .eastAsiaPad(92, 130, 11, 5.4))
            context.eastAsiaFill(ink.eastAsiaDusk, .eastAsiaPad(154, 126.4, 9, 6), .eastAsiaPad(95, 130.2, 6, 3.4))
            for (center, base, height) in [
                (198.0, 124.0, 30.0), (214.0, 126.0, 22.0), (122.0, 129.0, 20.0), (170.0, 128.0, 15.0),
            ] {
                context.eastAsiaPine(center, base: base, height: height, ink)
            }
            context.ground(ink)
        }

        private static func wall(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ crest: [(Double, Double)],
            height: ClosedRange<Double>
        ) {
            let origin = crest[0].0, span = crest[crest.count - 1].0 - origin
            for (start, end) in zip(crest, crest.dropFirst()) {
                let grow = (height.upperBound - height.lowerBound) / span
                let near = height.lowerBound + grow * (start.0 - origin)
                let far = height.lowerBound + grow * (end.0 - origin)
                let tilt = (end.1 - start.1 - far + near) / (end.0 - start.0), step = max(near * 0.62, 1.9)
                context.eastAsiaFill(
                    ink.pale,
                    .polygon([
                        (start.0, start.1 - near), (end.0, end.1 - far), (end.0, end.1 + 1), (start.0, start.1 + 1),
                    ]))
                context.eastAsiaFill(
                    ink.stone,
                    .polygon([
                        (start.0, start.1 - near * 0.46), (end.0, end.1 - far * 0.46), (end.0, end.1 + 1),
                        (start.0, start.1 + 1),
                    ]))
                for place in stride(from: start.0, to: end.0 - step * 0.5, by: step) {
                    let top = start.1 - near + tilt * (place - start.0), wide = step * 0.56, rise = max(near * 0.3, 0.9)
                    context.eastAsiaFill(
                        ink.pale,
                        .polygon([
                            (place, top - rise), (place + wide, top - rise + tilt * wide),
                            (place + wide, top + 0.6 + tilt * wide),
                            (place, top + 0.6),
                        ]))
                    if near > 5 {
                        context.eastAsiaFill(ink.ridge, .box(place + wide * 0.26, top + near * 0.16, 1, 1.2))
                    }
                }
            }
        }
    }

    extension NativeChinaScene {
        private static func tower(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, size: Double
        ) {
            let half = size / 2, top = foot.y - size, split = foot.x + half * 0.36
            context.eastAsiaFill(
                ink.pale,
                .polygon([
                    (foot.x - half, top), (foot.x + half, top), (foot.x + half * 1.12, foot.y + 4),
                    (foot.x - half * 1.12, foot.y + 4),
                ]))
            context.eastAsiaFill(
                ink.stone,
                .polygon([(split, top), (foot.x + half, top), (foot.x + half * 1.12, foot.y + 4), (split, foot.y + 4)]))
            for index in 0..<6 {
                let left = foot.x - half * 1.06 + Double(index) * size * 0.182
                context.eastAsiaFill(
                    left > split - 0.6 ? ink.stone : ink.pale, .box(left, top - size * 0.1, size * 0.115, size * 0.12))
            }
            context.eastAsiaFill(ink.mid, .box(foot.x - half, top + size * 0.12, size, max(size * 0.04, 0.8)))
            for window in 0..<3 {
                context.eastAsiaFill(
                    ink.deep,
                    .eastAsiaArch(
                        foot.x - half * 0.78 + Double(window) * size * 0.29, top + size * 0.32, size * 0.15, size * 0.26
                    ))
            }
            guard size > 13 else { return }
            for course in [0.7, 0.86, 1.02] {
                context.eastAsiaFill(
                    ink.eastAsiaDusk, .box(foot.x - half * 1.03, top + size * course, size * 1.03, 0.8))
            }
        }

        private static func lodge(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, width: Double
        ) {
            let half = width / 2
            context.eastAsiaFill(ink.haze, .box(foot.x - half * 0.8, foot.y - 7, width * 0.8, 7))
            context.eastAsiaFill(ink.eastAsiaDusk, .box(foot.x + half * 0.3, foot.y - 7, half * 0.5, 7))
            context.eastAsiaFill(ink.deep, .eastAsiaArch(foot.x - 1.8, foot.y - 5.4, 3.6, 5.4))
            context.eastAsiaFill(
                ink.roof, .eastAsiaRoof(foot.x, foot.y - 6, height: 7.4, eave: half * 1.24, ridge: half * 0.62))
            context.eastAsiaFill(ink.ridge, .box(foot.x - half * 0.7, foot.y - 14, width * 0.7, 1.4))
        }

        static func kite(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let head = CGPoint(x: 96 + 54 * travel, y: 36 - 13 * travel)
            let reel = (154.6, 58.4), bridle = (Double(head.x) + 1, Double(head.y) + 6)
            let sag = ((reel.0 + bridle.0) / 2, (reel.1 + bridle.1) / 2 + 1.2)
            context.eastAsiaLine(ink.mid, [bridle, sag, reel], width: 0.7)
            for index in (1..<10).reversed() {
                let back = Double(index) * 6 + 2
                let wave = back * 0.16 - travel * 9
                let place = CGPoint(x: head.x - back, y: head.y + back * 0.18 + 3 * sin(wave))
                let radius = 4 - Double(index) * 0.2, slant = 1.4 * cos(wave)
                context.eastAsiaLine(
                    ink.deep,
                    [(place.x + slant, place.y - radius - 3), (place.x - slant, place.y + radius + 3)], width: 0.8)
                context.disc(place, radius, index.isMultiple(of: 2) ? ink.accent : ink.roof)
                context.disc(place, radius * 0.42, ink.pale)
            }
            dragon(&context, ink, head)
        }

        private static func dragon(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ head: CGPoint) {
            var local = context
            local.translateBy(x: head.x, y: head.y)
            local.eastAsiaFill(
                ink.roof,
                .polygon([(-6, 5), (-11, 2.6), (-7, 1), (-12, -2), (-7, -2.6), (-10, -7.4), (-3, -5), (1, 4)]))
            local.eastAsiaLine(ink.deep, [(-1, -4), (-5, -8), (-10, -9.6)], width: 1.2)
            local.eastAsiaLine(ink.deep, [(-5, -8), (-6, -11)], width: 1)
            local.eastAsiaFill(
                ink.accent,
                .eastAsiaSoft([
                    (-6, 1), (-5, -5.4), (0, -7), (4, -4), (8, -4.4), (11.6, -7), (14.4, -4.4), (12.4, -0.8), (5, 0.6),
                    (2, 4), (-3, 5.6),
                ]),
                .eastAsiaSoft([(-3, 2.6), (3, 3), (8, 3.4), (11, 2.4), (10, 5.4), (4, 7.4), (-2, 6)]))
            local.eastAsiaFill(
                ink.pale, .polygon([(6, 0.2), (7.4, 2.6), (8.4, -0.2)]),
                .polygon([(9.6, -0.4), (10.6, 1.8), (11.6, -1)]))
            local.eastAsiaLine(ink.roof, [(12, -3), (16.4, -1), (17, 2.6)], width: 0.9)
            local.disc(CGPoint(x: 0.6, y: -2.6), 1.9, ink.pale)
            local.disc(CGPoint(x: 1.1, y: -2.6), 0.9, ink.deep)
            local.eastAsiaLine(ink.roof, [(-1.6, -5.2), (2.8, -5)], width: 1)
        }
    }
#endif
