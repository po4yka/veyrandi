#if os(iOS)
    import SwiftUI

    enum NativeMalaysiaScene {
        static let park: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.slope,
                .eastAsiaLand([(40, 132), (74, 106), (108, 82), (140, 72), (180, 62), (220, 54)]))
            for (center, base, width) in [(92.0, 112.0, 30.0), (112.0, 102.0, 34.0), (208.0, 90.0, 40.0)] {
                context.eastAsiaBush(center, base: base, width: width, ink.leaf.mix(with: ink.deep, by: 0.35))
            }
        }

        static let palace: NativeCountryDrawing = { context, ink in
            let brick = ink.roof.mix(with: ink.pale, by: 0.12), trim = ink.pale
            context.eastAsiaFill(brick, .box(98, 87, 122, 38))
            context.eastAsiaFill(
                trim, .box(96, 86, 124, 1.8), .box(98, 103.4, 122, 1.8), .box(98, 91, 122, 0.9), .box(98, 121, 122, 1))
            for notch in 0..<21 { context.eastAsiaFill(trim, .box(97 + Double(notch) * 5.9, 83.6, 3, 2.8)) }
            for bay in 0..<15 {
                let left = 100 + Double(bay) * 8
                context.eastAsiaFill(
                    trim, .eastAsiaArch(left - 0.2, 92.6, 6.4, 10.8), .eastAsiaArch(left - 0.2, 106.4, 6.4, 18))
                context.eastAsiaFill(
                    ink.deep, .eastAsiaArch(left + 1, 94, 4, 9.4), .eastAsiaArch(left + 1, 107.8, 4, 17))
            }
            for center in [130.0, 190.0] {
                context.eastAsiaFill(brick, .box(center - 6, 66, 12, 59))
                context.eastAsiaFill(ink.roof.mix(with: ink.deep, by: 0.25), .box(center + 2, 66, 4, 59))
                for band in 0..<7 {
                    let top = 72 + Double(band) * 7.4
                    context.eastAsiaFill(
                        trim,
                        .polygon([
                            (center - 6, top + 3), (center + 6, top), (center + 6, top + 1.4), (center - 6, top + 4.4),
                        ]))
                }
                context.eastAsiaFill(trim, .box(center - 7.4, 64.6, 14.8, 2))
                cupola(&context, ink, CGPoint(x: center, y: 65), width: 13)
            }
        }

        static let clock: NativeCountryDrawing = { context, ink in
            let brick = ink.roof.mix(with: ink.pale, by: 0.12), shade = ink.roof.mix(with: ink.deep, by: 0.25),
                center = 160.0
            context.eastAsiaFill(brick, .box(center - 9, 40, 18, 85))
            context.eastAsiaFill(shade, .box(center + 3.6, 40, 5.4, 85))
            context.eastAsiaFill(
                ink.pale, .box(center - 10.4, 38.6, 20.8, 2), .box(center - 10, 58, 20, 1.6),
                .box(center - 10, 74, 20, 1.6), .box(center - 9, 90, 18, 1.1), .box(center - 9, 98, 18, 1.1))
            context.disc(CGPoint(x: center, y: 49.4), 6, ink.pale)
            context.eastAsiaLine(ink.deep, [(center, 45.6), (center, 49.4), (center + 2.8, 51)], width: 1)
            for left in [-7.0, -2.2, 2.6] {
                context.eastAsiaFill(ink.pale, .eastAsiaArch(center + left, 62, 4.6, 12))
                context.eastAsiaFill(ink.deep, .eastAsiaArch(center + left + 0.8, 63.2, 3, 10.8))
            }
            context.eastAsiaFill(ink.pale, .eastAsiaArch(center - 6, 104, 12, 21))
            context.eastAsiaFill(ink.deep, .eastAsiaArch(center - 4.2, 106, 8.4, 19))
            for side in [-1.0, 1.0] { cupola(&context, ink, CGPoint(x: center + side * 9, y: 39), width: 4.6) }
            cupola(&context, ink, CGPoint(x: center, y: 39), width: 16)
            context.eastAsiaFill(ink.leaf, .eastAsiaLand([(26, 132), (60, 125), (120, 123), (180, 123), (220, 122)]))
            for (center, height) in [(76.0, 44.0), (89.0, 34.0)] {
                context.palm(center, base: 126, height: height, lean: 0, ink)
            }
            context.ground(ink)
        }

        static func kite(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let place = CGPoint(x: 70 + 38 * travel, y: 57 - 26 * travel)
            context.eastAsiaLine(ink.mid, [(56, 129), (place.x, place.y + 2)], width: 0.8)
            var kite = context
            kite.translateBy(x: place.x, y: place.y)
            kite.rotate(by: .degrees(14 + 7 * sin(travel * 15.7)))
            var wing = Path(), moon = Path()
            wing.move(to: CGPoint(x: -18, y: -5))
            wing.addQuadCurve(to: CGPoint(x: 18, y: -5), control: CGPoint(x: 0, y: -18))
            wing.addQuadCurve(to: CGPoint(x: -18, y: -5), control: CGPoint(x: 0, y: 9))
            moon.move(to: CGPoint(x: -11, y: 3))
            moon.addCurve(to: CGPoint(x: 11, y: 3), control1: CGPoint(x: -13, y: 23), control2: CGPoint(x: 13, y: 23))
            moon.addCurve(to: CGPoint(x: -11, y: 3), control1: CGPoint(x: 7, y: 13), control2: CGPoint(x: -7, y: 13))
            kite.eastAsiaLine(ink.deep, [(0, -15), (0, 17)], width: 1.3)
            kite.eastAsiaFill(ink.accent, wing)
            kite.eastAsiaFill(ink.roof, moon)
            kite.eastAsiaFill(
                ink.pale, .polygon([(-13, -5), (-5, -8), (-3, -4.6), (-5, -2)]),
                .polygon([(13, -5), (5, -8), (3, -4.6), (5, -2)]))
            kite.eastAsiaFill(ink.roof, .eastAsiaOval(0, -4.8, 5, 6))
            kite.eastAsiaFill(ink.accent, .eastAsiaOval(0, 14, 5, 3.6), .polygon([(-3.4, -17), (0, -13), (3.4, -17)]))
            for side in [-1.0, 1.0] { kite.eastAsiaLine(ink.roof, [(side * 18, -5), (side * 19.6, 1)], width: 1.4) }
        }

        private static func cupola(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, width: Double
        ) {
            context.dome(foot.x, base: foot.y, width: width, height: width * 0.92, ink.accent)
            var shade = context
            shade.clip(to: .box(foot.x + width * 0.14, foot.y - width * 1.2, width, width * 1.2))
            shade.dome(
                foot.x, base: foot.y, width: width, height: width * 0.92, ink.accent.mix(with: ink.deep, by: 0.22))
            context.eastAsiaFill(ink.accent, .box(foot.x - 0.5, foot.y - width * 1.42, 1, width * 0.6))
        }
    }

    enum NativeSingaporeScene {
        static let garden: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 104, y: 46), radius: 13, ink)
            let shade = ink.leaf.mix(with: ink.deep, by: 0.35)
            context.eastAsiaFill(
                shade, .eastAsiaLand([(48, 122), (66, 108), (90, 102), (130, 90), (220, 86)], floor: 122))
            for (center, base, width) in [(166.0, 80.0, 74.0), (212.0, 84.0, 56.0)] {
                for reach in [-0.3, -0.12, 0.1, 0.3] {
                    context.eastAsiaLine(
                        ink.deep,
                        [
                            (center, base), (center + reach * width * 0.3, base - width * 0.22),
                            (center + reach * width, base - width * 0.46),
                        ], width: 2.2)
                }
                for (shift, lift, share) in [
                    (-0.28, 0.44, 0.44), (0.28, 0.46, 0.46), (0.0, 0.54, 0.56), (-0.12, 0.6, 0.36), (0.16, 0.62, 0.34),
                ] {
                    context.eastAsiaFill(
                        lift > 0.53 ? ink.leaf : shade,
                        .eastAsiaOval(center + shift * width, base - lift * width, share * width, width * 0.17))
                }
            }
        }

        static let houses: NativeCountryDrawing = { context, ink in
            let tints = [ink.leaf, ink.accent, ink.mid, ink.roof, ink.accent]
            for (index, tint) in tints.enumerated() {
                shophouse(
                    &context, ink, CGPoint(x: 98 + Double(index) * 25, y: index.isMultiple(of: 2) ? 72 : 68),
                    ink.pale.mix(with: tint, by: index == 2 ? 0.2 : 0.42))
            }
        }

        static let quay: NativeCountryDrawing = { context, ink in
            travellerPalm(&context, ink, CGPoint(x: 70, y: 112))
            context.eastAsiaFill(ink.stone, .polygon([(40, 122), (46, 112), (220, 112), (220, 122)]))
            context.eastAsiaFill(ink.pale, .box(45, 111, 175, 1.8))
            for step in 0..<3 {
                context.eastAsiaFill(
                    ink.mid, .box(120 - Double(step) * 2, 113.6 + Double(step) * 2, 22 + Double(step) * 4, 1))
            }
            context.water(top: 118, from: 20, ink)
            context.ground(ink)
        }

        static func bumboat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 34 + 122 * travel
            context.eastAsiaFill(
                ink.roof,
                .polygon([
                    (left, 113.6), (left + 10, 117), (left + 36, 117), (left + 50, 112), (left + 45, 127),
                    (left + 5, 127),
                ]))
            context.eastAsiaFill(
                ink.accent,
                .polygon([
                    (left + 0.6, 115.4), (left + 10, 118.8), (left + 36, 118.8), (left + 49, 114.4), (left + 48.4, 117),
                    (left + 36, 121), (left + 10, 121), (left + 1.6, 118),
                ]))
            context.eastAsiaFill(ink.pale, .box(left + 9, 109, 25, 8))
            context.windows(CGRect(x: left + 9.4, y: 109.6, width: 24, height: 7), columns: 5, rows: 1, ink.deep)
            context.eastAsiaFill(
                ink.accent, .polygon([(left + 6, 109.4), (left + 8, 106.8), (left + 35, 106.8), (left + 37, 109.4)]))
            context.disc(CGPoint(x: left + 43, y: 117.6), 2.3, ink.pale)
            context.disc(CGPoint(x: left + 43.6, y: 117.6), 1.1, ink.deep)
            for tyre in [12.0, 21.0, 30.0] { context.disc(CGPoint(x: left + tyre, y: 123.4), 1.9, ink.deep) }
        }

        private static func shophouse(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ corner: CGPoint, _ color: Color
        ) {
            let left = corner.x, top = corner.y, width = 25.0
            context.eastAsiaFill(
                ink.roof,
                .polygon([(left, top), (left + 1.4, top - 9), (left + width - 1.4, top - 9), (left + width, top)]))
            for rib in 0..<5 {
                context.eastAsiaFill(
                    ink.roof.mix(with: ink.deep, by: 0.25), .box(left + 3.4 + Double(rib) * 4.4, top - 9, 0.9, 9))
            }
            context.eastAsiaFill(color, .box(left, top, width, 112 - top))
            context.eastAsiaFill(
                ink.pale, .box(left, top, 2, 112 - top), .box(left + width - 2, top, 2, 112 - top),
                .box(left, top, width, 1.6), .box(left, 94, width, 2.2))
            for window in 0..<3 {
                let place = left + 3.4 + Double(window) * 6.4
                context.eastAsiaFill(ink.pale, .eastAsiaArch(place - 0.6, top + 4, 6.2, 94 - top - 6))
                context.eastAsiaFill(ink.ridge, .eastAsiaArch(place + 0.4, top + 5, 4.2, 4.4))
                context.eastAsiaFill(
                    ink.leaf, .box(place + 0.4, top + 9.6, 1.8, 94 - top - 13),
                    .box(place + 2.8, top + 9.6, 1.8, 94 - top - 13))
            }
            context.eastAsiaFill(ink.deep, .eastAsiaArch(left + 3, 97, width - 6, 15))
            context.eastAsiaFill(ink.accent.mix(with: ink.pale, by: 0.5), .box(left + 9, 102, 7, 10))
            context.eastAsiaFill(ink.roof, .box(left + 12, 102, 1, 10))
        }

        private static func travellerPalm(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint) {
            context.eastAsiaLine(ink.deep, [(foot.x, foot.y), (foot.x, foot.y - 12)], width: 2.6)
            for leaf in 0..<9 {
                let angle = .pi * (0.06 + 0.88 * Double(leaf) / 8), reach = 29.0
                let across = cos(angle), rise = sin(angle), base = foot.y - 10
                context.eastAsiaLine(
                    ink.leaf, [(foot.x, base), (foot.x - across * reach * 0.5, base - rise * reach * 0.5)], width: 1.3)
                context.eastAsiaFill(
                    ink.leaf,
                    .polygon([
                        (foot.x - across * reach * 0.4, base - rise * reach * 0.4),
                        (foot.x - across * reach * 0.7 - rise * 3, base - rise * reach * 0.7 + across * 3),
                        (foot.x - across * reach, base - rise * reach),
                        (foot.x - across * reach * 0.7 + rise * 3, base - rise * reach * 0.7 - across * 3),
                    ]))
            }
        }
    }
#endif
