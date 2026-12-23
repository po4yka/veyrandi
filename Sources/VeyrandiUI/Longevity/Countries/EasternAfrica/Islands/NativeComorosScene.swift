#if os(iOS)
    import SwiftUI

    enum NativeComorosScene {
        static let volcano: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 84, y: 60), radius: 12, ink)
            let shield = Path.easternAfricaCone(34...290, 124...150, top: 46)
            context.fill(shield, with: .color(ink.slope))
            var side = context
            side.clip(to: shield)
            side.fill(
                .polygon([(140, 40), (143, 58), (136, 74), (148, 96), (140, 134), (290, 134), (290, 40)]),
                with: .color(ink.mid))
            side.fill(.polygon([(120, 40), (152, 40), (147, 49), (138, 51.4), (129, 49.4)]), with: .color(ink.ridge))
            for points in [
                [(118.0, 60.0), (122.0, 56.0), (114.0, 80.0), (98.0, 104.0), (106.0, 80.0)],
                [(160.0, 66.0), (166.0, 74.0), (172.0, 100.0), (160.0, 92.0)],
            ] {
                side.fill(.polygon(points), with: .color(ink.mid.mix(with: ink.ridge, by: 0.4)))
            }
            context.easternAfricaCloud(136, 38, width: 40, ink.haze)
            context.fill(
                .easternAfricaCurve([
                    (46, 134), (72, 114), (102, 102), (140, 93), (180, 90), (236, 88), (236, 136), (140, 140),
                ]),
                with: .color(ink.easternAfricaBush))
            context.easternAfricaCrown([(94, 104, 5), (102, 99, 6.4), (111, 101, 5)], ink)
        }

        static let mosque: NativeCountryDrawing = { context, ink in
            minaret(context, ink)
            for (left, right, count, wall) in [
                (134.0, 148.0, 3, ink.stone), (148.0, 202.0, 9, ink.pale), (202.0, 220.0, 3, ink.stone),
            ] {
                facade(context, ink, left...right, count: count, wall)
            }
        }

        private static func minaret(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.easternAfricaShade(.box(172, 34, 20, 48), ink.pale, from: 185, ink.stone)
            for (top, height) in [(39.0, 13.0), (58.0, 13.0)] {
                for left in [174.4, 179.6, 186.4] {
                    context.fill(.easternAfricaArch(left, top, 3.6, height), with: .color(ink.ridge))
                }
                context.fill(.box(171, top + height + 1.4, 22, 1.5), with: .color(ink.slope))
            }
            context.fill(.box(170.4, 31, 23.2, 4), with: .color(ink.easternAfricaBush))
            context.fill(.easternAfricaMerlons(170.4, 28.6, width: 23.2, count: 7), with: .color(ink.easternAfricaBush))
            context.fill(.box(174.8, 28.4, 14.4, 3), with: .color(ink.easternAfricaBush))
            for left in [170.2, 191.0] {
                context.fill(.polygon([(left, 31), (left + 2.8, 31), (left + 1.4, 24)]), with: .color(ink.leaf))
            }
            context.easternAfricaShade(
                .easternAfricaCurve([
                    (175, 30), (174.6, 24.6), (178, 19.4), (182, 14.4), (186, 19.4), (189.4, 24.6), (189, 30),
                ]),
                ink.leaf, from: 183.6, ink.easternAfricaBush)
            context.fill(.box(181.5, 9.6, 1, 6), with: .color(ink.accent))
            context.disc(CGPoint(x: 182, y: 12.4), 1.2, ink.accent)
        }

        private static func facade(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ span: ClosedRange<Double>, count: Int, _ wall: Color
        ) {
            let width = span.upperBound - span.lowerBound, step = width / Double(count)
            context.fill(.box(span.lowerBound, 79, width, 35), with: .color(wall))
            context.fill(
                .easternAfricaMerlons(span.lowerBound, 76.6, width: width, count: count * 2), with: .color(wall))
            context.fill(.box(span.lowerBound, 80.6, width, 1), with: .color(ink.slope))
            for (top, height) in [(84.0, 11.0), (99.0, 13.0)] {
                for index in 0..<count {
                    let left = span.lowerBound + Double(index) * step + step * 0.14
                    context.fill(.easternAfricaArch(left, top, step * 0.72, height), with: .color(ink.ridge))
                    context.fill(.box(left, top + height - 3.4, step * 0.72, 1), with: .color(wall))
                    context.fill(
                        .box(left + step * 0.28, top + height - 3, step * 0.16, 3), with: .color(wall))
                }
                context.fill(.box(span.lowerBound, top + height + 0.8, width, 1.3), with: .color(ink.haze))
            }
        }

        static let harbour: NativeCountryDrawing = { context, ink in
            context.palm(122, base: 116, height: 38, lean: -4, ink)
            context.fill(.polygon([(106, 122), (113, 113.4), (220, 113.4), (220, 122)]), with: .color(ink.deep))
            for (left, top, width) in [
                (118.0, 115.0, 8.0), (134.0, 115.0, 12.0), (152.0, 115.0, 9.0), (170.0, 115.0, 13.0),
                (192.0, 115.0, 9.0),
                (208.0, 115.0, 12.0),
            ] {
                context.fill(.box(left, top, width, 1.3), with: .color(ink.mid))
            }
            context.water(top: 118, from: 28, ink)
            for (left, base, size) in [(150.0, 122.0, 0.8), (178.0, 125.0, 1.0), (204.0, 122.4, 0.8)] {
                let skiff = context.easternAfricaPlaced(left, base, scale: size)
                skiff.fill(
                    .polygon([(-11, -4.4), (12, -5.6), (7.4, 0), (-8, 0)]), with: .color(ink.pale))
                skiff.fill(.polygon([(-9.4, -4), (10, -5), (8.6, -3.2), (-8.4, -2.6)]), with: .color(ink.ridge))
                skiff.fill(.box(-3, -4.4, 2, 1.8), with: .color(ink.easternAfricaStraw))
            }
            context.ground(ink)
        }

        static func dhow(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var dhow = context.easternAfricaPlaced(36 + 38 * travel, 127 + 0.6 * sin(travel * 15))
            dhow.rotate(by: .degrees(1.4 * sin(travel * 15 + 1)))
            dhow.easternAfricaLine([(17, -6), (20, -40)], 1.5, ink.deep)
            dhow.easternAfricaLine([(20, -39), (3, -8)], 0.8, ink.ridge)
            let sail = Path {
                $0.move(to: CGPoint(x: 38, y: -13))
                $0.addLine(to: CGPoint(x: 9, y: -50))
                $0.addQuadCurve(to: CGPoint(x: 6, y: -13), control: CGPoint(x: 2 - 1.6 * sin(travel * 12), y: -28))
                $0.addQuadCurve(to: CGPoint(x: 38, y: -13), control: CGPoint(x: 22, y: -8))
            }
            dhow.fill(sail, with: .color(ink.pale))
            var panel = dhow
            panel.clip(to: sail)
            panel.fill(.polygon([(9, -50), (18, -38), (16, -6), (0, -6), (0, -40)]), with: .color(ink.stone))
            panel.easternAfricaLine([(2, -31), (24, -31)], 0.8, ink.slope)
            panel.easternAfricaLine([(2, -20), (34, -20)], 0.8, ink.slope)
            dhow.easternAfricaLine([(39, -11.6), (8, -51)], 1.4, ink.deep)
            dhow.fill(
                .easternAfricaCurve([
                    (-1, -11), (6, -7), (18, -5.6), (32, -7), (45, -13), (38, -4), (32, 0), (10, 0), (3, -3),
                ]), with: .color(ink.accent))
            dhow.fill(
                .polygon([(2, -7), (18, -4.4), (40, -7.6), (38, -4.8), (18, -2.4), (3, -4)]), with: .color(ink.roof))
            dhow.fill(.polygon([(8, -1.6), (33.6, -1.6), (32, 0), (10, 0)]), with: .color(ink.deep))
            dhow.fill(.polygon([(-1.4, -9), (1.6, -8), (2.4, 0.4), (-0.6, 0.4)]), with: .color(ink.deep))
            dhow.fill(.polygon([(30, 0.6), (37, -2.6), (43, 0.6)]), with: .color(ink.haze))
            dhow.fill(.box(-12, 0, 12, 1), with: .color(ink.haze))
        }
    }
#endif
