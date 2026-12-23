#if os(iOS)
    import SwiftUI

    enum NativeReunionScene {
        static let volcano: NativeCountryDrawing = { context, ink in
            context.easternAfricaPlume(
                [
                    (156, 42, 3), (158.6, 35, 4.6), (165, 28, 5.8), (174, 22, 7.4), (186, 18, 9), (199, 19, 7.4),
                    (209, 21, 5.4),
                ], ink.stone)
            context.easternAfricaPlume(
                [
                    (155.4, 41, 2.2), (157.6, 34, 3.6), (164, 27, 4.6), (173, 20.6, 6), (185, 16.4, 7.4),
                    (198, 17.4, 5.8), (208.4, 20, 3.8),
                ], ink.haze)
            let shield = Path.easternAfricaCone(30...330, 143...169, top: 47)
            context.fill(shield, with: .color(ink.mid))
            var side = context
            side.clip(to: shield)
            side.fill(
                .polygon([(158, 40), (164, 62), (158, 84), (170, 106), (164, 134), (330, 134), (330, 40)]),
                with: .color(ink.ridge))
            for points in [
                [(136.0, 58.0), (141.0, 56.0), (128.0, 78.0), (108.0, 100.0), (118.0, 80.0)],
                [(110.0, 88.0), (114.0, 86.0), (100.0, 106.0), (76.0, 122.0), (92.0, 104.0)],
                [(176.0, 58.0), (182.0, 64.0), (196.0, 88.0), (182.0, 78.0)],
            ] {
                side.fill(.polygon(points), with: .color(ink.mid.mix(with: ink.deep, by: 0.45)))
            }
            side.fill(.polygon([(140, 44), (172, 44), (168, 51), (156, 54), (146, 51)]), with: .color(ink.deep))
            lava(context, ink)
        }

        private static func lava(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.fill(
                .easternAfricaCurve([
                    (142, 76), (146, 80), (136, 90), (126, 95), (118, 106), (107, 113), (104, 111), (114, 101),
                    (121, 91), (133, 84),
                ]), with: .color(ink.roof))
            context.fill(
                .easternAfricaCurve([
                    (150, 48), (162, 48), (160, 58), (162, 70), (154, 82), (155, 93), (145, 105), (143, 118),
                    (138, 128),
                    (122, 128), (128, 114), (135, 104), (143, 93), (142, 82), (151, 69), (150, 58),
                ]), with: .color(ink.accent))
            context.fill(
                .easternAfricaCurve([
                    (154, 50), (158, 50), (156.6, 60), (157.6, 69), (149, 82), (149, 94), (140, 105), (135, 116),
                    (131, 124),
                    (129, 122), (133, 111), (140, 100), (146, 92), (146, 82), (154, 69), (153, 59),
                ]), with: .color(ink.easternAfricaStraw))
            for (left, top, half) in [(150.6, 38.0, 2.4), (156.4, 30.0, 3.4), (162.0, 36.0, 2.6)] {
                context.fill(
                    .easternAfricaCurve([
                        (left - half, 50), (left - half * 0.6, 43), (left + 0.4, top), (left + half * 0.8, 43),
                        (left + half, 50),
                    ]),
                    with: .color(ink.accent))
            }
            context.fill(
                .easternAfricaCurve([(154.6, 50), (155.4, 43), (156.6, 37), (158, 43), (158.6, 50)]),
                with: .color(ink.easternAfricaStraw))
        }

        static let house: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([(128, 136), (144, 116), (166, 106), (196, 101), (234, 97), (234, 136)]),
                with: .color(ink.easternAfricaBush))
            context.palm(213, base: 128, height: 72, lean: 1, ink)
            context.easternAfricaCrown([(160, 108, 6), (211, 104, 7)], ink)
            context.easternAfricaShade(.box(164, 100, 44, 24), ink.pale, from: 193, ink.stone)
            context.fill(.polygon([(172, 87), (178, 79), (194, 79), (200, 87)]), with: .color(ink.roof))
            context.fill(
                .polygon([(157, 101), (168, 86), (204, 86), (215, 101)]), with: .color(ink.roof))
            context.fill(
                .polygon([(192, 86), (204, 86), (215, 101), (198, 101)]),
                with: .color(ink.roof.mix(with: ink.deep, by: 0.24)))
            for (foot, head) in [(163.0, 171.0), (170.0, 175.0), (202.0, 198.0), (208.6, 201.4)] {
                context.easternAfricaLine([(foot, 100), (head, 87.4)], 0.8, ink.easternAfricaClay)
            }
            context.fill(.polygon([(175, 94), (186, 79), (197, 94)]), with: .color(ink.accent))
            context.fill(.polygon([(178.6, 93), (186, 83), (193.4, 93)]), with: .color(ink.pale))
            context.disc(CGPoint(x: 186, y: 89.6), 1.9, ink.deep)
            for left in [166.6, 195.4] {
                context.fill(.box(left, 107, 9.6, 11), with: .color(ink.leaf))
                context.fill(.box(left + 3, 107.6, 3.6, 10), with: .color(ink.deep))
                for slat in 0..<3 {
                    let top = 109 + Double(slat) * 3
                    context.fill(.box(left + 0.5, top, 2, 0.9), with: .color(ink.easternAfricaBush))
                    context.fill(.box(left + 7.1, top, 2, 0.9), with: .color(ink.easternAfricaBush))
                }
            }
            veranda(context, ink)
        }

        private static func veranda(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.fill(.easternAfricaArch(181, 105.4, 10, 18.6), with: .color(ink.leaf))
            context.fill(.easternAfricaArch(183, 107.4, 6, 16.6), with: .color(ink.deep))
            for left in [159.6, 178.0, 192.4, 210.6] { context.fill(.box(left, 101, 1.6, 23), with: .color(ink.pale)) }
            for tooth in 0..<14 {
                let left = 158 + Double(tooth) * 4
                context.fill(
                    .polygon([(left, 100.4), (left + 4, 100.4), (left + 4, 102), (left + 2, 105), (left, 102)]),
                    with: .color(ink.haze))
            }
            for span in [160.0..<179.0, 193.0..<211.6] {
                context.fill(
                    .box(span.lowerBound, 117.4, span.upperBound - span.lowerBound, 1.3), with: .color(ink.pale))
                for post in stride(from: span.lowerBound + 2.4, to: span.upperBound, by: 3) {
                    context.fill(.box(post, 118, 1, 6), with: .color(ink.pale))
                }
            }
            context.fill(.box(156, 123, 60, 3), with: .color(ink.stone))
            context.fill(.box(179, 125, 14, 3), with: .color(ink.haze))
        }

        static let coast: NativeCountryDrawing = { context, ink in
            var sea = context
            sea.clip(to: .box(0, 0, 150, 132))
            sea.water(top: 119, from: 28, ink)
            context.fill(
                .polygon([
                    (108, 132), (113, 125), (120, 122), (127, 118), (135, 121), (145, 119), (154, 126), (220, 126),
                    (220, 132),
                ]), with: .color(ink.deep))
            context.fill(.polygon([(120, 122), (127, 118), (130, 124), (122, 127)]), with: .color(ink.ridge))
            context.fill(.polygon([(137, 121), (145, 119), (149, 125), (139, 127)]), with: .color(ink.ridge))
            context.easternAfricaCloud(90, 121, width: 30, ink.haze)
            context.easternAfricaCrown([(156, 126, 5), (164, 128, 4), (208, 127, 5), (216, 125, 6)], ink)
            for (left, top) in [
                (154.0, 123.4), (158.6, 126.0), (164.0, 126.0), (207.0, 124.6), (214.0, 122.0), (218.0, 125.6),
            ] {
                context.disc(CGPoint(x: left, y: top), 1.2, ink.accent)
            }
            context.ground(ink)
        }

        static func tropicbird(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var bird = context.easternAfricaPlaced(73 + 35 * travel, 94 - 54 * travel, scale: 1.16)
            bird.rotate(by: .degrees(-12))
            let beat = 0.32 + 0.68 * cos(travel * 31.4), sway = sin(travel * 15)
            for (drop, far) in [(5.0 + sway, -37.0), (1.6 + sway * 1.6, -40.0)] {
                bird.stroke(
                    Path {
                        $0.move(to: CGPoint(x: -8, y: 0))
                        $0.addQuadCurve(to: CGPoint(x: far, y: drop), control: CGPoint(x: -22, y: -2))
                    }, with: .color(ink.slope), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
            }
            wing(bird.easternAfricaPlaced(2.6, 0), ink, beat * 0.86, near: false)
            bird.fill(
                .easternAfricaCurve([
                    (-11, 0.4), (-5, -2.8), (3, -3.6), (9, -4), (13, -2.4), (13.4, -0.4), (9, 1.6), (2, 3), (-5, 2.4),
                ]), with: .color(ink.pale))
            bird.fill(.easternAfricaCurve([(-9, 0.8), (0, 1), (9, 0.6), (4, 2.8), (-4, 2.6)]), with: .color(ink.stone))
            wing(bird, ink, beat, near: true)
            bird.fill(.polygon([(12.6, -3), (19, -0.4), (12.8, 0.2)]), with: .color(ink.accent))
            bird.fill(.polygon([(7.4, -3), (11.6, -2.6), (11.6, -1.4), (8, -1.6)]), with: .color(ink.deep))
        }

        private static func wing(_ context: GraphicsContext, _ ink: NativeCountryInk, _ beat: Double, near: Bool) {
            func spot(_ left: Double, _ rise: Double) -> (Double, Double) { (left, -1.4 - rise * beat) }
            context.fill(
                .easternAfricaCurve([
                    (5, -1), spot(6.6, 6), spot(3, 13), spot(-8, 22), spot(-5, 13.6), spot(-4, 6), (-5, -0.6),
                ]), with: .color(near ? ink.pale : ink.stone))
            context.fill(
                .polygon([spot(4, 12), spot(-8, 22), spot(-6, 16.6), spot(1, 11)]), with: .color(ink.deep))
            guard near else { return }
            context.fill(
                .polygon([spot(3.6, 3), spot(-3.6, 10), spot(-3.8, 6.6), spot(0.4, 1.8)]), with: .color(ink.deep))
        }
    }
#endif
