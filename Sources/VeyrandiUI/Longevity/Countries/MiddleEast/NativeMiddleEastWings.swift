#if os(iOS)
    import SwiftUI

    struct NativeMiddleEastWing {
        let root: SIMD2<Double>
        let span: Double
        let sweep: Double
        let beat: Double

        static func beat(_ travel: Double, count: Double) -> Double {
            .pi * 0.44 - (1 - travel) * 2 * .pi * count
        }

        static func glide(_ travel: Double) -> Double { 1 - pow(1 - travel, 2.6) }

        func spot(_ along: Double, _ chord: Double) -> (Double, Double) {
            let inner = 0.24 + sin(beat) * 0.86, outer = 0.24 + sin(beat - 0.62) * 0.94
            let lift = span * (min(along, 0.46) * inner + max(along - 0.46, 0) * outer)
            let level = 1 - min(abs(inner), 1)
            return (root.x + chord - (sweep + span * 0.5 * level) * along * along, root.y - lift + chord * 0.42 * level)
        }

        func shape(_ points: [(Double, Double)]) -> Path {
            .middleEastSmooth(points.map { spot($0.0, $0.1) })
        }

        func feathers(from start: Double, count: Int, chord: Double, length: Double) -> Path {
            Path { path in
                for index in 0..<count {
                    let step = (1 - start) / Double(count), along = start + step * Double(index)
                    let taper = 1 - 0.35 * Double(index) / Double(count)
                    path.addPath(
                        .polygon([
                            spot(along, chord), spot(along + step * 0.96, chord - 0.4),
                            spot(along + step * 1.5, chord - length * taper),
                            spot(along + step * 0.5, chord - length * taper),
                        ]))
                }
            }
        }
    }

    enum NativeMiddleEastFlyers {
        static func crane(_ context: GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let beat = NativeMiddleEastWing.beat(travel, count: 7.5)
            let far = NativeMiddleEastWing(root: [17.4, -9.6], span: 21, sweep: 5, beat: beat - 0.12)
            let near = NativeMiddleEastWing(root: [14, -9], span: 23, sweep: 7, beat: beat)
            context.fill(far.feathers(from: 0.3, count: 6, chord: 1, length: 8), with: .color(ink.deep))
            context.fill(
                far.shape([(0, 4), (0.5, 4.4), (1, 1.4), (0.94, -1), (0.5, -3), (0, -4)]), with: .color(ink.slope))
            context.middleEastLine(ink.deep, 1.1, [(4, -6.4), (-6, -5), (-14, -5.6)])
            context.middleEastLine(ink.deep, 1.1, [(4, -5.8), (-5, -3.8), (-13, -4)])
            context.middleEastPaint([
                (ink.deep, [(-13, -6.4), (-17.4, -6), (-13, -4.8)]),
                (ink.deep, [(-12, -4.8), (-16.4, -3.4), (-12.4, -3.2)]),
            ])
            context.middleEastMold([
                (ink.deep, [(6, -9), (1, -9.4), (-3.4, -7.2), (0, -5.4), (6, -5)]),
                (
                    ink.pale,
                    [(2.6, -7.4), (8, -10.4), (15, -10.8), (21, -9.2), (23, -7), (18, -4.4), (10, -4), (5, -5)]
                ),
                (ink.stone, [(6, -5.6), (12, -5.2), (20, -6), (16, -4.2), (10, -4)]),
                (
                    ink.deep,
                    [
                        (20.4, -9.4), (26, -10.6), (32, -10.4), (36, -12), (38.4, -11.2), (37.4, -9.4), (32, -8.4),
                        (26, -8), (21, -6.6),
                    ]
                ),
                (ink.stone, [(38, -11.4), (43.4, -9.8), (38, -9.6)]),
                (ink.roof, [(35.6, -12), (37.6, -12.2), (38, -11), (36, -10.8)]),
            ])
            context.disc(CGPoint(x: 37, y: -10.4), 0.5, ink.pale)
            context.fill(near.feathers(from: 0.34, count: 7, chord: 0, length: 10), with: .color(ink.deep))
            context.fill(
                near.shape([(0, 5), (0.5, 5), (1, 1), (0.96, -1.4), (0.5, -4.4), (0, -5)]), with: .color(ink.pale))
            context.fill(
                near.shape([(0.04, 1), (0.5, 1), (0.9, -0.6), (0.5, -3.8), (0.04, -4.2)]), with: .color(ink.stone))
        }

        static func flamingo(_ context: GraphicsContext, _ ink: NativeCountryInk, _ beat: Double) {
            let rose = ink.middleEastClay.light, coral = ink.roof
            let far = NativeMiddleEastWing(root: [17, -7.4], span: 20, sweep: 4, beat: beat - 0.12)
            let near = NativeMiddleEastWing(root: [14, -7], span: 22, sweep: 6, beat: beat)
            context.fill(far.feathers(from: 0.3, count: 5, chord: 1, length: 8), with: .color(ink.deep))
            context.fill(far.shape([(0, 3.6), (0.5, 4), (1, 1), (0.5, -2.6), (0, -3)]), with: .color(coral))
            context.middleEastLine(coral, 1.3, [(5, -5.4), (-8, -4.4), (-20, -4)])
            context.middleEastPaint([(coral, [(-19, -4.8), (-24, -3.6), (-19, -3)])])
            context.middleEastLine(rose, 2.4, [(19, -7.4), (28, -9), (37, -8.8), (43, -9.8)])
            context.middleEastMold([
                (rose, [(1.6, -6), (7, -8.6), (14, -9.2), (21, -8), (23, -6.4), (17, -3.4), (9, -3), (4, -4)]),
                (rose, [(41, -11), (44.4, -11.8), (47, -10.2), (46, -8.4), (42.4, -8.2)]),
                (ink.pale, [(45.4, -10.6), (49, -9), (49.4, -6.8), (46, -8.2)]),
                (ink.deep, [(48, -9), (50, -7.4), (49.4, -5), (47.8, -6.8)]),
            ])
            context.disc(CGPoint(x: 44.6, y: -10.2), 0.6, ink.deep)
            context.fill(near.feathers(from: 0.32, count: 6, chord: 0, length: 9.4), with: .color(ink.deep))
            context.fill(
                near.shape([(0, 4.4), (0.5, 4.6), (1, 1), (0.96, -1), (0.5, -3.6), (0, -4)]), with: .color(coral))
            context.fill(near.shape([(0.04, 3.4), (0.4, 3.6), (0.7, 2), (0.4, 0.4), (0.04, 0)]), with: .color(rose))
        }

        static func gull(_ context: GraphicsContext, _ ink: NativeCountryInk, _ beat: Double) {
            let far = NativeMiddleEastWing(root: [15, -4.6], span: 19, sweep: 6, beat: beat - 0.12)
            let near = NativeMiddleEastWing(root: [12.6, -4.4], span: 21, sweep: 8, beat: beat)
            context.fill(far.shape([(0, 3), (0.5, 3.6), (1, -0.4), (0.5, -2), (0, -3)]), with: .color(ink.mid))
            context.middleEastMold([
                (
                    ink.haze,
                    [
                        (-3, -4.4), (3, -5.4), (10, -7), (18, -7.4), (22, -8.4), (25, -6.8), (24, -4), (17, -1.6),
                        (9, -1.6), (3, -3),
                    ]
                ),
                (ink.stone, [(1, -3.6), (9, -3.4), (17, -3.4), (22, -4.4), (17, -1.6), (9, -1.6)]),
                (ink.accent, [(24.4, -7), (28.6, -5.4), (24.4, -5)]),
            ])
            context.disc(CGPoint(x: 23, y: -6.6), 0.7, ink.deep)
            let blade = near.shape([(0, 3.6), (0.5, 4.2), (1, -0.6), (0.5, -2.8), (0, -3.6)])
            context.middleEastInside(blade, ink.slope) { inner in
                inner.fill(
                    .polygon([near.spot(0.78, 9), near.spot(1.1, 9), near.spot(1.1, -9), near.spot(0.78, -9)]),
                    with: .color(ink.deep))
            }
        }

        static func hoopoe(_ context: GraphicsContext, _ ink: NativeCountryInk, _ beat: Double) {
            let buff = ink.accent.mix(with: ink.pale, by: 0.36)
            let far = NativeMiddleEastWing(root: [15, -7], span: 15, sweep: 2, beat: beat - 0.14)
            let near = NativeMiddleEastWing(root: [12.6, -6.6], span: 17, sweep: 3, beat: beat)
            context.fill(
                far.shape([(0, 4), (0.5, 5.4), (0.96, 3), (0.96, -4), (0.5, -6), (0, -4)]), with: .color(ink.ridge))
            context.middleEastPaint([
                (ink.deep, [(3, -6.6), (-9.4, -7), (-10, -1.8), (3.4, -3.6)]),
                (ink.pale, [(-3.4, -6.8), (-6, -6.9), (-6.4, -2.4), (-3.4, -2.8)]),
            ])
            crest(context, ink, buff)
            context.middleEastMold([
                (buff, [(1.6, -5.4), (7, -8), (14, -8.4), (20, -9.6), (24, -8), (23, -4), (16, -1.6), (8, -2)]),
                (ink.pale, [(2, -4.6), (8, -3.4), (15, -2.8), (12, -1.4), (6, -2)]),
                (buff, [(20, -9), (22.4, -12), (26, -12.2), (28.4, -10), (27.4, -7.4), (23, -6)]),
                (ink.deep, [(27.4, -10.6), (33, -9.6), (39, -6.4), (33, -8), (27.4, -8.6)]),
            ])
            context.disc(CGPoint(x: 25.6, y: -10), 0.75, ink.deep)
            context.middleEastInside(
                near.shape([(0, 5), (0.5, 6.6), (0.98, 4), (1, -4.4), (0.5, -7), (0, -5)]), ink.deep
            ) { inner in
                for part in [0.34, 0.54, 0.74, 0.92] {
                    inner.fill(
                        .polygon([
                            near.spot(part, 8), near.spot(part + 0.08, 8), near.spot(part + 0.08, -9),
                            near.spot(part, -9),
                        ]), with: .color(ink.pale))
                }
                inner.fill(
                    .polygon([near.spot(-0.1, 8), near.spot(0.18, 8), near.spot(0.18, -9), near.spot(-0.1, -9)]),
                    with: .color(buff))
            }
        }

        static func sunbird(_ context: GraphicsContext, _ ink: NativeCountryInk, _ beat: Double) {
            let gloss = ink.mid.mix(with: ink.leaf, by: 0.4), dark = ink.deep
            let far = NativeMiddleEastWing(root: [12, -5.4], span: 12, sweep: 5, beat: beat - 0.14)
            let near = NativeMiddleEastWing(root: [10, -5], span: 13.6, sweep: 6, beat: beat)
            context.fill(far.shape([(0, 3), (0.5, 3.6), (1, -0.6), (0.5, -3), (0, -3)]), with: .color(ink.ridge))
            context.middleEastPaint([
                (dark, [(2.6, -5.8), (-5.4, -6), (-6.4, -2.8), (3, -2.6)]),
                (gloss, [(1.6, -5), (-3.6, -5), (-4, -3.8), (1.6, -3.4)]),
            ])
            context.middleEastMold([
                (dark, [(1.4, -5), (5, -7.2), (10, -7.6), (14, -8.6), (17, -7.6), (16.4, -4), (12, -1), (6, -1.2)]),
                (gloss, [(3, -5), (7, -6.6), (12, -6.8), (15.4, -6), (13, -3.8), (7, -3.4)]),
                (dark, [(13.6, -7), (15, -11), (18.4, -12), (21, -10.2), (20.4, -7.4), (17, -5)]),
                (gloss, [(15.4, -9.4), (17.4, -11), (20, -10), (18.6, -8), (16, -7.4)]),
                (ink.accent, [(13.6, -4.6), (16, -4.6), (15.6, -2.4), (13.2, -2)]),
                (dark, [(20.2, -10.6), (25.4, -9.4), (29.6, -5.4), (25, -7.8), (20.4, -8.6)]),
            ])
            context.disc(CGPoint(x: 18.6, y: -9.6), 0.75, ink.pale)
            context.fill(
                near.shape([(0, 3.4), (0.5, 4.2), (1, -0.6), (0.5, -3.8), (0, -3.6)]), with: .color(ink.ridge))
            context.fill(near.shape([(0.04, 3), (0.4, 3.4), (0.6, 1.6), (0.4, 0.4), (0.04, 0.2)]), with: .color(gloss))
        }

        static func swallow(_ context: GraphicsContext, _ ink: NativeCountryInk, _ beat: Double) {
            let back = ink.deep.mix(with: ink.mid, by: 0.3)
            let far = NativeMiddleEastWing(root: [13, -4], span: 17, sweep: 11, beat: beat - 0.14)
            let near = NativeMiddleEastWing(root: [11, -3.6], span: 19, sweep: 13, beat: beat)
            context.fill(far.shape([(0, 2.6), (0.5, 2.6), (1, -2), (0.5, -2), (0, -3)]), with: .color(ink.mid))
            context.middleEastPaint([
                (back, [(3, -4.6), (-4, -5.4), (-12, -7.4), (-5, -3.6), (0, -3)]),
                (back, [(3, -3.4), (-4, -2.6), (-11, 0), (-3.6, -1.4), (3, -2)]),
            ])
            context.middleEastMold([
                (back, [(1, -3.6), (6, -5.8), (12, -6.2), (17, -6.6), (20, -4.8), (17, -2.6), (10, -2.4)]),
                (ink.haze, [(3, -3), (10, -3), (17, -3.6), (14, -1), (8, -0.8)]),
                (ink.roof, [(16, -4.4), (19.4, -4.4), (18.6, -2.6), (15.6, -1.8)]),
                (ink.deep, [(19.4, -5.4), (22, -4.4), (19.4, -4)]),
            ])
            context.disc(CGPoint(x: 18, y: -5.4), 0.6, ink.pale)
            context.fill(near.shape([(0, 3), (0.5, 3), (1, -2), (0.5, -2.4), (0, -3.4)]), with: .color(back))
        }

        private static func crest(_ context: GraphicsContext, _ ink: NativeCountryInk, _ buff: Color) {
            for (tip, side) in [
                (SIMD2(13.0, -16.0), 0.0), (SIMD2(15.2, -19.4), 0.8), (SIMD2(18.8, -21.4), 1.6),
                (SIMD2(22.6, -21.6), 2.4),
            ] {
                let root = SIMD2(22 + side, -10.6 - side * 0.4), run = tip - root, across = SIMD2(-run.y, run.x) * 0.14
                let middle = root + run * 0.7
                context.middleEastPaint([
                    (
                        buff,
                        [
                            (root.x, root.y), (middle.x + across.x, middle.y + across.y), (tip.x, tip.y),
                            (middle.x - across.x, middle.y - across.y),
                        ]
                    ),
                    (
                        ink.deep,
                        [
                            (middle.x + across.x, middle.y + across.y), (tip.x, tip.y),
                            (middle.x - across.x, middle.y - across.y),
                        ]
                    ),
                ])
            }
        }
    }
#endif
