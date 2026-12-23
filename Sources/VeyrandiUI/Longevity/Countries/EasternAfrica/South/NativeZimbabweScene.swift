#if os(iOS)
    import SwiftUI

    enum NativeZimbabweScene {
        static let kopje: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([
                    (34, 138), (58, 116), (76, 103), (96, 98), (116, 92), (140, 78), (166, 70), (194, 74), (234, 66),
                    (234, 138),
                    (130, 144),
                ]), with: .color(ink.slope))
            for (left, top, size) in [
                (74.0, 86.0, CGSize(width: 15, height: 16)), (88.0, 82.0, CGSize(width: 17, height: 19)),
                (73.0, 68.0, CGSize(width: 30, height: 16)), (102.0, 91.0, CGSize(width: 13, height: 10)),
            ] {
                context.easternAfricaShade(
                    .easternAfricaCurve([
                        (left, top + size.height * 0.62), (left + size.width * 0.12, top + size.height * 0.14),
                        (left + size.width * 0.56, top), (left + size.width * 0.96, top + size.height * 0.3),
                        (left + size.width * 0.94, top + size.height * 0.9),
                        (left + size.width * 0.5, top + size.height),
                        (left + size.width * 0.1, top + size.height * 0.96),
                    ]), ink.stone, from: left + size.width * 0.58, ink.mid)
            }
            for (left, base, height) in [(140.0, 90.0, 30.0), (208.0, 90.0, 40.0)] {
                context.fill(
                    .polygon([
                        (left - 1.8, base), (left - 1, base - height), (left + 1.2, base - height), (left + 2, base),
                    ]),
                    with: .color(ink.deep))
                context.easternAfricaLine([(left, base - 14), (left + 7, base - 25)], 1.4, ink.deep)
                context.easternAfricaLine([(left, base - 10), (left - 7, base - 21)], 1.4, ink.deep)
            }
            context.easternAfricaCrown([(127, 68, 7), (137, 59, 9), (149, 62, 8), (143, 70, 7), (132, 72, 6)], ink)
            context.easternAfricaCrown([(195, 56, 8), (203, 44, 10), (216, 48, 11), (212, 60, 9)], ink)
        }

        static let enclosure: NativeCountryDrawing = { context, ink in
            let wall = Path.polygon([
                (106, 128), (107, 102), (112, 97), (122, 94), (134, 90), (146, 90), (148, 87), (170, 85.6), (196, 86),
                (198, 84), (220, 85), (220, 128),
            ])
            context.fill(wall, with: .color(ink.mid))
            var face = context
            face.clip(to: wall)
            var courses = Path(), joints = Path(), chevron = Path()
            for course in 0..<8 {
                let level = 100 + Double(course) * 3.8
                courses.addPath(
                    .polygon([
                        (104, level + 4), (140, level + 0.6), (220, level), (220, level + 0.9), (140, level + 1.5),
                        (104, level + 4.9),
                    ]))
                for joint in 0..<9 {
                    let left = 108 + Double(joint) * 13 + Double(course * 7 % 12)
                    joints.addPath(.box(left, level + (left < 140 ? 2 : 0.6), 0.9, 3.4))
                }
            }
            for tooth in 0..<30 {
                let left = 108 + Double(tooth) * 4, top = left < 140 ? 92.4 + (140 - left) * 0.14 : 92.0
                chevron.addPath(
                    .polygon([
                        (left, top + 4.4), (left + 2, top), (left + 4, top + 4.4), (left + 4, top + 6.4),
                        (left + 2, top + 2.2), (left, top + 6.4),
                    ]))
            }
            face.fill(courses, with: .color(ink.ridge))
            face.fill(joints, with: .color(ink.ridge))
            face.fill(chevron, with: .color(ink.pale))

            tower(context, ink)
        }

        private static func tower(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let cone = Path {
                $0.move(to: CGPoint(x: 153, y: 128))
                $0.addQuadCurve(to: CGPoint(x: 167, y: 44), control: CGPoint(x: 159, y: 84))
                for (left, top) in [
                    (168.0, 38.6), (171.0, 38.0), (171.4, 37.0), (177.0, 37.4), (177.4, 38.6), (182.0, 38.4),
                    (182.4, 39.8), (186.0, 40.4),
                    (186.4, 45.0),
                ] {
                    $0.addLine(to: CGPoint(x: left, y: top))
                }
                $0.addQuadCurve(to: CGPoint(x: 201, y: 128), control: CGPoint(x: 194, y: 84))
            }
            let warm = ink.pale.mix(with: ink.accent, by: 0.24)
            context.easternAfricaShade(cone, warm, from: 181, ink.stone)
            var stones = context
            stones.clip(to: cone)
            var courses = Path(), joints = Path()
            for course in 0..<21 {
                let level = 37 + Double(course) * 4.4
                courses.addPath(
                    Path {
                        $0.move(to: CGPoint(x: 148, y: level - 1.4))
                        $0.addQuadCurve(to: CGPoint(x: 206, y: level - 1.4), control: CGPoint(x: 177, y: level + 8.6))
                        $0.addLine(to: CGPoint(x: 206, y: level - 0.4))
                        $0.addQuadCurve(to: CGPoint(x: 148, y: level - 0.4), control: CGPoint(x: 177, y: level + 9.6))
                    })
                for joint in 0..<6 {
                    let left = 152 + Double(joint) * 9 + Double(course * 5 % 9), part = (left - 148) / 58
                    joints.addPath(.box(left, level - 0.4 + 20 * part * (1 - part), 0.9, 3.8))
                }
            }
            let line = ink.stone.mix(with: ink.mid, by: 0.5)
            stones.fill(courses, with: .color(line))
            stones.fill(joints, with: .color(line))
        }

        static let boulders: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([
                    (28, 142), (60, 127), (100, 124), (150, 124.6), (190, 123.6), (234, 121), (234, 142), (130, 146),
                ]),
                with: .color(ink.easternAfricaStraw))
            for (left, width) in [(101.0, 6.0), (108.0, 8.0), (160.0, 7.0), (170.0, 5.0), (192.0, 8.0)] {
                context.easternAfricaShade(
                    .easternAfricaDome(left, base: 127, width: width, height: width * 0.6), ink.stone, from: left + 1,
                    ink.mid)
            }
            for (left, height) in [(207.0, 12.0), (215.0, 15.0)] {
                for lean in [-6.0, -2.4, 2.4, 6.0] {
                    context.fill(
                        .polygon([(left - 1.6, 129), (left + 1.6, 129), (left + lean, 129 - height)]),
                        with: .color(ink.leaf))
                }
                context.easternAfricaLine([(left, 126), (left, 122 - height)], 1, ink.leaf)
                context.fill(
                    .polygon([
                        (left - 1.9, 122 - height), (left + 1.9, 122 - height), (left + 0.5, 111 - height),
                        (left - 0.5, 111 - height),
                    ]),
                    with: .color(ink.accent))
            }
            context.easternAfricaGrass(138, base: 129, height: 8, ink.leaf)
            context.ground(ink)
        }

        static func zebras(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            zebra(context.easternAfricaPlaced(36 + 38 * travel, 127.6, scale: 0.88), ink, 38 * travel / 0.88 + 6)
            zebra(context.easternAfricaPlaced(74 + 38 * travel, 129, scale: 1.02), ink, 38 * travel / 1.02)
        }

        private static func zebra(_ context: GraphicsContext, _ ink: NativeCountryInk, _ distance: Double) {
            let walk = NativeEasternAfricaWalk(
                hind: CGPoint(x: 5.4, y: -14), fore: CGPoint(x: 21.4, y: -14), width: 4.8, ankle: 1.9, reach: 4.4,
                lift: 2.4,
                hock: 1.6, toe: 0.9)
            var rings = Path()
            for level in stride(from: -11.4, to: -2, by: 2.3) { rings.addPath(.box(-6, level, 40, 1)) }
            for near in [false, true] {
                let coat = near ? ink.pale : ink.stone
                if near { trunk(context, ink) }
                let pair = walk.pair(distance, near: near)
                context.fill(pair.legs, with: .color(coat))
                var bands = context
                bands.clip(to: pair.legs)
                bands.fill(rings, with: .color(ink.deep))
                context.fill(pair.hooves, with: .color(ink.deep))
            }
        }

        private static func trunk(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.easternAfricaLine([(1.4, -18), (-1.6, -14), (-1.8, -10)], 1.1, ink.pale)
            context.fill(.polygon([(-2.6, -11), (-1, -11), (-0.8, -6), (-2.8, -6)]), with: .color(ink.deep))
            context.fill(
                .easternAfricaCurve([(17, -20), (19, -26.6), (23, -31.6), (26, -31.6), (25, -28), (22, -21)]),
                with: .color(ink.deep))
            let body = Path.easternAfricaCurve([
                (0.8, -16), (3.6, -20.6), (10, -20.2), (17, -21), (20.6, -26), (24, -30.6), (27.4, -30.4),
                (30.6, -26.4),
                (34, -22.4), (32.6, -20), (28.6, -22.4), (26.6, -19), (25, -14), (21.6, -11.2), (13, -10.2), (5, -11),
            ])
            context.fill(body, with: .color(ink.pale))
            var hide = context, stripes = Path()
            hide.clip(to: body)
            for (top, foot) in [
                (1.0, -3.0), (4.4, -0.4), (7.6, 3.4), (10.6, 8.0), (13.6, 12.0), (16.6, 15.8), (19.4, 19.6),
                (22.0, 23.2),
            ] {
                stripes.addPath(.polygon([(top, -23), (top + 1.5, -23), (foot + 1.3, -9), (foot, -9)]))
            }
            for level in [-29.4, -26.6, -23.8, -21.0] {
                stripes.addPath(.polygon([(17, level), (27.4, level + 3.4), (27.2, level + 4.7), (17, level + 1.5)]))
            }
            hide.fill(stripes, with: .color(ink.deep))
            hide.fill(.polygon([(31.6, -26), (36, -22), (32, -19), (30.4, -22.6)]), with: .color(ink.deep))
            context.fill(.polygon([(23.6, -30), (23.6, -34), (26, -30.6)]), with: .color(ink.pale))
            context.disc(CGPoint(x: 28.6, y: -27), 0.9, ink.deep)
        }
    }
#endif
