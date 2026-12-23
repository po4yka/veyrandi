#if os(iOS)
    import SwiftUI

    enum NativeMalaysiaScene {
        static let park: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(
                ink.haze, .eastAsiaLand([(70, 124), (100, 92), (126, 66), (160, 56), (196, 44), (220, 46)]))
            context.eastAsiaFill(
                ink.slope, .eastAsiaLand([(40, 132), (74, 108), (108, 88), (140, 78), (180, 70), (220, 62)]))
            for (center, base, width) in [(84.0, 118.0, 24.0), (106.0, 100.0, 30.0), (204.0, 92.0, 38.0)] {
                context.eastAsiaShrub(center, base: base, width: width, ink)
            }
        }

        static let palace: NativeCountryDrawing = { context, ink in
            let brick = ink.roof.mix(with: ink.pale, by: 0.1), shade = ink.roof.mix(with: ink.deep, by: 0.22)
            context.eastAsiaFill(brick, .box(98, 87, 122, 38))
            for course in 0..<7 {
                context.eastAsiaFill(
                    ink.roof.mix(with: ink.pale, by: 0.42), .box(98, 91.6 + Double(course) * 4.9, 122, 1.1))
            }
            for notch in 0..<21 {
                let left = 97 + Double(notch) * 5.9
                context.eastAsiaFill(
                    ink.pale,
                    .polygon([(left, 86.4), (left, 83.6), (left + 1.6, 81.6), (left + 3.2, 83.6), (left + 3.2, 86.4)]))
            }
            for bay in 0..<15 {
                let left = 100 + Double(bay) * 8
                horseshoe(&context, ink, CGPoint(x: left + 3, y: 103), CGSize(width: 5, height: 10))
                horseshoe(&context, ink, CGPoint(x: left + 3, y: 123), CGSize(width: 5, height: 16))
            }
            context.eastAsiaFill(ink.pale, .box(96, 86, 124, 1.8), .box(97, 103.4, 123, 1.9), .box(97, 122.4, 123, 1.4))
            context.eastAsiaFill(shade, .box(98, 87.8, 122, 0.9), .box(98, 105.3, 122, 0.9))
            for center in [128.0, 192.0] { stairTower(&context, ink, center) }
        }

        private static func horseshoe(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ size: CGSize
        ) {
            let half = size.width / 2, top = foot.y - size.height
            context.eastAsiaFill(
                ink.pale, .eastAsiaOval(foot.x, top + half, size.width + 1.8, size.width + 1.8),
                .box(foot.x - half - 0.3, top + half, size.width + 0.6, size.height - half))
            context.eastAsiaFill(
                ink.deep, .eastAsiaOval(foot.x, top + half, size.width, size.width),
                .box(foot.x - half + 0.6, top + half, size.width - 1.2, size.height - half))
        }

        private static func stairTower(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ center: Double) {
            let brick = ink.roof.mix(with: ink.pale, by: 0.1), shade = ink.roof.mix(with: ink.deep, by: 0.22)
            context.eastAsiaFill(brick, .box(center - 9, 66, 18, 59))
            context.eastAsiaFill(shade, .box(center + 3.4, 66, 5.6, 59))
            for turn in 0..<4 {
                let base = 82 + Double(turn) * 13.4
                for opening in 0..<4 {
                    let left = center - 7.8 + Double(opening) * 4.1, lift = Double(opening) * 1.2
                    context.eastAsiaFill(ink.pale, .eastAsiaArch(left - 0.4, base - 9.4 - lift, 3.9, 8.6))
                    context.eastAsiaFill(ink.deep, .eastAsiaArch(left + 0.4, base - 8.4 - lift, 2.3, 7.4))
                }
                context.eastAsiaFill(
                    ink.pale,
                    .polygon([
                        (center - 9.6, base - 0.4), (center + 9.6, base - 6), (center + 9.6, base - 4.2),
                        (center - 9.6, base + 1.4),
                    ]))
            }
            context.eastAsiaFill(ink.pale, .box(center - 11, 64, 22, 2.2), .box(center - 9.8, 66.8, 19.6, 0.9))
            for pillar in 0..<5 {
                context.eastAsiaFill(ink.pale, .box(center - 8.4 + Double(pillar) * 3.9, 57.6, 1.4, 6.6))
            }
            context.eastAsiaFill(
                ink.deep, .box(center - 7, 58.4, 2.4, 5.6), .box(center - 3, 58.4, 2.4, 5.6),
                .box(center + 0.8, 58.4, 2.4, 5.6), .box(center + 4.8, 58.4, 2.4, 5.6))
            context.eastAsiaFill(ink.pale, .box(center - 10.4, 56, 20.8, 1.9))
            cupola(&context, ink, CGPoint(x: center, y: 56.4), width: 18)
        }

        private static func cupola(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, width: Double
        ) {
            let shade = ink.accent.mix(with: ink.deep, by: 0.22)
            context.dome(foot.x, base: foot.y, width: width, height: width * 0.84, ink.accent)
            var side = context
            side.clip(to: .box(foot.x + width * 0.14, foot.y - width * 1.2, width, width * 1.2))
            side.dome(foot.x, base: foot.y, width: width, height: width * 0.84, shade)
            if width > 10 {
                context.eastAsiaLine(
                    shade,
                    [
                        (foot.x - width * 0.26, foot.y - 0.6), (foot.x - width * 0.24, foot.y - width * 0.4),
                        (foot.x - width * 0.08, foot.y - width * 0.72),
                    ], width: 0.9)
            }
            context.eastAsiaFill(ink.accent, .box(foot.x - 0.5, foot.y - width * 1.24, 1, width * 0.5))
            context.disc(CGPoint(x: foot.x, y: foot.y - width * 1.0), max(width * 0.06, 0.8), ink.accent)
        }
    }

    extension NativeMalaysiaScene {
        static let clock: NativeCountryDrawing = { context, ink in
            let brick = ink.roof.mix(with: ink.pale, by: 0.1), shade = ink.roof.mix(with: ink.deep, by: 0.22)
            context.eastAsiaFill(brick, .box(150, 40, 20, 85))
            context.eastAsiaFill(shade, .box(163.6, 40, 6.4, 85))
            for course in 0..<8 {
                context.eastAsiaFill(
                    ink.roof.mix(with: ink.pale, by: 0.42), .box(150, 62 + Double(course) * 5.2, 20, 1.1))
            }
            context.eastAsiaFill(
                ink.pale, .box(147.6, 38.4, 24.8, 2.2), .box(148.8, 58, 22.4, 1.8), .box(148.8, 77, 22.4, 1.8),
                .box(148.8, 100, 22.4, 1.8), .box(150, 40, 1.4, 85), .box(168.6, 40, 1.4, 85))
            context.disc(CGPoint(x: 160, y: 49.4), 7, ink.accent)
            context.disc(CGPoint(x: 160, y: 49.4), 5.9, ink.pale)
            for hour in 0..<12 {
                let angle = Double(hour) * .pi / 6
                context.disc(CGPoint(x: 160 + 4.7 * cos(angle), y: 49.4 + 4.7 * sin(angle)), 0.5, ink.ridge)
            }
            context.eastAsiaLine(ink.deep, [(160, 45.8), (160, 49.4), (162.6, 50.9)], width: 1)
            for left in [152.4, 157.6, 162.8] {
                context.eastAsiaFill(ink.pale, .eastAsiaArch(left - 0.2, 61.4, 5, 15))
                context.eastAsiaFill(ink.deep, .eastAsiaArch(left + 0.8, 62.6, 3, 13.4))
            }
            for left in [154.0, 161.2] {
                context.eastAsiaFill(ink.pale, .eastAsiaArch(left - 0.2, 81.6, 5.2, 16))
                context.eastAsiaFill(ink.deep, .eastAsiaArch(left + 0.8, 82.8, 3.2, 14.4))
            }
            for (inset, color) in [(0.0, ink.pale), (1.6, ink.accent), (2.8, ink.deep)] {
                context.eastAsiaFill(color, .eastAsiaArch(153 + inset, 103.4 + inset, 14 - inset * 2, 21.6 - inset))
            }
            for center in [149.8, 170.2] {
                context.eastAsiaFill(ink.pale, .box(center - 2, 32, 4, 6.6))
                context.eastAsiaFill(ink.deep, .eastAsiaArch(center - 0.9, 33.4, 1.8, 5))
                cupola(&context, ink, CGPoint(x: center, y: 32.4), width: 5)
            }
            context.eastAsiaFill(ink.pale, .box(153, 34, 14, 4.6))
            cupola(&context, ink, CGPoint(x: 160, y: 34.6), width: 15)
            grounds(&context, ink)
        }

        private static func grounds(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            context.eastAsiaFill(ink.leaf, .eastAsiaLand([(26, 132), (60, 125), (120, 123), (180, 123), (220, 122)]))
            context.eastAsiaFill(ink.haze, .polygon([(154, 123.4), (166, 123.4), (172, 130), (148, 130)]))
            for center in [106.0, 118, 138, 182, 202, 214] { context.eastAsiaShrub(center, base: 126.6, width: 9, ink) }
            for (center, height) in [(74.0, 44.0), (88.0, 34.0)] {
                context.palm(center, base: 127, height: height, lean: 0, ink)
            }
            context.ground(ink)
        }

        static func kite(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let place = CGPoint(x: 72 + 28 * travel, y: 55 - 24 * travel)
            context.eastAsiaLine(ink.mid, [(56, 129), (place.x, place.y + 2)], width: 0.8)
            var kite = context
            kite.translateBy(x: place.x, y: place.y)
            kite.rotate(by: .degrees(10 + 7 * sin(travel * 13)))
            var wing = Path(), inner = Path(), moon = Path()
            wing.move(to: CGPoint(x: -20, y: -6))
            wing.addQuadCurve(to: CGPoint(x: 20, y: -6), control: CGPoint(x: 0, y: -19))
            wing.addQuadCurve(to: CGPoint(x: -20, y: -6), control: CGPoint(x: 0, y: 9))
            inner.move(to: CGPoint(x: -15, y: -5.8))
            inner.addQuadCurve(to: CGPoint(x: 15, y: -5.8), control: CGPoint(x: 0, y: -14.6))
            inner.addQuadCurve(to: CGPoint(x: -15, y: -5.8), control: CGPoint(x: 0, y: 4.6))
            moon.move(to: CGPoint(x: -12, y: 2))
            moon.addCurve(to: CGPoint(x: 12, y: 2), control1: CGPoint(x: -15, y: 24), control2: CGPoint(x: 15, y: 24))
            moon.addCurve(
                to: CGPoint(x: -12, y: 2), control1: CGPoint(x: 8, y: 12.6), control2: CGPoint(x: -8, y: 12.6))
            kite.eastAsiaLine(ink.deep, [(0, -18.6), (0, 17)], width: 1.3)
            kite.eastAsiaLine(ink.deep, [(-8, -16.4), (0, -18.6), (8, -16.4)], width: 1)
            kite.eastAsiaFill(ink.accent, wing)
            kite.eastAsiaFill(ink.roof, inner, moon)
            for side in [-1.0, 1.0] {
                kite.eastAsiaFill(
                    ink.pale, .eastAsiaSoft([(side * 3, -5), (side * 6, -8.6), (side * 11, -6), (side * 6, -2.6)]))
                kite.eastAsiaFill(ink.accent, .eastAsiaOval(side * 6.6, -5.6, 2.6, 2.2))
                kite.eastAsiaFill(ink.accent, .eastAsiaOval(side * 6.4, 12.4, 3, 2.4))
                kite.eastAsiaLine(ink.roof, [(side * 20, -6), (side * 21.4, 0)], width: 1.4)
                kite.eastAsiaLine(ink.accent, [(side * 12.2, 2), (side * 14.6, 7)], width: 1.2)
            }
            kite.eastAsiaFill(ink.accent, .eastAsiaOval(0, -5, 5, 6), .eastAsiaOval(0, 14.6, 4.4, 3.4))
            kite.disc(CGPoint(x: 0, y: -5), 1.2, ink.pale)
        }
    }
#endif
