#if os(iOS)
    import SwiftUI

    enum NativeSeychellesScene {
        static let lagoon: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 86, y: 62), radius: 14, ink)
            context.fill(
                .easternAfricaCurve([
                    (44, 116), (62, 104), (78, 95), (92, 93), (104, 99), (126, 104), (150, 116), (100, 122),
                ]),
                with: .color(ink.slope))
            context.fill(
                .easternAfricaCurve([(84, 116), (100, 105), (114, 99), (128, 103), (150, 112), (150, 120), (110, 122)]),
                with: .color(ink.mid))
            context.easternAfricaMist(64, 102, width: 30, ink.haze)
            context.water(top: 108, from: 24, ink)
            context.fill(.box(60, 110, 70, 1), with: .color(ink.haze))
        }

        static let boulders: NativeCountryDrawing = { context, ink in
            for (center, height, lean) in [(186.0, 94.0, -36.0), (198.0, 86.0, 14.0), (166.0, 60.0, -22.0)] {
                context.palm(center, base: 112, height: height, lean: lean, ink)
            }
            context.easternAfricaCrown(
                [
                    (148, 90, 9), (160, 82, 11), (172, 88, 9), (163, 101, 10), (174, 104, 8), (216, 72, 10),
                    (206, 66, 8),
                ],
                ink)
            rock(
                context, ink,
                [
                    (158, 134), (162, 108), (166, 88), (174, 74), (186, 69), (196, 64), (210, 66), (222, 76), (232, 92),
                    (234, 134),
                ], flutes: [172, 184, 197, 210])
            rock(
                context, ink,
                [
                    (118, 134), (118, 114), (121, 102), (127, 95), (134, 94), (140, 93), (147, 88), (156, 92),
                    (163, 104), (170, 119), (172, 134),
                ],
                flutes: [130, 141, 154])
            rock(
                context, ink, [(98, 134), (99, 119), (104, 111), (112, 108), (121, 112), (127, 121), (129, 134)],
                flutes: [108, 118])
        }

        private static func rock(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ outline: [(Double, Double)], flutes: [Double]
        ) {
            let shape = Path.easternAfricaCurve(outline)
            let left = outline[0].0, right = outline[outline.count - 1].0, crest = outline.map(\.1).min() ?? 0
            let lit = ink.stone.mix(with: ink.easternAfricaClay, by: 0.5)
            let dim = ink.mid.mix(with: ink.roof, by: 0.42), groove = ink.ridge.mix(with: ink.roof, by: 0.4)
            context.fill(shape, with: .color(lit))
            var face = context
            face.clip(to: shape)
            let shade = left + (right - left) * 0.64
            face.fill(
                .easternAfricaCurve([
                    (shade, crest - 12), (shade + 5, crest + 14), (shade - 2, crest + 34), (shade + 3, 142),
                    (right + 24, 142), (right + 24, crest - 12),
                ]), with: .color(dim))
            for (index, flute) in flutes.enumerated() {
                let start = crest + [6.0, 16.0, 9.0, 20.0][index % 4]
                let lean = (flute - (left + right) / 2) * 0.14, girth = index.isMultiple(of: 2) ? 3.4 : 2.4
                face.fill(
                    .easternAfricaCurve([
                        (flute - lean, start), (flute + girth * 0.7, start + 12), (flute + lean + girth, 134),
                        (flute + lean - girth * 0.4, 134), (flute - girth * 0.4, start + 14),
                    ]), with: .color(flute < shade ? dim : groove))
                face.fill(
                    .easternAfricaCurve([
                        (flute + 2 - lean, start + 6), (flute + girth + 1.4, start + 16),
                        (flute + lean + girth + 1.6, 134),
                        (flute + lean + girth, 134), (flute + girth * 0.8, start + 18),
                    ]), with: .color(flute < shade ? lit.mix(with: ink.pale, by: 0.4) : dim.mix(with: lit, by: 0.4)))
            }
            face.fill(.box(left - 4, 121, right - left + 8, 14), with: .color(groove.opacity(0.4)))
        }

        static let beach: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([
                    (32, 140), (64, 125.6), (100, 121.6), (150, 122.6), (234, 119), (234, 140), (130, 144),
                ]),
                with: .color(ink.easternAfricaStraw))
            context.fill(
                .polygon([(48, 129), (72, 122.6), (96, 120), (96, 121.4), (74, 124.4), (54, 129)]),
                with: .color(ink.pale))
            for (center, base, height) in [(186.0, 126.0, 7.0), (213.0, 128.0, 13.0), (205.0, 128.0, 9.0)] {
                context.easternAfricaGrass(center, base: base, height: height, ink.leaf)
            }
            for (left, top, width) in [(138.0, 126.0, 6.0), (166.0, 125.6, 5.0), (116.0, 127.0, 4.0)] {
                context.fill(
                    .easternAfricaDome(left, base: top, width: width, height: width * 0.5), with: .color(ink.stone))
            }
            context.ground(ink)
        }

        static func tortoise(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let tortoise = context.easternAfricaPlaced(48 + 48 * travel, 129.2, scale: 1.18),
                distance = 48 * travel / 1.18 + 1
            let walk = NativeEasternAfricaWalk(
                hind: CGPoint(x: 6, y: -10), fore: CGPoint(x: 26, y: -10), width: 7, ankle: 6, reach: 3, lift: 1.4,
                hock: 0.4, toe: 0.8)
            let skin = ink.ridge, dark = ink.ridge.mix(with: ink.deep, by: 0.6)
            let shell = ink.roof.mix(with: ink.deep, by: 0.5), nod = 0.8 * sin(distance * 0.63)
            tortoise.easternAfricaPair(walk, distance, near: false, dark, ink.deep)
            tortoise.fill(.polygon([(-4, -5), (2, -9), (3, -5)]), with: .color(skin))
            tortoise.fill(
                .easternAfricaCurve([
                    (25, -9), (30.6, -13), (33.4, -19 + nod), (36.6, -24 + nod), (41.6, -24.6 + nod),
                    (44.4, -21.6 + nod),
                    (43, -19 + nod), (39.4, -18.4 + nod), (37, -12), (32, -6.4), (26, -5.4),
                ]), with: .color(skin))
            tortoise.easternAfricaPair(walk, distance, near: true, skin, dark)
            let dome = Path.easternAfricaCurve([
                (-1.4, -6.4), (-0.6, -13), (4, -20), (11, -24.4), (19, -24.4), (26, -20), (31, -13), (33.6, -7),
                (16, -5),
            ])
            tortoise.fill(dome, with: .color(shell))
            scutes(tortoise, ink, dome)
            tortoise.fill(
                .easternAfricaCurve([(-2.4, -6.6), (4, -8.4), (16, -8.6), (28, -8.6), (35, -7), (28, -4.6), (4, -4.6)]),
                with: .color(ink.easternAfricaClay))
            for left in [4.0, 11.0, 18.0, 25.0] { tortoise.fill(.box(left, -8.4, 0.9, 3.6), with: .color(shell)) }
            for fold in [0.0, 2.4] {
                tortoise.easternAfricaLine([(33 + fold, -11 - fold), (36 + fold * 0.6, -10 - fold * 1.6)], 0.8, dark)
            }
            tortoise.disc(CGPoint(x: 40.4, y: -22 + nod), 1.1, ink.pale)
            tortoise.disc(CGPoint(x: 40.6, y: -22 + nod), 0.6, ink.deep)
            tortoise.easternAfricaLine([(41, -19.8 + nod), (43.8, -20.4 + nod)], 0.7, dark)
        }

        private static func scutes(_ context: GraphicsContext, _ ink: NativeCountryInk, _ dome: Path) {
            var plates = context
            plates.clip(to: dome)
            var outer = Path(), inner = Path()
            for (center, middle, half) in [
                (6.4, -20.0, 4.0), (15.2, -22.6, 4.4), (24.0, -20.0, 4.0), (2.2, -11.8, 3.6), (10.8, -13.0, 4.2),
                (20.0, -13.0, 4.2), (28.6, -11.8, 3.6),
            ] {
                for (scale, isOuter) in [(1.0, true), (0.5, false)] {
                    let wide = half * scale, tall = 3.8 * scale
                    let plate = Path.polygon([
                        (center - wide * 0.62, middle - tall), (center + wide * 0.62, middle - tall),
                        (center + wide, middle),
                        (center + wide * 0.62, middle + tall), (center - wide * 0.62, middle + tall),
                        (center - wide, middle),
                    ])
                    if isOuter { outer.addPath(plate) } else { inner.addPath(plate) }
                }
            }
            plates.fill(outer, with: .color(ink.roof))
            plates.fill(inner, with: .color(ink.easternAfricaClay))
        }
    }
#endif
