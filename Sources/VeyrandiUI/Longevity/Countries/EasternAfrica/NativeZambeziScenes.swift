#if os(iOS)
    import SwiftUI

    enum NativeZambiaScene {
        static let falls: NativeCountryDrawing = { context, ink in
            for (left, top, radius) in [
                (150.0, 40.0, 8.0), (158.0, 31.0, 10.0), (170.0, 24.0, 12.0), (185.0, 20.0, 10.0), (110.0, 46.0, 7.0),
                (118.0, 40.0, 8.0),
            ] {
                context.disc(CGPoint(x: left, y: top), radius, ink.haze)
            }
            for center in [92.0, 102.0, 130.0, 139.0, 196.0, 206.0, 216.0] {
                context.disc(CGPoint(x: center, y: 47), 6, ink.leaf)
            }
            context.fill(
                .polygon([(62, 132), (70, 96), (78, 74), (82, 56), (88, 49), (220, 47), (220, 132)]),
                with: .color(ink.ridge))
            context.fill(.polygon([(86, 51), (88, 48), (220, 46), (220, 51)]), with: .color(ink.mid))
            for (left, width) in [
                (90.0, 13.0), (107.0, 24.0), (136.0, 9.0), (149.0, 32.0), (185.0, 12.0), (201.0, 24.0),
            ] {
                context.fill(
                    .polygon([(left, 50), (left + width, 50), (left + width + 1.4, 126), (left - 1.4, 126)]),
                    with: .color(ink.pale))
                for streak in 0..<Int(width / 6) {
                    context.fill(
                        .box(left + 3 + Double(streak) * 6, 55 + Double(streak % 3) * 7, 1.3, 60),
                        with: .color(ink.stone))
                }
            }
            for (left, top, radius) in [
                (92.0, 122.0, 9.0), (108.0, 116.0, 11.0), (126.0, 119.0, 11.0), (144.0, 114.0, 12.0),
                (162.0, 118.0, 12.0),
                (180.0, 116.0, 11.0), (198.0, 120.0, 10.0),
            ] {
                context.disc(CGPoint(x: left, y: top), radius, ink.haze)
            }
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            context.fill(
                .polygon([(26, 132), (36, 108), (42, 93), (62, 93), (66, 106), (74, 116), (78, 132)]),
                with: .color(ink.mid))
            context.fill(
                .polygon([(58, 93), (62, 93), (66, 106), (74, 116), (78, 132), (62, 132), (64, 112)]),
                with: .color(ink.ridge))
            context.fill(
                .polygon([(192, 132), (196, 114), (204, 104), (207, 93), (220, 93), (220, 132)]), with: .color(ink.mid))
            var lower: [(Double, Double)] = []
            for part in 0...16 {
                let place = Double(part) / 16 * 2 - 1
                lower.append((135 + place * 67, 98 + place * place * 22))
            }
            context.easternAfricaLine(lower, 2.4, ink.deep)
            for (index, joint) in lower.enumerated() {
                context.easternAfricaLine([(joint.0, 92), joint], 1.1, ink.deep)
                if index > 0 {
                    let last = lower[index - 1], high = joint.0 > 135 ? (last.0, 92.0) : (joint.0, 92.0)
                    context.easternAfricaLine([high, joint.0 > 135 ? joint : last], 0.8, ink.deep)
                }
            }
            context.fill(.box(40, 89.6, 180, 3.4), with: .color(ink.deep))
            for post in 0..<30 { context.fill(.box(41 + Double(post) * 6.2, 86, 0.8, 4), with: .color(ink.deep)) }
            context.fill(.box(40, 85.6, 180, 0.9), with: .color(ink.deep))
        }

        static let rapids: NativeCountryDrawing = { context, ink in
            context.fill(.polygon([(72, 132), (78, 124), (194, 124), (200, 132)]), with: .color(ink.mid))
            for (left, top) in [(88.0, 126.0), (122.0, 127.4), (150.0, 125.6), (172.0, 127.4)] {
                context.fill(.box(left, top, 16, 0.9), with: .color(ink.pale))
            }
            for (center, top, radius) in [
                (48.0, 124.0, 8.0), (58.0, 127.0, 7.0), (208.0, 122.0, 9.0), (218.0, 118.0, 9.0),
            ] {
                context.disc(CGPoint(x: center, y: top), radius, ink.leaf)
            }
            context.ground(ink)
        }

        static func steamTrain(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let train = context.easternAfricaPlaced(42 + 84 * travel, 89.6)
            for puff in 0..<4 {
                let drift = Double(puff), pulse = sin(travel * 30 + drift)
                train.disc(CGPoint(x: 62 - drift * 6.4, y: -19 - drift * 3.4 + pulse), 2 + drift * 0.9, ink.stone)
            }
            for car in 0..<2 {
                let left = Double(car) * 21
                train.fill(.box(left, -12, 19.4, 9.6), with: .color(ink.accent))
                train.fill(.box(left - 0.6, -13.4, 20.6, 1.8), with: .color(ink.pale))
                train.windows(CGRect(x: left + 1, y: -11, width: 17.4, height: 5.6), columns: 4, rows: 1, ink.deep)
                for wheel in [4.0, 15.0] { train.disc(CGPoint(x: left + wheel, y: -1.8), 1.7, ink.deep) }
            }
            train.fill(.box(42, -11, 7, 8), with: .color(ink.deep))
            train.fill(.box(49.6, -14.6, 7.4, 12), with: .color(ink.roof))
            train.fill(.box(48.8, -15.6, 9, 1.6), with: .color(ink.deep))
            train.fill(.box(51, -12.6, 4, 3.6), with: .color(ink.pale))
            train.fill(.box(56, -10.6, 15, 7), with: .color(ink.deep))
            train.fill(.box(66, -15.4, 2.8, 5.4), with: .color(ink.deep))
            train.fill(.box(65.2, -16.2, 4.4, 1.5), with: .color(ink.deep))
            train.fill(.box(60, -12.4, 3, 2.4), with: .color(ink.accent))
            train.fill(.polygon([(70, -4), (74.4, -0.4), (70, -0.4)]), with: .color(ink.roof))
            for wheel in [52.0, 57.6, 63.2, 68.4] { train.disc(CGPoint(x: wheel, y: -2.2), 2.1, ink.roof) }
        }
    }

    enum NativeZimbabweScene {
        static let kopje: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([
                    (52, 136), (74, 112), (96, 92), (118, 86), (140, 70), (164, 66), (190, 74), (232, 66), (232, 138),
                ]), with: .color(ink.slope))
            for (center, top, radius) in [
                (126.0, 72.0, 11.0), (142.0, 62.0, 13.0), (204.0, 58.0, 14.0), (218.0, 64.0, 13.0), (112.0, 82.0, 9.0),
            ] {
                context.disc(CGPoint(x: center, y: top), radius, ink.leaf)
            }
        }

        static let enclosure: NativeCountryDrawing = { context, ink in
            let wall = Path.polygon([
                (84, 128), (88, 98), (98, 91), (120, 86), (150, 83), (190, 82), (220, 84), (220, 128),
            ])
            context.fill(wall, with: .color(ink.mid))
            var face = context
            face.clip(to: wall)
            for course in 0..<8 {
                face.fill(.box(80, 98 + Double(course) * 4.2, 140, 0.9), with: .color(ink.ridge))
            }
            for tooth in 0..<36 {
                let left = 84 + Double(tooth) * 4
                face.fill(
                    .polygon([(left, 95.4), (left + 2, 90), (left + 4, 95.4), (left + 2, 93)]), with: .color(ink.pale))
            }
            tower(context, ink)
        }

        private static func tower(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let cone = Path.easternAfricaCurve([
                (155, 128), (157, 108), (160.6, 84), (164, 60), (167.6, 42), (172, 35), (182, 35), (186.4, 42),
                (190, 60), (193.4, 84), (197, 108), (199, 128),
            ])
            context.easternAfricaShade(cone, ink.pale.mix(with: ink.accent, by: 0.24), from: 181, ink.stone)
            var stones = context
            stones.clip(to: cone)
            for course in 0..<19 {
                let level = 40 + Double(course) * 4.6
                stones.fill(.box(150, level, 31, 0.8), with: .color(ink.stone))
                stones.fill(.box(181, level, 25, 0.8), with: .color(ink.mid))
                let joint = 158 + Double(course * 7 % 19)
                stones.fill(.box(joint, level, 0.8, 4.6), with: .color(ink.stone))
            }
        }

        static let boulders: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([(40, 138), (74, 125), (120, 122), (180, 124), (232, 121), (232, 138)]),
                with: .color(ink.easternAfricaStraw))
            for (left, top, size) in [
                (54.0, 108.0, CGSize(width: 24, height: 20)), (72.0, 102.0, CGSize(width: 26, height: 26)),
                (60.0, 84.0, CGSize(width: 36, height: 19)),
            ] {
                context.easternAfricaShade(
                    .easternAfricaCurve([
                        (left, top + size.height * 0.6), (left + size.width * 0.14, top + size.height * 0.1),
                        (left + size.width * 0.6, top), (left + size.width, top + size.height * 0.36),
                        (left + size.width * 0.9, top + size.height), (left + size.width * 0.14, top + size.height),
                    ]), ink.stone, from: left + size.width * 0.58, ink.mid)
            }
            for left in [208.0, 215.0] {
                for lean in [-6.0, -2.4, 2.4, 6.0] {
                    context.fill(
                        .polygon([(left - 1.6, 129), (left + 1.6, 129), (left + lean, 116)]), with: .color(ink.leaf))
                }
                context.easternAfricaLine([(left, 126), (left, 108)], 1, ink.leaf)
                context.fill(
                    Path(ellipseIn: CGRect(x: left - 1.7, y: 100, width: 3.4, height: 10)), with: .color(ink.accent))
            }
            context.ground(ink)
        }

        static func zebras(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let step = NativeEasternAfricaGait.step(travel, 2.6)
            zebra(context.easternAfricaPlaced(38 + 46 * travel, 127.6, scale: 0.86), ink, -step)
            zebra(context.easternAfricaPlaced(74 + 50 * travel, 129), ink, step)
        }

        private static func zebra(_ context: GraphicsContext, _ ink: NativeCountryInk, _ step: Double) {
            context.easternAfricaLegs([(5.4, -12, 2.4), (20, -12, 2.4)], step: step, ink.stone)
            context.easternAfricaLine([(1, -17), (-2.4, -12), (-2.4, -7)], 1.4, ink.deep)
            context.fill(
                .polygon([(17, -20), (20, -26.6), (24.6, -30.4), (26.6, -29), (22, -20)]), with: .color(ink.deep))
            let body = Path.easternAfricaCurve([
                (0.6, -16), (4.6, -20.4), (12, -19.6), (18, -20.6), (22, -26), (25.4, -29.4), (28, -28), (32.4, -22.6),
                (31, -20.4), (27, -22), (24.4, -17), (22, -11.4), (13, -10), (5, -10.8), (1.4, -12.4),
            ])
            context.fill(body, with: .color(ink.pale))
            context.easternAfricaLegs([(4, -12, 2.6), (21, -13, 2.6)], step: -step, ink.pale)
            var hide = context
            hide.clip(to: body)
            for stripe in 0..<9 {
                let left = 1 + Double(stripe) * 2.7, lean = stripe < 4 ? 3.0 - Double(stripe) : 0.4
                hide.fill(
                    .polygon([(left, -22), (left + 1.3, -22), (left + 0.9 - lean, -9), (left - lean, -9)]),
                    with: .color(ink.deep))
            }
            for level in [-26.6, -23.8, -21.0] {
                hide.fill(
                    .polygon([(18, level - 1), (28, level + 3), (28, level + 4.2), (18, level + 0.4)]),
                    with: .color(ink.deep))
            }
            hide.fill(.polygon([(30, -26), (34, -22), (31, -19), (29, -22)]), with: .color(ink.deep))
            for level in [-9.0, -6.0] {
                context.fill(.box(2.6 - step * level / -13, level, 2.8, 1.1), with: .color(ink.deep))
                context.fill(.box(19.6 + step * level / -13, level, 2.8, 1.1), with: .color(ink.deep))
            }
        }
    }
#endif
