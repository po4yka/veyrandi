#if os(iOS)
    import SwiftUI

    enum NativeNewZealandScene {
        static let peak: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.stone, [48, 118], [64, 100, 78, 88], [90, 78], [98, 82], [112, 66], [124, 76], [140, 60],
                [190, 58], [204, 44],
                [222, 34], [222, 118])
            context.oceania(
                ink.slope, [82, 108], [96, 90], [107, 72], [116, 58], [124, 50], [131, 36], [138, 28], [144, 17],
                [149, 20],
                [155, 9], [161, 16], [166, 30], [174, 40], [181, 56], [192, 72], [204, 90], [216, 108])
            context.oceania(
                ink.mid, [155, 9], [161, 16], [166, 30], [174, 40], [181, 56], [192, 72], [204, 90], [216, 108],
                [160, 108],
                [166, 84], [156, 62], [163, 44], [153, 28])
            context.oceania(
                ink.mid, [144, 17], [149, 20], [146, 34], [140, 46], [144, 64], [132, 78], [134, 56], [140, 38])
            context.oceania(
                ink.mid, [124, 50], [126, 64], [116, 80], [120, 94], [104, 104], [110, 82], [118, 66])
            for shape in [
                [[155.0, 9], [153, 24], [148, 33], [150, 20]], [[144, 17], [143, 27], [137, 36], [139, 27]],
                [[159, 26], [163, 33], [160, 42], [158, 34]], [[131, 37], [131, 45], [126, 53], [127, 45]],
                [[168, 34], [172, 42], [173, 51], [169, 44]], [[151, 30], [153, 38], [150, 47], [149, 39]],
            ] {
                context.fill(.oceania(shape), with: .color(ink.pale))
            }
            for shape in [
                [[166.0, 38], [171, 52], [178, 66], [172, 60]], [[156, 52], [161, 66], [160, 80], [155, 66]],
                [[176, 62], [186, 78], [194, 90], [184, 82]],
            ] {
                context.fill(.oceania(shape), with: .color(ink.ridge))
            }
        }

        static let fiord: NativeCountryDrawing = { context, ink in
            wood(context, ink)
            context.oceaniaThicket(78...206, base: 108, height: 10, ink)
            context.oceania(
                ink.oceaniaForest, [180, 110], [186, 88], [192, 74], [194, 58], [202, 44], [206, 32], [214, 24],
                [222, 18], [222, 110])
            context.oceania(
                ink.leaf, [180, 110], [186, 88], [192, 74], [194, 58], [202, 44], [204, 62], [198, 84], [200, 110])
            context.oceania(
                ink.ridge, [206, 46], [214, 42], [216, 62], [212, 84], [215, 110], [203, 110], [205, 80], [202, 62])
            context.oceania(
                ink.pale, [208, 44], [212, 43], [212.6, 62], [211, 80], [213, 106], [205.4, 106], [207, 80], [206, 62])
            context.oceania(ink.haze, [210, 60], [211, 78], [211.6, 106], [208, 106], [209, 80])
            context.fill(.oceaniaMound(198...220, base: 109, height: 6, phase: 1), with: .color(ink.pale))
            context.oceania(ink.mid, [14, 132], [40, 107, 80, 106], [222, 107], [222, 132])
            context.oceania(
                ink.ridge, [104, 107], [188, 107], [180, 110.6], [184, 112], [168, 115.4], [172, 117], [156, 123.6],
                [146, 119.4],
                [150, 118], [134, 114.6], [138, 113], [118, 109.6])
            context.oceaniaWaves(
                ink.pale, [40, 116, 14], [66, 111, 15], [120, 113, 17], [152, 111.4, 16], [92, 118, 15],
                [160, 119, 17],
                [54, 123, 14])
        }

        private static func wood(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.oceania(
                ink.leaf, [62, 116], [84, 100, 98, 90], [103, 86, 108, 91], [113, 82, 120, 80], [125, 82, 128, 89],
                [133, 78, 140, 75],
                [146, 78, 149, 88], [154, 78, 160, 77], [166, 80, 169, 89], [175, 80, 181, 80], [192, 90, 206, 98],
                [206, 116])
            for (top, level, foot) in [
                (120.0, 80.0, 129.0), (140.0, 75.0, 151.0), (160.0, 77.0, 171.0), (181.0, 80.0, 192.0),
                (100.0, 89.0, 106.0),
            ] {
                context.oceania(
                    ink.oceaniaForest, [top, level], [top + 5, level + 3, foot - 2, level + 12], [foot + 4, 108],
                    [top + 4, 108],
                    [top + 6, level + 16, top, level])
            }
            for (left, top) in [
                (112.0, 92.0), (134.0, 88.0), (155.0, 91.0), (176.0, 93.0), (94.0, 99.0), (144.0, 98.0),
            ] {
                context.fill(
                    .oceaniaCrown(CGPoint(x: left, y: top), CGSize(width: 8, height: 4), lobes: 6),
                    with: .color(ink.oceaniaMeadow))
            }
        }

        static let bank: NativeCountryDrawing = { context, ink in
            context.oceania(ink.oceaniaPandan, [70, 132], [104, 122, 140, 121.6], [186, 119, 222, 114], [222, 132])
            context.oceania(ink.leaf, [92, 132], [130, 123.4, 170, 123], [200, 121, 222, 117], [222, 132])
            for (left, wide, tall) in [(112.0, 10.0, 6.0), (122.0, 7.0, 4.0), (166.0, 9.0, 5.0)] {
                context.oceaniaRock(CGPoint(x: left, y: 126), CGSize(width: wide, height: tall), ink)
            }
            cabbage(context, ink, CGPoint(x: 196, y: 126), 46)
            cabbage(context, ink, CGPoint(x: 212, y: 125), 33)
            for (left, tall) in [(140.0, 19.0), (182.0, 22.0), (218.0, 18.0)] {
                context.oceaniaBlades(CGPoint(x: left, y: 129), height: tall, spread: 11, count: 11, ink.oceaniaForest)
                context.oceaniaBlades(
                    CGPoint(x: left + 1, y: 129), height: tall * 0.7, spread: 8, count: 7, ink.oceaniaMeadow)
                for (lean, climb) in [(-4.0, 1.24), (3.6, 1.36)] {
                    context.oceaniaLine(
                        ink.oceaniaHusk, 1, [left, 128],
                        [left + lean * 0.4, 128 - tall * 0.8, left + lean, 128 - tall * climb])
                    for bud in 0..<3 {
                        let top = 128 - tall * climb + Double(bud) * 2.6
                        context.oceania(
                            ink.roof, [left + lean, top + 1], [left + lean + 2.8, top - 1.6],
                            [left + lean + 1.6, top + 1.8])
                    }
                }
            }
            context.oceaniaThicket(150...224, base: 131, height: 5, ink)
            context.ground(ink)
        }

        private static func cabbage(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ tall: Double
        ) {
            let fork = foot.y - tall * 0.56
            context.oceaniaLine(ink.oceaniaHusk, 2.2, [foot.x, foot.y], [foot.x + 0.6, fork])
            for (across, climb) in [(-7.0, 0.84), (7.4, 0.9), (0.4, 1.04)] {
                let crown = CGPoint(x: foot.x + across, y: foot.y - tall * climb)
                context.oceaniaLine(ink.oceaniaHusk, 1.5, [foot.x + 0.6, fork + 1], [crown.x, crown.y])
                for ray in 0..<12 {
                    let angle = Double(ray) * .pi / 6 + 0.2, reach = tall * 0.17
                    let tip = [crown.x + cos(angle) * reach, crown.y + sin(angle) * reach]
                    context.oceania(
                        ray % 2 == 0 ? ink.oceaniaMeadow : ink.leaf,
                        [crown.x - sin(angle) * 1.1, crown.y + cos(angle) * 1.1], tip,
                        [crown.x + sin(angle) * 1.1, crown.y - cos(angle) * 1.1])
                }
            }
        }

        static func kea(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let bird = context.oceaniaPlaced(
                CGPoint(x: 65 + 14 * travel.oceaniaRise, y: 96 - 50 * travel.oceaniaRise), turn: -0.32 + 0.12 * travel,
                scale: 1.5)
            let lift = 0.16 - 0.84 * cos(travel * 5 * .pi), raised = lift > 0
            let blade = [
                [5.0, -1.6], [11.6, -11], [6.4, -21.4], [2.4, -22.6], [-1.6, -21.6], [-5, -19], [-7.4, -15.4],
                [-8.4, -11], [-8, -6.6],
                [-6, 0.6],
            ]
            bird.oceaniaWing(
                ink.oceaniaForest, blade.map { [$0[0] + 3.2, $0[1] * 0.92] }, lift: lift, notch: 0.09)
            for (index, tip) in [[-18.0, -2.4], [-19.4, 0.2], [-19, 2.8], [-17, 4.6]].enumerated() {
                bird.oceania(
                    index % 2 == 0 ? ink.oceaniaForest : ink.leaf, [-6, -1.4], tip, [tip[0] + 0.8, tip[1] + 2], [-6, 3])
            }
            bird.oceaniaLine(ink.deep, 1.1, [-16.4, -1.4], [-15.6, 5])
            bird.oceania(
                ink.leaf, [-9, 1], [-4, -5, 4, -5.4], [6, -9.6, 11.6, -9], [17.4, -7.6, 16.4, -2.4],
                [15, 1.4, 10, 2.6],
                [4, 6.2, -2, 5.4], [-6, 5, -9, 1])
            bird.oceania(ink.oceaniaMeadow, [0, 3], [6, 2, 11, -0.6], [9, 4.6, 3, 5], [-1, 5, 0, 3])
            bird.oceania(ink.oceaniaForest, [-7, 0], [-2, -4.8, 5, -5], [2, -1.4, -7, 0])
            bird.oceania(ink.oceaniaMeadow, [12, -3.6], [14.6, -4.4, 15.6, -2], [13.6, 0.4, 11.4, -0.6])
            bird.oceania(ink.slope, [15, -1.8], [18.4, -1.4], [17.6, 1], [14.6, 1])
            bird.oceania(ink.ridge, [14.6, -7], [21, -7.6, 21.6, 2.4], [19.4, -1.6, 15.2, -1.6])
            bird.disc(CGPoint(x: 12.4, y: -5.6), 1.2, ink.deep)
            bird.disc(CGPoint(x: 12.8, y: -5.9), 0.5, ink.pale)
            for foot in [0.0, 2.4] { bird.oceaniaLine(ink.ridge, 1, [foot - 1, 5], [foot - 5, 6.6]) }
            bird.oceaniaWing(raised ? ink.oceaniaForest : ink.leaf, blade, lift: lift, notch: 0.09)
            for tip in [[4.8, -17.4], [1.6, -18.8], [-1.6, -17.8], [-4.4, -15.4], [-6, -12]] {
                bird.oceaniaLine(
                    ink.oceaniaMeadow, 0.8, [tip[0] * 0.6 + 0.4, -1.6 + (tip[1] * 0.6 + 1.6) * lift],
                    [tip[0], -1.6 + (tip[1] + 1.6) * lift])
            }
            bird.oceaniaWing(
                raised ? ink.roof : ink.oceaniaForest,
                [[4.0, -1.6], [9, -8], [4.4, -12.4], [1, -12.6], [-2, -11], [-4.2, -8], [-4.6, 0]], lift: lift,
                notch: 0.14)
        }
    }
#endif
