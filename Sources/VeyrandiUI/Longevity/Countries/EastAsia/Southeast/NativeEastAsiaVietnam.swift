#if os(iOS)
    import SwiftUI

    enum NativeVietnamScene {
        static let islands: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 106, y: 40), radius: 13, ink)
            for (frame, color) in [
                (CGRect(x: 58, y: 84, width: 28, height: 29), ink.haze),
                (CGRect(x: 118, y: 48, width: 36, height: 65), ink.haze),
                (CGRect(x: 82, y: 70, width: 30, height: 43), ink.slope),
                (CGRect(x: 192, y: 44, width: 40, height: 69), ink.slope),
            ] {
                context.eastAsiaFill(color, karst(frame))
            }
        }

        static let karsts: NativeCountryDrawing = { context, ink in
            for frame in [
                CGRect(x: 108, y: 74, width: 30, height: 42), CGRect(x: 186, y: 60, width: 44, height: 56),
                CGRect(x: 144, y: 24, width: 48, height: 92),
            ] {
                cliff(&context, ink, frame)
                foliage(&context, ink, frame)
            }
        }

        private static func cliff(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            let shape = karst(frame), left = Double(frame.minX), top = Double(frame.minY)
            let width = Double(frame.width), height = Double(frame.height)
            context.eastAsiaFill(ink.mid, shape)
            var face = context
            face.clip(to: shape)
            face.eastAsiaFill(
                ink.stone,
                .polygon([
                    (left - 2, top), (left + width * 0.5, top), (left + width * 0.42, top + height * 0.3),
                    (left + width * 0.56, top + height * 0.5), (left + width * 0.42, top + height * 0.74),
                    (left + width * 0.5, top + height), (left - 2, top + height),
                ]))
            face.eastAsiaFill(
                ink.haze,
                .polygon([
                    (left - 2, top + height * 0.3), (left + width * 0.2, top + height * 0.26),
                    (left + width * 0.26, top + height * 0.5),
                    (left + width * 0.16, top + height * 0.7), (left + width * 0.2, top + height),
                    (left - 2, top + height),
                ]))
            for (across, from, length) in [
                (0.34, 0.5, 0.2), (0.3, 0.76, 0.12), (0.66, 0.5, 0.22), (0.8, 0.58, 0.24), (0.6, 0.78, 0.12),
            ] {
                let place = left + width * across
                face.eastAsiaLine(
                    across < 0.5 ? ink.eastAsiaDusk : ink.ridge,
                    [(place, top + height * from), (place + width * 0.03, top + height * (from + length))], width: 1.1)
            }
            face.eastAsiaFill(ink.ridge, .box(left - 2, top + height - 5.4, width + 4, 6))
        }

        private static func foliage(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            let left = Double(frame.minX), top = Double(frame.minY), width = Double(frame.width),
                height = Double(frame.height)
            let cap = [
                (-0.1, 0.0), (1.1, 0.0), (1.1, 0.44), (0.94, 0.34), (0.86, 0.46), (0.76, 0.26), (0.64, 0.38),
                (0.54, 0.2),
                (0.44, 0.3), (0.34, 0.18), (0.24, 0.36), (0.14, 0.26), (0.07, 0.36), (-0.1, 0.3),
            ]
            for (across, down, share) in [
                (0.1, 0.3, 0.16), (0.18, 0.18, 0.2), (0.32, 0.09, 0.24), (0.52, 0.06, 0.26), (0.7, 0.09, 0.24),
                (0.85, 0.2, 0.2), (0.95, 0.36, 0.16),
            ] {
                context.eastAsiaBush(
                    left + width * across, base: top + height * down, width: width * share, ink.eastAsiaGrove)
            }
            var crown = context
            crown.clip(to: karst(frame))
            crown.eastAsiaFill(ink.eastAsiaGrove, .polygon(cap.map { (left + $0.0 * width, top + $0.1 * height) }))
            crown.eastAsiaFill(
                ink.leaf,
                .polygon(cap.map { (left + ($0.0 * 0.74 + 0.06) * width, top + ($0.1 * 0.72 + 0.02) * height) }))
            for (across, down, share) in [(0.7, 0.66, 0.24), (0.24, 0.62, 0.2), (0.86, 0.76, 0.16)] {
                context.eastAsiaFill(
                    ink.eastAsiaGrove,
                    .eastAsiaPad(left + width * across, top + height * down, width * share, width * share * 0.5))
                context.eastAsiaFill(
                    ink.leaf,
                    .eastAsiaPad(
                        left + width * (across - 0.02), top + height * down - 0.8, width * share * 0.7,
                        width * share * 0.36))
            }
        }
    }

    extension NativeVietnamScene {
        private static func karst(_ frame: CGRect) -> Path {
            let shares = [
                (0.08, 1.0), (-0.02, 0.9), (0.02, 0.62), (0.07, 0.34), (0.22, 0.08), (0.44, 0.0), (0.68, 0.03),
                (0.88, 0.2),
                (0.98, 0.52), (1.03, 0.9), (0.93, 1.0),
            ]
            return .eastAsiaLand(
                shares.map { (Double(frame.minX + $0.0 * frame.width), Double(frame.minY + $0.1 * frame.height)) },
                floor: Double(frame.maxY))
        }

        static let bay: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(ink.mid, .polygon([(22, 132), (36, 113), (220, 113), (220, 132)]))
            context.eastAsiaFill(ink.slope, .box(108, 115.4, 30, 1), .box(146, 115.4, 46, 1), .box(190, 115.4, 30, 1))
            for (body, shade) in [
                (
                    [
                        (80.0, 117.0), (78, 110), (73, 104), (71, 97), (75, 91), (82, 88), (87, 90), (90, 95), (86, 99),
                        (87, 106), (90, 112), (90, 117),
                    ],
                    [
                        (86.0, 117.0), (85, 108), (83, 100), (85, 90), (90, 95), (86, 99), (87, 106), (90, 112),
                        (90, 117),
                    ]
                ),
                (
                    [
                        (97.0, 117.0), (97, 110), (95, 102), (92, 96), (96, 90), (103, 88), (109, 92), (111, 99),
                        (107, 105), (107, 112), (108, 117),
                    ],
                    [
                        (103.0, 117.0), (103, 108), (101, 99), (105, 89), (109, 92), (111, 99), (107, 105), (107, 112),
                        (108, 117),
                    ]
                ),
            ] {
                context.eastAsiaFill(ink.stone, .polygon(body))
                context.eastAsiaFill(ink.ridge, .polygon(shade))
            }
            for (center, base, width) in [
                (80.0, 92.0, 11.0), (76.0, 96.0, 6.0), (102.0, 91.6, 12.0), (95.0, 95.0, 6.0),
            ] {
                context.eastAsiaFill(ink.eastAsiaGrove, .eastAsiaPad(center, base, width, 4.6))
                context.eastAsiaFill(ink.leaf, .eastAsiaPad(center - 0.8, base - 0.8, width * 0.74, 3.6))
            }
            context.eastAsiaFill(ink.slope, .box(76, 116.4, 17, 1), .box(94, 116.4, 17, 1))
            context.eastAsiaRipples(
                [(46, 120, 16), (112, 119.6, 20), (150, 124.4, 18), (196, 119.6, 16), (72, 125.6, 18)], ink.pale)
            context.ground(ink)
        }

        static func junk(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 42 + 88 * travel, y: 0.6 * sin(travel * 16))
            local.rotate(by: .degrees(0.8 * sin(travel * 14)))
            local.eastAsiaRipples([(-20, 124.6, 16), (-32, 127, 24), (4, 127.8, 42)], ink.pale)
            for (mast, height, width) in [(8.0, 25.0, 13.0), (25.0, 36.0, 18.0), (42.0, 28.0, 14.0)] {
                sail(&local, ink, CGPoint(x: mast, y: 112), CGSize(width: width, height: height))
            }
            local.eastAsiaFill(ink.deep, .polygon([(-5, 116), (-1, 116), (0, 127), (-6, 126)]))
            local.eastAsiaFill(ink.pale, .box(4, 111.6, 34, 4.6))
            for window in 0..<8 { local.eastAsiaFill(ink.deep, .box(5.6 + Double(window) * 4.1, 112.8, 2.2, 2.2)) }
            local.eastAsiaFill(ink.accent, .box(2.6, 110.4, 36.8, 1.4))
            local.eastAsiaFill(
                ink.roof,
                .polygon([
                    (-6, 108.6), (-1, 110.4), (4, 115.4), (40, 115.6), (48, 112.4), (56, 108.6), (53, 117), (47, 125.6),
                    (42, 127), (4, 127), (-1, 124), (-5, 116),
                ]))
            local.eastAsiaFill(
                ink.roof.mix(with: ink.deep, by: 0.3),
                .polygon([(-3.6, 119.6), (51.4, 119.6), (47, 125.6), (42, 127), (4, 127), (-1, 124)]))
            local.eastAsiaLine(ink.accent, [(-4, 113.6), (4, 118), (42, 118), (53, 112.6)], width: 1.3)
        }

        private static func sail(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ size: CGSize
        ) {
            let width = size.width, height = size.height
            let front = [(-0.42, 0.04), (-0.48, 0.4), (-0.46, 0.8), (-0.12, 1.0)]
            let back = [(0.34, 0.76), (0.52, 0.5), (0.58, 0.24), (0.54, 0.04)]
            context.eastAsiaFill(ink.deep, .box(foot.x - 0.6, foot.y - height - 3, 1.3, height + 5))
            context.eastAsiaFill(
                ink.accent, .polygon((front + back).map { (foot.x + $0.0 * width, foot.y - $0.1 * height) }))
            context.eastAsiaFill(
                ink.accent.mix(with: ink.roof, by: 0.45),
                .polygon(
                    ([(0.14, 0.04), (0.18, 0.4), (0.1, 0.87)] + back).map {
                        (foot.x + $0.0 * width, foot.y - $0.1 * height)
                    }))
            for (left, start, end) in [(0.47, 0.2, 0.2), (0.48, 0.38, 0.35), (0.48, 0.56, 0.5), (0.47, 0.74, 0.65)] {
                let right = 0.6 - 0.24 * end * end
                context.eastAsiaLine(
                    ink.roof.mix(with: ink.deep, by: 0.3),
                    [
                        (foot.x - left * width, foot.y - start * height),
                        (foot.x + right * width, foot.y - end * height),
                    ],
                    width: 1)
            }
        }
    }
#endif
