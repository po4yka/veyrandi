#if os(iOS)
    import SwiftUI

    enum NativeBrazilScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 194, y: 34), radius: 13, ink)
            context.americasLand(
                ink.slope,
                [(40, 112), (54, 101), (68, 94), (82, 74), (94, 84), (110, 92), (150, 90), (196, 70), (220, 74)],
                floor: 112)
        }

        static let sugarloaf: NativeCountryDrawing = { context, ink in
            context.americasLand(
                ink.mid,
                [
                    (104, 120), (116, 104), (122, 76), (128, 42), (138, 16), (156, 10), (172, 20), (184, 50), (194, 84),
                    (208, 106), (218, 120),
                ], floor: 120)
            context.americasLand(
                ink.ridge,
                [
                    (156, 120), (162, 88), (152, 58), (160, 34), (150, 14), (170, 18), (184, 50), (194, 84), (208, 106),
                    (218, 120),
                ], floor: 120)
            for streak: NativeAmericasPoints in [
                [(138, 34), (133, 52), (131, 70)], [(145, 52), (142, 70), (143, 92)],
            ] { context.americasBend(ink.slope, 1.5, streak) }
            context.americasLand(
                ink.ridge, [(70, 120), (80, 104), (88, 84), (102, 76), (116, 82), (124, 100), (134, 120)], floor: 120)
            context.americasBend(ink.deep, 0.8, [(103, 79), (122, 50), (148, 16)])
            context.americasBox(ink.pale, 99, 77.4, 7, 3)
            context.americasBox(ink.pale, 147, 12.6, 8, 3)
            context.americasBlob(
                ink.leaf,
                [
                    (62, 122), (72, 110), (84, 106), (96, 110), (112, 104), (126, 108), (142, 102), (160, 106),
                    (180, 100), (200, 104), (228, 98), (228, 124),
                ])
        }

        static let promenade: NativeCountryDrawing = { context, ink in
            context.water(top: 111, from: 28, ink)
            context.americasShape(ink.pale, [(28, 132), (36, 119), (220, 119), (220, 132)])
            for band in 0..<2 {
                var path = Path()
                let base = 122.4 + Double(band) * 4.4
                path.move(to: CGPoint(x: 34 - Double(band) * 3, y: base))
                for step in 0..<98 {
                    let left = 34 + Double(step) * 2
                    path.addLine(to: CGPoint(x: left, y: base + 1.5 * sin(left / 4.4)))
                }
                context.stroke(path, with: .color(ink.deep), lineWidth: 1.8)
            }
            context.palm(188, base: 126, height: 50, lean: -7, ink)
            context.palm(204, base: 126, height: 36, lean: 6, ink)
            context.ground(ink)
        }

        static func glider(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let wing = context.americasPlaced(
                CGPoint(x: 58 + 44 * travel, y: 78 - 46 * travel + 10 * sin(travel * .pi)), turn: -14 + 10 * travel)
            for (foot, top) in [(-7.0, -2.0), (8, -2)] { wing.americasLine(ink.ridge, 0.8, [(foot, top), (1, 9)]) }
            wing.americasShape(ink.accent, [(-20, 2), (3, -7), (21, 0), (4, -1), (0, 1.4)])
            wing.americasShape(ink.pale, [(-9.5, -2.1), (-5, -3.9), (1, -0.2), (0, 1.4), (-3, 1.5)])
            wing.americasShape(ink.roof, [(3, -7), (21, 0), (4, -1)])
            wing.americasPill(ink.ridge, -9, 7.6, 12, 3)
        }
    }

    enum NativeBelizeScene {
        static let sea: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 126, y: 30), radius: 13, ink)
            context.fill(
                Path { path in
                    path.move(to: CGPoint(x: 16, y: 132))
                    path.addCurve(
                        to: CGPoint(x: 86, y: 66), control1: CGPoint(x: 34, y: 100), control2: CGPoint(x: 54, y: 66))
                    path.addLine(to: CGPoint(x: 220, y: 66))
                    path.addLine(to: CGPoint(x: 220, y: 132))
                    path.closeSubpath()
                }, with: .color(ink.mid))
        }

        static let caye: NativeCountryDrawing = { context, ink in
            context.americasLand(ink.pale, [(140, 72), (156, 65), (186, 62), (220, 60)], floor: 72)
            context.americasLand(ink.leaf, [(152, 67), (164, 58), (190, 56), (220, 52)], floor: 67)
            for (base, height, lean) in [(158.0, 24.0, -5.0), (206.0, 34.0, 5.0), (214.0, 26.0, 3.0)] {
                context.palm(base, base: 66, height: height, lean: lean, ink)
            }
            context.americasShape(ink.pale, [(178, 66), (180, 26), (187, 26), (189, 66)])
            context.americasShape(ink.stone, [(185, 26), (187, 26), (189, 66), (185, 66)])
            for top in [34.0, 47] { context.americasBox(ink.roof, 179.6, top, 7.8, 5) }
            context.americasBox(ink.deep, 177.6, 24.4, 11.8, 1.8)
            context.americasBox(ink.accent, 180.6, 18.6, 5.8, 6)
            context.americasShape(ink.deep, [(179, 19), (183.5, 14), (188, 19)])
        }

        static let reef: NativeCountryDrawing = { context, ink in
            let shoal = ink.leaf.mix(with: ink.pale, by: 0.62), coral = ink.leaf.mix(with: ink.mid, by: 0.5)
            context.americasBlob(
                coral,
                [
                    (60, 100), (82, 84), (118, 78), (160, 77), (200, 82), (216, 96), (206, 114), (170, 123), (120, 123),
                    (78, 117),
                ])
            context.americasBlob(
                shoal,
                [
                    (70, 100), (90, 87), (122, 81), (160, 80.5), (194, 86), (206, 97), (196, 110), (166, 118.5),
                    (122, 118.5), (84, 113),
                ])
            context.americasOval(ink.mid, 87, 84.5, 104, 30)
            context.americasOval(ink.deep, 93, 87, 92, 24)
            context.americasOval(ink.ground.mix(with: ink.deep, by: 0.7), 101, 91.5, 76, 17)
            for (left, top, width) in [(64.0, 112.0, 10.0), (206.0, 84.0, 12.0), (190.0, 116.0, 18.0)] {
                context.americasPill(shoal, left, top, width, 3)
            }
            context.americasRipples(ink.pale, [(50, 122, 14), (96, 126, 18), (150, 125.4, 14), (62, 78, 10)])
            context.ground(ink)
        }

        static func sloop(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeCountryTraffic.sail(&context, ink, CGPoint(x: 64 + 48 * travel, y: 79))
        }
    }

    enum NativeCanadaScene {
        static let cape: NativeCountryDrawing = { context, ink in
            context.americasShape(
                ink.slope,
                [(26, 132), (56, 112), (74, 108), (92, 94), (108, 92), (120, 84), (220, 82), (220, 132)])
            context.americasShape(
                ink.mid,
                [(60, 132), (84, 110), (96, 108), (104, 96), (116, 94), (128, 88), (220, 86), (220, 132)])
            context.americasShape(ink.ridge, [(128, 88), (140, 100), (152, 96), (166, 106), (220, 98), (220, 86)])
        }

        static let chateau: NativeCountryDrawing = { context, ink in
            let copper = ink.leaf, shade = ink.leaf.mix(with: ink.deep, by: 0.4)
            for (left, top, width) in [(114.0, 62.0, 30.0), (170.0, 58.0, 50.0)] {
                context.americasBox(ink.pale, left, top, width, 90 - top)
                context.americasShape(
                    copper,
                    [(left - 1, top), (left + 6, top - 16), (left + width - 6, top - 16), (left + width + 1, top)])
                context.windows(
                    CGRect(x: left + 2, y: top + 3, width: width - 4, height: 24), columns: Int(width / 6), rows: 3,
                    ink.ridge)
                for index in 0..<Int(width / 11) {
                    let start = left + 6 + Double(index) * 9
                    context.americasBox(ink.pale, start, top - 8, 4, 6)
                    context.americasShape(shade, [(start - 1, top - 8), (start + 2, top - 13), (start + 5, top - 8)])
                }
            }
            context.americasBox(ink.pale, 140, 34, 33, 56)
            context.americasBox(ink.stone, 160, 34, 13, 56)
            context.americasShape(copper, [(138, 34), (146, 12), (167, 12), (175, 34)])
            context.americasShape(shade, [(160, 34), (160, 12), (167, 12), (175, 34)])
            context.windows(CGRect(x: 145, y: 38, width: 23, height: 50), columns: 4, rows: 6, ink.ridge)
            for (center, top) in [(139.0, 32.0), (174.0, 32.0), (114.0, 58.0), (204.0, 50.0)] {
                context.americasBox(ink.pale, center - 4, top, 8, 90 - top)
                context.americasBox(ink.stone, center + 1, top, 3, 90 - top)
                context.americasShape(copper, [(center - 5.4, top), (center, top - 17), (center + 5.4, top)])
                context.americasShape(shade, [(center + 1, top), (center, top - 17), (center + 5.4, top)])
                for step in 0..<3 { context.americasBox(ink.ridge, center - 1.6, top + 5 + Double(step) * 9, 1.8, 4) }
            }
            context.americasBox(ink.deep, 104, 88, 116, 2)
            for post in 0..<24 { context.americasBox(ink.deep, 105 + Double(post) * 5, 84.4, 0.8, 4) }
            context.americasBox(ink.deep, 104, 84, 116, 0.9)
        }

        static let lowerTown: NativeCountryDrawing = { context, ink in
            for (center, base, height) in [(74.0, 130.0, 22.0), (86.0, 130.0, 30.0), (142.0, 130.0, 30.0)] {
                context.conifer(center, base: base, height: height, ink)
            }
            for (left, top, width) in [
                (96.0, 114.0, 24.0), (118.0, 108.0, 20.0), (152.0, 110.0, 28.0), (180.0, 105.0, 24.0),
            ] {
                context.wall(CGRect(x: left, y: top, width: width, height: 132 - top), ink)
                context.hip(CGRect(x: left, y: top, width: width, height: 0), height: 10, ink.roof)
                context.americasBox(ink.deep, left + width - 6, top - 13, 3, 7)
                context.windows(
                    CGRect(x: left + 2, y: top + 2, width: width - 4, height: 9), columns: 4, rows: 1, ink.deep)
                context.americasBox(ink.pale, left + width / 2 - 2.4, top - 7, 4.8, 5)
                context.americasBox(ink.deep, left + width / 2 - 1.2, top - 6, 2.4, 3.4)
            }
            context.conifer(212, base: 130, height: 34, ink)
            context.ground(ink)
        }

        static func geese(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, seat) in [(0.0, 0.0), (-13.0, -7.0), (-15.0, 6.0), (-25.0, -14.0), (-29.0, 12.0)].enumerated() {
                let goose = context.americasPlaced(
                    CGPoint(x: 66 + 32 * travel + seat.0, y: 58 - 24 * travel + seat.1), scale: 0.85, turn: -10)
                let lift = 6 + 4 * sin(travel * 24 + Double(index) * 0.7)
                goose.americasShape(ink.stone, [(0, 0), (-1, -lift), (4, -lift - 2), (4, 0)])
                goose.americasBlob(ink.mid, [(-8, 0), (-3, -2.6), (4, -2), (5, 1), (-3, 2.4)])
                goose.americasLine(ink.ridge, 1.6, [(3, -0.4), (9, -1.4)])
                goose.americasOval(ink.ridge, 8, -2.8, 3.4, 2.6)
                goose.americasShape(ink.ridge, [(-4, 0.6), (-8, -lift - 1), (-2, -lift + 1), (3, 0.6)])
            }
        }
    }
#endif
