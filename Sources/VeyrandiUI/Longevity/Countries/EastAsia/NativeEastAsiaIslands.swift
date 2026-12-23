#if os(iOS)
    import SwiftUI

    enum NativeBruneiScene {
        static let forest: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 96, y: 46), radius: 13, ink)
            context.eastAsiaFill(
                ink.slope, .eastAsiaLand([(44, 132), (80, 98), (120, 76), (160, 50), (190, 26), (220, 32)]))
            context.eastAsiaFill(
                ink.leaf.mix(with: ink.deep, by: 0.35),
                .eastAsiaLand([(40, 122), (64, 104), (96, 94), (130, 84), (176, 66), (220, 60)], floor: 122))
            for (center, base, width) in [
                (74.0, 108.0, 24.0), (100.0, 98.0, 28.0), (134.0, 86.0, 30.0), (166.0, 74.0, 32.0), (204.0, 66.0, 36.0),
            ] {
                context.eastAsiaBush(center, base: base, width: width, ink.leaf.mix(with: ink.deep, by: 0.35))
            }
            for (center, base, height) in [(122.0, 100.0, 34.0), (214.0, 90.0, 46.0)] {
                context.palm(center, base: base, height: height, lean: -4, ink)
            }
        }

        static let village: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(ink.mid, .polygon([(22, 132), (34, 111), (220, 111), (220, 132)]))
            house(&context, ink, CGRect(x: 72, y: 90, width: 28, height: 13), ink.leaf)
            house(&context, ink, CGRect(x: 130, y: 78, width: 30, height: 15), ink.accent)
            house(&context, ink, CGRect(x: 186, y: 74, width: 40, height: 16), ink.leaf)
        }

        static let stilts: NativeCountryDrawing = { context, ink in
            house(&context, ink, CGRect(x: 98, y: 88, width: 38, height: 17), ink.roof)
            house(&context, ink, CGRect(x: 156, y: 86, width: 48, height: 19), ink.mid)
            for post in 0..<12 { context.eastAsiaFill(ink.deep, .box(56 + Double(post) * 14.6, 106, 1.5, 13)) }
            context.eastAsiaFill(ink.pale, .box(50, 105, 170, 1.8))
            context.eastAsiaFill(ink.stone, .box(50, 106.8, 170, 1))
            for post in 0..<30 { context.eastAsiaFill(ink.pale, .box(52 + Double(post) * 5.8, 100.6, 0.9, 5)) }
            context.eastAsiaFill(ink.pale, .box(50, 100, 170, 1))
            for (left, top, width) in [
                (46.0, 122.0, 16.0), (96.0, 120.0, 14.0), (140.0, 124.0, 20.0), (194.0, 121.0, 14.0),
            ] {
                context.eastAsiaFill(ink.pale, .box(left, top, width, 0.9))
            }
            context.ground(ink)
        }

        static func taxi(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 40 + 122 * travel
            for (back, drop, width) in [(-15.0, 125.6, 14.0), (-9.0, 122.6, 9.0), (-24.0, 127.2, 12.0)] {
                context.fill(
                    Capsule().path(in: CGRect(x: left + back, y: drop, width: width, height: 1.4)),
                    with: .color(ink.pale))
            }
            context.eastAsiaFill(ink.deep, .box(left - 2, 116, 4, 8))
            context.eastAsiaFill(
                ink.accent,
                .polygon([
                    (left, 119.6), (left + 30, 118), (left + 46, 112), (left + 40, 121), (left + 32, 126),
                    (left + 2, 127),
                ]))
            context.eastAsiaFill(
                ink.roof, .polygon([(left + 1, 123.4), (left + 37, 122.4), (left + 32, 126), (left + 2, 127)]))
            for post in [7.0, 15, 24] { context.eastAsiaFill(ink.deep, .box(left + post, 110, 1, 9.6)) }
            context.eastAsiaFill(
                ink.roof, .polygon([(left + 4, 111), (left + 6, 108.6), (left + 26, 108.2), (left + 29, 110.4)]))
        }

        private static func house(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, _ tint: Color
        ) {
            let left = frame.minX, top = frame.minY, width = frame.width, base = frame.maxY
            for post in 0..<Int(width / 6) {
                context.eastAsiaFill(ink.deep, .box(left + 2 + Double(post) * 6.4, base, 1.6, 120 - base))
            }
            context.fill(Path(frame), with: .color(ink.pale.mix(with: tint, by: 0.24)))
            context.eastAsiaFill(ink.stone, .box(left - 2, base - 1, width + 4, 2))
            context.eastAsiaFill(
                ink.roof,
                .polygon([
                    (left - 4, top + 1), (left + 3, top - 12), (left + width - 3, top - 12),
                    (left + width + 4, top + 1),
                ]))
            context.eastAsiaFill(ink.roof.mix(with: ink.deep, by: 0.25), .box(left - 4, top - 0.4, width + 8, 1.8))
            let porch = left + width * 0.3
            context.eastAsiaFill(
                ink.pale, .polygon([(porch - 8, top + 1), (porch, top - 10), (porch + 8, top + 1)]))
            context.eastAsiaLine(
                ink.accent, [(porch - 9, top + 1.4), (porch, top - 11), (porch + 9, top + 1.4)], width: 1.5)
            context.eastAsiaFill(ink.deep, .box(porch - 2.4, top + 4, 4.8, frame.height - 5))
            for window in 0..<Int((width * 0.7 - 10) / 7) {
                context.eastAsiaFill(ink.ridge, .box(porch + 7 + Double(window) * 7, top + 4.6, 4, 5.4))
            }
        }
    }

    enum NativeIndonesiaScene {
        static let volcano: NativeCountryDrawing = { context, ink in
            for (across, down, radius) in [
                (97.0, 38.0, 6.0), (105.0, 33.0, 7.4), (116.0, 29.0, 6.4), (126.0, 27.0, 4.6),
            ] {
                context.disc(CGPoint(x: across, y: down), radius, ink.haze)
            }
            var cone = Path()
            cone.move(to: CGPoint(x: 20, y: 132))
            cone.addQuadCurve(to: CGPoint(x: 86, y: 46), control: CGPoint(x: 72, y: 88))
            cone.addLine(to: CGPoint(x: 91, y: 48))
            cone.addLine(to: CGPoint(x: 97, y: 44))
            cone.addQuadCurve(to: CGPoint(x: 180, y: 132), control: CGPoint(x: 114, y: 88))
            cone.closeSubpath()
            context.fill(cone, with: .color(ink.slope))
            context.eastAsiaFill(
                ink.mid.mix(with: ink.pale, by: 0.2),
                .polygon([
                    (91, 48), (97, 44), (106, 66), (122, 88), (150, 110), (150, 132), (98, 132), (102, 92), (94, 70),
                ]))
            context.eastAsiaFill(
                ink.leaf.mix(with: ink.deep, by: 0.35),
                .eastAsiaLand([(24, 132), (50, 114), (90, 104), (140, 100), (190, 96), (220, 92)]))
        }

        static let temple: NativeCountryDrawing = { context, ink in
            var context = context
            context.translateBy(x: 0, y: -3)
            let center = 150.0
            for (half, top, height) in [
                (66.0, 99.0, 11.0), (59.0, 91.0, 8.0), (52.0, 83.0, 8.0), (45.0, 75.0, 8.0), (38.0, 68.0, 7.0),
            ] {
                context.eastAsiaFill(ink.pale, .box(center - half, top, half * 2, height))
                context.eastAsiaFill(ink.stone, .box(center + half * 0.36, top, half * 0.64, height))
                context.eastAsiaFill(ink.mid, .box(center - half - 1, top + 1, half * 2 + 2, 1))
                for place in stride(from: center - half + 3, through: center + half - 3, by: 6.4) {
                    context.eastAsiaFill(
                        place > center + half * 0.36 ? ink.stone : ink.pale,
                        .eastAsiaTurned(place, [(0.4, top - 4.4), (0.9, top - 2.6), (2, top - 1.4), (2.2, top + 1)]))
                    context.eastAsiaFill(ink.ridge, .eastAsiaArch(place - 1.1, top + 3, 2.2, 3.8))
                }
            }
            for (half, top) in [(31.0, 63.0), (23.0, 58.0), (15.0, 53.0)] {
                context.eastAsiaFill(ink.haze, .box(center - half, top, half * 2, 5.4))
                context.eastAsiaFill(ink.stone, .box(center + half * 0.36, top, half * 0.64, 5.4))
                for side in [-1.0, 1.0] {
                    bell(
                        &context, ink, CGPoint(x: center + side * (half - 4), y: top + 0.4),
                        CGSize(width: 7.4, height: 11))
                }
            }
            bell(&context, ink, CGPoint(x: center, y: 53.4), CGSize(width: 21, height: 36))
            context.eastAsiaFill(ink.haze, .polygon([(146, 64), (154, 64), (157, 110), (143, 110)]))
            for step in 0..<14 {
                context.eastAsiaFill(
                    ink.mid, .box(146.4 - Double(step) * 0.2, 67 + Double(step) * 3.1, 7.2 + Double(step) * 0.4, 0.8))
            }
        }

        static let garden: NativeCountryDrawing = { context, ink in
            context.eastAsiaFill(ink.leaf, .eastAsiaLand([(20, 132), (60, 118), (110, 111), (160, 109), (220, 110)]))
            for (center, base, height) in [(66.0, 118.0, 36.0), (78.0, 115.0, 26.0), (215.0, 112.0, 40.0)] {
                context.palm(center, base: base, height: height, lean: center > 200 ? -4 : 3, ink)
            }
            context.eastAsiaFill(ink.stone, .box(26, 127.6, 194, 1.4))
            for tie in 0..<27 { context.eastAsiaFill(ink.ridge, .box(28 + Double(tie) * 7.2, 128.4, 3.4, 1.4)) }
            context.ground(ink)
        }

        static func train(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 28 + 104 * travel
            for (back, rise, radius) in [(63.0, 108.8, 1.6), (57.6, 108.2, 2.1), (51.0, 108.6, 1.5)] {
                context.disc(CGPoint(x: left + back, y: rise), radius, ink.haze)
            }
            for car in 0..<2 {
                let start = left + Double(car) * 22
                context.eastAsiaFill(ink.accent, .box(start, 114.6, 20.4, 10))
                context.eastAsiaFill(ink.deep, .box(start - 0.8, 112.6, 22, 2.2), .box(start + 20, 122.4, 3, 1))
                context.eastAsiaFill(ink.roof, .box(start, 121, 20.4, 3.6))
                for window in 0..<4 {
                    context.eastAsiaFill(ink.deep, .box(start + 1.8 + Double(window) * 4.7, 116, 3, 3.8))
                }
                for wheel in [4.0, 16.4] { context.disc(CGPoint(x: start + wheel, y: 125.8), 2, ink.deep) }
            }
            context.eastAsiaFill(
                ink.deep, .box(left + 44, 111.4, 11, 2), .box(left + 65.4, 109.6, 3.2, 7),
                .box(left + 64.6, 109, 4.8, 1.4))
            context.eastAsiaFill(ink.roof, .box(left + 45, 113, 9, 11), .box(left + 45, 121, 27, 3))
            context.eastAsiaFill(ink.pale, .box(left + 47, 115, 5, 4))
            context.eastAsiaFill(
                ink.ridge, .box(left + 54, 115.4, 17, 6.4), .eastAsiaOval(left + 71, 118.6, 3.4, 6.4),
                .eastAsiaOval(left + 60, 115.4, 4.6, 4))
            context.eastAsiaFill(
                ink.accent, .box(left + 58, 115.4, 1, 6.4),
                .polygon([(left + 71, 122), (left + 76, 126.6), (left + 70, 126.6)]))
            for wheel in [49.0, 56.4, 63.8] { context.disc(CGPoint(x: left + wheel, y: 125), 2.8, ink.deep) }
            context.eastAsiaFill(ink.stone, .box(left + 48, 124.6, 17, 1))
        }

        private static func bell(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ size: CGSize
        ) {
            let profile = foot.eastAsiaProfile(
                [
                    (0.04, 1), (0.08, 0.72), (0.16, 0.7), (0.18, 0.6), (0.34, 0.54), (0.44, 0.38), (0.46, 0.16),
                    (0.54, 0.14), (0.54, 0),
                ],
                width: size.width, height: size.height)
            context.eastAsiaFill(ink.pale, .eastAsiaTurned(foot.x, profile))
            context.eastAsiaFill(ink.stone, .eastAsiaShade(foot.x, profile, from: 0.3))
            guard size.width > 12 else { return }
            context.eastAsiaFill(
                ink.mid, .box(foot.x - 10.4, foot.y - 6, 20.8, 1.1), .box(foot.x - 3.8, foot.y - 22.4, 7.6, 1))
        }
    }
#endif
