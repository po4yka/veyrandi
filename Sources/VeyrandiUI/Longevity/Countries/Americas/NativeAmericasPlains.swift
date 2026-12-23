#if os(iOS)
    import SwiftUI

    enum NativeParaguayScene {
        static let plain: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 112, y: 48), radius: 17, ink)
            context.americasLand(ink.slope, [(26, 132), (56, 112), (96, 104), (150, 100), (220, 98)])
            context.americasCanopy(
                ink.leaf.mix(with: ink.deep, by: 0.35),
                [(58, 113, 13), (70, 108, 16), (84, 106, 18), (100, 104, 18), (118, 102, 20)], floor: 120)
        }

        static let mission: NativeCountryDrawing = { context, ink in
            context.americasShape(
                ink.pale,
                [
                    (84, 126), (84, 93), (90, 93), (92, 89), (102, 89), (104, 92), (118, 92), (120, 88), (128, 87),
                    (134, 90), (134, 126),
                ])
            context.arches(CGRect(x: 84, y: 98, width: 50, height: 28), count: 4, ink.deep)
            context.americasBox(ink.stone, 84, 94.6, 50, 1.6)
            context.americasShape(
                ink.pale,
                [
                    (132, 126), (132, 66), (137, 66), (139, 57), (146, 55), (148, 46), (157, 42), (162, 33), (172, 31),
                    (177, 37), (186, 36), (190, 45), (199, 48), (201, 58), (212, 60), (214, 66), (220, 66), (220, 126),
                ])
            context.americasShape(
                ink.stone,
                [
                    (186, 36), (190, 45), (199, 48), (201, 58), (212, 60), (214, 66), (220, 66), (220, 126), (200, 126),
                    (200, 72), (190, 62),
                ])
            context.americasBox(ink.stone, 132, 70, 88, 2.4)
            context.americasBox(ink.mid, 132, 72.4, 88, 1)
            context.arches(CGRect(x: 157, y: 80, width: 34, height: 46), count: 1, ink.deep)
            for left in [159.0, 184.6] { context.americasBox(ink.stone, left, 90, 4, 36) }
            context.arches(CGRect(x: 137, y: 84, width: 18, height: 20), count: 1, ink.ridge)
            context.arches(CGRect(x: 163, y: 46, width: 17, height: 20), count: 1, ink.ridge)
            let brick = ink.roof.mix(with: ink.pale, by: 0.35)
            for (left, top) in [
                (134.0, 76.0), (144.0, 60.0), (152.0, 52.0), (138.0, 108.0), (148.0, 114.0), (184.0, 54.0),
                (192.0, 76.0), (206.0, 66.0), (208.0, 112.0), (96.0, 91.0), (124.0, 90.0), (160.0, 38.0),
            ] { context.americasBox(brick, left, top, 7, 3) }
        }

        static let lapacho: NativeCountryDrawing = { context, ink in
            let bloom = ink.roof.mix(with: ink.pale, by: 0.18), shade = ink.roof.mix(with: ink.deep, by: 0.2)
            for limb: NativeAmericasPoints in [
                [(208, 126), (207, 104), (196, 88)], [(208, 126), (208, 100), (216, 84)],
                [(207, 112), (206, 92), (206, 76)],
            ] { context.americasBend(ink.deep, 2.6, limb) }
            for (center, top, width) in [(194.0, 78.0, 24.0), (214.0, 72.0, 28.0), (204.0, 64.0, 24.0)] {
                context.americasOval(bloom, center - width / 2, top, width, width * 0.72)
            }
            for (center, top, width) in [(198.0, 88.0, 14.0), (214.0, 84.0, 16.0)] {
                context.americasOval(shade, center - width / 2, top, width, width * 0.5)
            }
            context.americasLand(ink.leaf, [(34, 132), (62, 121), (100, 119), (220, 119)])
            context.americasLand(
                ink.roof.mix(with: ink.deep, by: 0.35), [(26, 132), (58, 125.4), (110, 123.6), (220, 123.6)])
            for (center, top) in [(200.0, 121.0), (212.0, 121.8), (190.0, 122.0)] {
                context.americasPill(bloom, center, top, 7, 1.8)
            }
            context.ground(ink)
        }

        static func oxCart(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var cart = context.americasPlaced(CGPoint(x: 36 + 48 * travel, y: 129))
            cart.americasBlob(ink.pale, [(-2, -16), (-2, -34), (12, -39), (27, -34), (27, -16)])
            for left in [5.0, 12, 19] { cart.americasBox(ink.stone, left, -36, 1.6, 20) }
            cart.americasBox(ink.accent, -3, -19, 32, 6)
            cart.americasLine(ink.roof, 1.8, [(28, -15), (58, -18)])
            cart.disc(CGPoint(x: 13, y: -10), 10, ink.accent)
            cart.disc(CGPoint(x: 13, y: -10), 7.8, ink.deep)
            for spoke in 0..<4 {
                let angle = Double(spoke) * .pi / 4 + travel * 5
                cart.americasLine(
                    ink.accent, 1.5,
                    [
                        (13 - 8 * cos(angle), -10 - 8 * sin(angle)), (13 + 8 * cos(angle), -10 + 8 * sin(angle)),
                    ])
            }
            cart.disc(CGPoint(x: 13, y: -10), 2.2, ink.accent)
            ox(&cart, ink, travel)
        }

        private static func ox(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let hide = ink.accent.mix(with: ink.deep, by: 0.5), dark = ink.accent.mix(with: ink.deep, by: 0.75)
            for (index, foot) in [36.0, 40.5, 53, 57].enumerated() {
                let step = 2.4 * sin(travel * 26 + Double(index) * 1.6) * (1 - travel)
                context.americasShape(
                    index.isMultiple(of: 2) ? dark : hide,
                    [(foot - 1.6, -12), (foot + 2, -12), (foot + 1 + step, 0), (foot - 1.2 + step, 0)])
            }
            context.americasBend(dark, 1.1, [(34, -20), (31.4, -17), (32, -7)])
            context.americasShape(
                hide,
                [
                    (33, -20), (36, -23), (49, -22.4), (54, -27), (59, -25), (63, -20), (62, -11), (58, -8), (42, -8.4),
                    (34.4, -10),
                ])
            context.americasShape(
                hide,
                [
                    (58, -24.4), (66, -25), (70, -22), (76, -14.4), (74.4, -11), (69.6, -11), (65, -14), (62, -8.4),
                    (58, -10),
                ])
            context.americasShape(ink.stone, [(73, -18), (76, -14.4), (74.4, -11), (70.4, -11)])
            context.americasShape(dark, [(65, -23.4), (59, -21.4), (64, -19.4)])
            context.americasBend(ink.ridge, 1.7, [(65.4, -24.6), (62.6, -30), (67, -33)])
            context.americasBend(ink.ridge, 1.7, [(68, -23.6), (72, -28), (77, -26.4)])
            context.americasBox(ink.roof, 56, -28.4, 2.8, 9)
            context.disc(CGPoint(x: 69.4, y: -19), 0.8, ink.pale)
        }
    }

    enum NativeUruguayScene {
        static let city: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 112, y: 42), radius: 14, ink)
            for (left, top, width) in [
                (74.0, 104.0, 16.0), (88.0, 92.0, 20.0), (106.0, 98.0, 14.0), (118.0, 84.0, 18.0), (206.0, 70.0, 14.0),
            ] {
                context.americasBox(ink.slope, left, top, width, 129 - top)
                context.windows(
                    CGRect(x: left + 1, y: top + 3, width: width - 2, height: 22), columns: 3, rows: 3, ink.stone)
            }
        }

        static let palace: NativeCountryDrawing = { context, ink in
            context.americasBox(ink.pale, 134, 60, 74, 70)
            context.americasBox(ink.stone, 184, 60, 24, 70)
            context.windows(CGRect(x: 137, y: 66, width: 68, height: 44), columns: 11, rows: 6, ink.ridge)
            for top in [60.0, 72, 109] { context.americasBox(ink.stone, 132, top, 78, 2) }
            context.arches(CGRect(x: 135, y: 112, width: 72, height: 18), count: 7, ink.deep)
            for center in [136.0, 206] {
                context.americasBox(ink.pale, center - 5, 52, 10, 58)
                context.americasBox(ink.stone, center + 1.4, 52, 3.6, 58)
                for step in 0..<5 { context.americasBox(ink.ridge, center - 2.4, 57 + Double(step) * 10, 3, 5) }
                context.dome(center, base: 52, width: 12, height: 10, ink.ridge)
                context.americasBox(ink.ridge, center - 0.6, 38, 1.2, 5)
            }
            context.americasBox(ink.pale, 154, 30, 30, 32)
            context.americasBox(ink.stone, 173, 30, 11, 32)
            context.windows(CGRect(x: 157, y: 33, width: 24, height: 28), columns: 4, rows: 4, ink.ridge)
            context.americasBox(ink.ridge, 152, 28.6, 34, 2)
            for center in [156.0, 182] {
                context.americasBox(ink.pale, center - 2.6, 22, 5.2, 7)
                context.dome(center, base: 22, width: 6.6, height: 6, ink.ridge)
            }
            context.americasBox(ink.pale, 161, 17, 16, 12)
            context.americasBox(ink.stone, 171, 17, 6, 12)
            context.arches(CGRect(x: 162, y: 19, width: 14, height: 10), count: 3, ink.deep)
            context.dome(169, base: 17, width: 17, height: 7, ink.ridge)
            context.americasBox(ink.accent, 168, 6, 2, 4.6)
        }

        static let plaza: NativeCountryDrawing = { context, ink in
            for (center, height, lean) in [(72.0, 38.0, -2.0), (126.0, 46.0, 2.0), (216.0, 54.0, -2.0)] {
                context.palm(center, base: 126, height: height, lean: lean, ink)
            }
            context.americasBox(ink.stone, 84, 97, 32, 30)
            context.americasBox(ink.pale, 87, 97, 6, 30)
            context.americasBox(ink.pale, 106, 97, 6, 30)
            context.americasBox(ink.pale, 82, 94, 36, 4)
            context.americasShape(ink.stone, [(86, 94), (100, 87), (114, 94)])
            context.arches(CGRect(x: 90.4, y: 102, width: 19, height: 25), count: 1, ink.deep)
            context.americasLand(ink.ridge, [(24, 132), (52, 126.4), (90, 124.6), (220, 124.6)])
            context.ground(ink)
        }

        static func cachila(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let car = context.americasPlaced(CGPoint(x: 40 + 74 * travel, y: 129))
            car.americasShape(ink.accent, [(4, -9), (4, -29), (24, -29), (26, -19), (41, -17.4), (41, -9)])
            car.americasShape(ink.deep, [(1.6, -28.6), (4, -31.4), (23, -31.4), (28, -28.6)])
            for (left, width) in [(6.4, 5.6), (14.4, 7.6)] { car.americasBox(ink.pale, left, -26.4, width, 7.6) }
            car.americasBox(ink.roof, 4, -17, 22, 1.4)
            car.americasBox(ink.roof, 12.8, -17, 1, 8)
            for left in [29.0, 32, 35] { car.americasBox(ink.roof, left, -16, 1.2, 5) }
            car.americasBox(ink.stone, 41, -18.4, 2.4, 9.6)
            car.disc(CGPoint(x: 44.4, y: -14.4), 2.4, ink.pale)
            car.americasBox(ink.deep, 12, -8.4, 20, 2)
            for wheel in [7.0, 38] {
                car.americasBend(
                    ink.deep, 2.4,
                    [(wheel - 9, -5), (wheel - 8, -13), (wheel, -15.4), (wheel + 8, -13), (wheel + 9.4, -6)])
                car.disc(CGPoint(x: wheel, y: -5.8), 5.8, ink.ground.mix(with: ink.deep, by: 0.6))
                car.disc(CGPoint(x: wheel, y: -5.8), 4.4, ink.pale)
                for spoke in 0..<3 {
                    let angle = Double(spoke) * .pi / 3 + travel * 8
                    car.americasLine(
                        ink.ridge, 0.9,
                        [
                            (wheel - 4 * cos(angle), -5.8 - 4 * sin(angle)),
                            (wheel + 4 * cos(angle), -5.8 + 4 * sin(angle)),
                        ])
                }
            }
        }
    }

    enum NativeVenezuelaScene {
        static let tepui: NativeCountryDrawing = { context, ink in
            context.americasShape(
                ink.slope, [(39, 121), (48, 100), (51, 80), (57, 75), (78, 73), (84, 78), (90, 96), (100, 121)])
            context.americasShape(
                ink.slope,
                [
                    (82, 121), (90, 92), (93, 62), (96, 40), (102, 34), (114, 33), (118, 27), (138, 26), (144, 21),
                    (158, 22), (163, 26), (176, 23), (190, 18), (208, 20), (220, 17), (220, 121),
                ])
            for (left, top, width) in [
                (98.0, 38.0, 6.0), (112.0, 34.0, 5.0), (124.0, 27.0, 9.0), (144.0, 22.0, 6.0), (176.0, 23.0, 8.0),
                (196.0, 19.0, 7.0), (212.0, 19.0, 8.0),
            ] {
                context.americasShape(
                    ink.mid,
                    [
                        (left, top), (left + width, top), (left + width + 2, top + 30), (left + width - 1, 118),
                        (left - 3, 118), (left + 1, top + 40),
                    ])
            }
            for (left, top, width) in [(133.0, 26.0, 5.0), (152.0, 22.0, 9.0), (184.0, 20.0, 6.0), (203.0, 20.0, 5.0)] {
                context.americasShape(
                    ink.ridge,
                    [
                        (left, top), (left + width, top), (left + width - 1, top + 34), (left + width + 2, 118),
                        (left - 2, 118), (left + 1, top + 28),
                    ])
            }
            context.americasShape(
                ink.leaf,
                [
                    (96, 40), (102, 34), (114, 33), (118, 27), (138, 26), (144, 21), (158, 22), (163, 26), (176, 23),
                    (190, 18), (208, 20), (220, 17), (220, 20), (208, 23), (190, 21), (176, 26), (163, 29), (158, 25),
                    (145, 24), (139, 29), (119, 30), (115, 36), (103, 37),
                ])
        }

        static let falls: NativeCountryDrawing = { context, ink in
            let shade = ink.leaf.mix(with: ink.deep, by: 0.45)
            context.americasLand(shade, [(58, 132), (84, 112), (110, 102), (140, 92), (180, 88), (220, 84)])
            context.americasShape(
                ink.pale, [(160.6, 28), (163.4, 28), (164.6, 60), (168, 96), (156, 96), (159.6, 60)])
            for (left, top, width) in [(132.0, 95.0, 62.0), (143.0, 90.0, 36.0), (112.0, 101.0, 50.0)] {
                context.americasPill(ink.haze, left, top, width, 7)
            }
            context.americasCanopy(
                ink.leaf,
                [
                    (70, 113, 16), (86, 108, 20), (104, 105, 20), (122, 104, 22), (140, 106, 20), (158, 107, 20),
                    (180, 104, 22),
                    (204, 100, 24),
                ], floor: 122)
        }

        static let river: NativeCountryDrawing = { context, ink in
            context.water(top: 119, from: 28, ink)
            for (left, top, width) in [(128.0, 121.0, 16.0), (150.0, 124.0, 11.0), (176.0, 121.6, 14.0)] {
                context.americasLand(
                    ink.stone,
                    [(left, 128), (left + width * 0.2, top), (left + width * 0.8, top), (left + width, 128)],
                    floor: 128)
            }
            context.palm(78, base: 121, height: 40, lean: -3, ink)
            context.palm(90, base: 121, height: 28, lean: 3, ink)
            context.americasBend(ink.deep, 2.4, [(204, 128), (205, 112), (198, 98)])
            context.americasBend(ink.deep, 2.4, [(205, 122), (206, 108), (213, 96)])
            for (center, top, width) in [(196.0, 88.0, 22.0), (213.0, 84.0, 24.0), (204.0, 78.0, 20.0)] {
                context.americasOval(ink.accent, center - width / 2, top, width, width * 0.76)
            }
            context.americasLand(ink.leaf, [(178, 131), (190, 124), (206, 121), (220, 121)])
            context.ground(ink)
        }

        static func plane(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let plane = context.americasPlaced(
                CGPoint(x: 46 + 60 * travel, y: 66 - 14 * travel), scale: 0.95, turn: -8 + 6 * travel)
            plane.americasShape(ink.roof, [(-1, -1), (-5, -11), (0, -11), (7, -2)])
            plane.americasBlob(ink.accent, [(-2, -2), (10, -5), (26, -6), (35, -4), (36, 2), (26, 5), (12, 3)])
            plane.americasShape(ink.pale, [(18, -5), (20, -8.6), (27, -8.6), (30, -4.6)])
            plane.americasLine(ink.deep, 1, [(17, 2), (23, -8)])
            plane.americasPill(ink.roof, 10, -10.6, 23, 3)
            plane.americasBox(ink.deep, 35, -8 + 2 * sin(travel * 40), 1.4, 13)
            plane.americasLine(ink.deep, 1, [(24, 4), (22, 9)])
            plane.disc(CGPoint(x: 22, y: 9.4), 2.2, ink.deep)
        }
    }
#endif
