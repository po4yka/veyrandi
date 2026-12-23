#if os(iOS)
    import SwiftUI

    enum NativeSolomonIslandsScene {
        static let island: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.stone, [70, 110], [92, 84], [112, 66], [126, 56], [140, 60], [156, 42], [168, 32], [180, 40],
                [196, 34],
                [222, 52], [222, 110])
            context.oceania(
                ink.slope, [126, 56], [140, 60], [156, 42], [168, 32], [166, 54], [180, 40], [184, 62], [196, 34],
                [222, 52],
                [222, 110], [132, 110], [136, 78])
            context.oceania(
                ink.leaf, [58, 114], [84, 98], [112, 84], [136, 80], [160, 72], [190, 76], [222, 66], [222, 114])
            for (left, top) in [(112.0, 84.0), (160.0, 72.0), (204.0, 71.0)] {
                context.oceania(
                    ink.oceaniaForest, [left, top], [left + 8, top + 8], [left + 20, 108], [left + 2, 108],
                    [left + 4, top + 12])
            }
            for (left, height, lean) in [(140.0, 44.0, -4.0), (178.0, 54.0, 5.0), (208.0, 62.0, -4.0)] {
                context.oceaniaPalm(CGPoint(x: left, y: 106), height: height, lean: lean, ink)
            }
            context.oceaniaThicket(100...224, base: 107, height: 11, ink)
        }

        static let houses: NativeCountryDrawing = { context, ink in
            context.oceania(ink.mid, [0, 132], [26, 108, 72, 106], [222, 105], [222, 132])
            context.oceania(ink.oceaniaSand, [116, 113], [122, 105], [222, 103], [222, 113])
            context.fill(.box(116, 107, 108, 13), with: .color(ink.slope))
            context.oceaniaStones(
                CGRect(x: 114, y: 106, width: 110, height: 14), course: 4.7, [ink.pale, ink.stone, ink.haze, ink.stone])
            hut(context.oceaniaPlaced(CGPoint(x: 122, y: 107), scale: 0.86), ink)
            hut(context.oceaniaPlaced(CGPoint(x: 160, y: 107), scale: 1.14), ink)
            context.oceaniaBlades(CGPoint(x: 155, y: 106), height: 14, spread: 8, count: 8, ink.oceaniaMeadow)
            context.oceaniaBlades(CGPoint(x: 214, y: 106), height: 18, spread: 10, count: 9, ink.oceaniaMeadow)
            context.oceaniaWaves(ink.pale, [46, 111, 14], [78, 109, 16], [94, 115, 14])
        }

        private static func hut(_ hut: GraphicsContext, _ ink: NativeCountryInk) {
            for post in [1.0, 9.0, 17.0, 25.0, 33.0] {
                hut.fill(.box(post, -12, 1.8, 12.6), with: .color(ink.oceaniaHusk))
            }
            hut.fill(.box(-3, -13.6, 41, 2.4), with: .color(ink.oceaniaHusk))
            hut.fill(.box(0, -27, 35, 13.6), with: .color(ink.oceaniaStraw))
            hut.fill(.box(26, -27, 9, 13.6), with: .color(ink.oceaniaReed))
            for row in stride(from: -25.0, through: -15, by: 2.6) {
                hut.fill(.box(0, row, 26, 0.9), with: .color(ink.oceaniaThatch))
            }
            hut.fill(.box(5, -25, 6, 11.4), with: .color(ink.deep))
            hut.fill(.box(16, -24, 6, 5), with: .color(ink.deep))
            hut.oceania(ink.oceaniaThatch, [15, -24], [23, -24], [25, -19.6], [17, -19.6])
            hut.oceaniaLine(ink.oceaniaHusk, 1, [5.6, -12.6], [1.4, 0])
            hut.oceaniaLine(ink.oceaniaHusk, 1, [10, -12.6], [5.8, 0])
            for rung in [-9.6, -6.6, -3.6] {
                hut.oceaniaLine(
                    ink.oceaniaHusk, 0.9, [4.4 + (rung + 9.6) * -0.33, rung], [8.8 + (rung + 9.6) * -0.33, rung])
            }
            let roof = Path.oceania([[-6, -24], [4, -45], [34, -46], [42, -24], [18, -22.6, -6, -24]])
            hut.fill(roof, with: .color(ink.oceaniaThatch))
            hut.oceaniaThatched(roof, [-42, -37.6, -33, -28.4, -24.4], across: -8...44, ink.oceaniaReed)
            hut.oceania(ink.oceaniaReed, [34, -46], [42, -24], [31, -23.2])
            hut.oceaniaPill(ink.oceaniaStraw, 2, -47.4, (34, 3))
            for stick in [7.0, 15.0, 23.0, 31.0] {
                hut.oceaniaLine(ink.oceaniaHusk, 0.9, [stick - 1.6, -43.4], [stick + 1.4, -49])
            }
        }

        static let lagoon: NativeCountryDrawing = { context, ink in
            context.oceania(ink.slope, [70, 132], [104, 121, 142, 122], [184, 123, 222, 119], [222, 132])
            context.oceaniaWaves(
                ink.pale, [24, 122, 15], [96, 124, 16], [120, 127, 17], [196, 126, 17], [58, 127, 15])
            canoe(context.oceaniaPlaced(CGPoint(x: 172, y: 121.4)), ink)
            context.fill(.box(142, 108, 1.6, 15), with: .color(ink.oceaniaHusk))
            context.oceaniaLine(ink.oceaniaHusk, 0.7, [143, 112], [146, 118, 152, 116])
            context.ground(ink)
        }

        private static func canoe(_ boat: GraphicsContext, _ ink: NativeCountryInk) {
            boat.oceania(
                ink.deep, [-31, -20], [-28.6, -20.6], [-26, -8, -18, -5], [18, -5], [26, -8, 28.6, -23], [31.4, -22],
                [31, -2, 20, 2.6], [-20, 2.6], [-30, -2, -31, -20])
            boat.oceania(ink.oceaniaHusk, [-20, -5.4], [20, -5.4], [17, -3], [-17, -3])
            for index in 0..<9 {
                let left = -18 + Double(index) * 4.2
                boat.oceania(ink.pale, [left, 0.4], [left + 1.6, -2.4], [left + 3.2, 0.4])
            }
            for (side, top) in [(-1.0, -17.0), (1.0, -19.0)] {
                for step in 0..<3 {
                    boat.disc(CGPoint(x: side * (29.4 - Double(step) * 0.7), y: top + Double(step) * 4), 1, ink.pale)
                }
            }
            boat.oceaniaWaves(ink.pale, [-26, 3.4, 20], [2, 3.6, 22])
        }

        static func dolphins(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            leap(context, ink, travel, [80, 38, 118, 25, 0.7], [0.1, 0.4])
            leap(context, ink, travel, [51, 54, 121, 58, 1.08], [0.15, 0.37])
        }

        private static func leap(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ travel: Double, _ path: [Double], _ pace: [Double]
        ) {
            let part = pace[0] + pace[1] * travel, level = path[2], size = path[4]
            let center = CGPoint(x: path[0] + path[1] * part, y: level + 3 - path[3] * sin(part * .pi))
            let turn = -atan2(path[3] * .pi * cos(part * .pi), path[1])
            var air = context
            air.clip(to: .box(0, 0, 220, level + 1))
            dolphin(air.oceaniaPlaced(center, turn: turn, scale: size), ink, 2.2 * sin(travel * 15))
            let fade = max(1 - part * 1.3, 0.34)
            context.fill(
                .oceaniaMound(
                    (path[0] - 5 * size)...(path[0] + 15 * size), base: level + 2, height: 9 * fade * size, phase: 1),
                with: .color(ink.pale))
            for (across, climb) in [(-3.0, 12.0), (3.0, 17.0), (9.0, 11.0), (15.0, 18.0)] {
                context.disc(
                    CGPoint(x: path[0] + across * size, y: level - climb * size * fade), 1.1 * size * (0.4 + fade),
                    ink.haze)
            }
        }

        private static func dolphin(_ fish: GraphicsContext, _ ink: NativeCountryInk, _ sway: Double) {
            fish.oceania(
                ink.ridge, [-17, 0.6], [-24, -5 + sway], [-26.4, -4 + sway], [-22.6, 1], [-24.6, 5.4 + sway],
                [-22, 5.8 + sway], [-16, 2.4])
            fish.oceania(ink.mid, [5, 3], [3, 8, -3, 11], [-2.6, 6, 0, 3])
            fish.oceania(
                ink.ridge, [-19, 1], [-10, -5.6, 1, -6.4], [9, -6.6, 13.6, -3], [14.6, -2, 21.4, -1],
                [22.4, 0, 21.4, 1.2], [14, 2.4],
                [8, 6.4, -2, 5.6], [-10, 4.6, -19, 1])
            fish.oceania(
                ink.slope, [-17, 1.2], [-6, -1.4, 4, -1.2], [10, -1.4, 13, 0.6], [6, 5, -2, 4.6], [-10, 4, -17, 1.2])
            fish.oceania(
                ink.pale, [-9, 3.6], [0, 2, 8, 1.6], [16, 1, 21.2, 0.6], [21.4, 1.2], [14, 2.6], [8, 6.4, -2, 5.6],
                [-6, 5, -9, 3.6])
            fish.oceania(ink.ridge, [-4.6, -5], [-6, -10.4, -9, -12.6], [-8.4, -7.6, -10.6, -3.4])
            fish.oceania(ink.ridge, [7, 3], [6, 8.4, 0, 12], [0.6, 7, 3.4, 3])
            fish.disc(CGPoint(x: 11.4, y: -1), 0.9, ink.deep)
        }
    }

    enum NativeVanuatuScene {
        static let volcano: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.slope, [30, 132], [52, 108, 72, 94], [82, 84, 98, 85], [112, 88], [190, 84], [206, 72], [222, 70],
                [222, 126])
            context.oceania(
                ink.ridge, [46, 124], [82, 95], [104, 76], [122, 58], [131, 47], [136, 44.6], [143, 47.6], [150, 45],
                [158, 48], [164, 44], [170, 46.6], [184, 62], [204, 82], [222, 94], [222, 112])
            context.oceania(
                ink.mid, [46, 124], [82, 95], [104, 76], [122, 58], [131, 47], [136, 44.6], [140, 50], [134, 66],
                [124, 84],
                [116, 112])
            for (top, low, wide) in [
                (128.0, 74.0, 5.0), (133.0, 92.0, 6.0), (139.0, 112.0, 7.0), (146.0, 130.0, 6.0), (153.0, 150.0, 8.0),
                (160.0, 170.0, 7.0), (166.0, 190.0, 7.0), (171.0, 210.0, 6.0),
            ] {
                let shade = top < 140 ? ink.ridge : ink.deep
                context.oceania(
                    shade, [top, 50], [top + (low - top) * 0.3 + 1, 70], [top + (low - top) * 0.62 + wide * 0.4, 92],
                    [low + wide, 112], [low, 112], [top + (low - top) * 0.6 - 0.6, 90],
                    [top + (low - top) * 0.28 - 0.6, 68])
            }
            context.oceania(
                ink.accent, [136, 44.6], [143, 41.8, 151, 41.6], [158, 41.8, 164, 44], [158, 50], [150, 47],
                [143, 49.6])
            context.oceania(
                ink.roof, [136, 44.6], [143, 47.6], [150, 45], [158, 48], [164, 44], [159, 51], [150.4, 47.6],
                [143, 50.6])
        }

        static let plain: NativeCountryDrawing = { context, ink in
            context.oceania(ink.slope, [8, 132], [40, 111, 92, 108], [150, 104, 222, 108], [222, 132])
            for (left, top, wide) in [
                (74.0, 112.0, 34.0), (118.0, 110.0, 30.0), (156.0, 112.0, 26.0), (90.0, 117.0, 40.0),
                (58.0, 119.0, 26.0),
                (138.0, 118.0, 30.0),
            ] {
                context.oceania(
                    ink.mid, [left, top], [left + wide * 0.3, top - 1.6, left + wide * 0.5, top],
                    [left + wide * 0.75, top + 1.4, left + wide, top - 0.2],
                    [left + wide * 0.75, top + 2.6, left + wide * 0.5, top + 1.2],
                    [left + wide * 0.3, top - 0.2, left, top])
            }
            for (left, wide, tall) in [(70.0, 7.0, 4.0), (112.0, 9.0, 5.0), (132.0, 6.0, 3.4), (100.0, 5.0, 3.0)] {
                context.oceaniaRock(CGPoint(x: left, y: 122), CGSize(width: wide, height: tall), ink)
            }
            context.oceaniaPandanus(CGPoint(x: 88, y: 123), height: 25, ink)
        }

        static let banyan: NativeCountryDrawing = { context, ink in
            context.oceania(ink.leaf, [34, 132], [80, 121, 130, 122], [170, 118, 222, 117], [222, 132])
            for (foot, head) in [
                (170.0, 178.0), (176.0, 182.0), (183.0, 186.0), (190.0, 191.0), (197.0, 195.0), (204.0, 199.0),
                (211.0, 204.0),
                (218.0, 209.0),
            ] {
                context.oceania(
                    ink.oceaniaHusk, [foot - 3, 126], [foot - 0.4, 112, head - 1.4, 88], [head + 2.4, 88],
                    [foot + 3.4, 112, foot + 4, 126])
            }
            for (foot, head) in [(173.0, 180.0), (187.0, 189.0), (201.0, 197.0), (214.0, 206.0)] {
                context.oceania(
                    ink.oceaniaThatch, [foot - 1, 126], [foot + 0.4, 110, head, 88], [head + 1.6, 88],
                    [foot + 2, 112, foot + 1.8, 126])
            }
            for (left, drop) in [
                (160.0, 26.0), (165.0, 34.0), (154.0, 18.0), (171.0, 22.0), (192.0, 30.0), (209.0, 26.0),
            ] {
                context.oceaniaLine(ink.oceaniaHusk, 0.9, [left, 86], [left + 0.8, 86 + drop])
            }
            context.oceaniaCanopy(
                [
                    [154, 84, 20], [218, 84, 24], [166, 78, 26], [208, 76, 28], [180, 72, 30], [196, 70, 30],
                    [186, 82, 26],
                    [203, 85, 22], [170, 88, 18],
                ], ink)
            for (left, top) in [(176.0, 64.0), (192.0, 61.0), (162.0, 73.0), (206.0, 68.0), (184.0, 76.0)] {
                context.fill(
                    .oceaniaCrown(CGPoint(x: left, y: top), CGSize(width: 10, height: 4.6), lobes: 6),
                    with: .color(ink.oceaniaMeadow))
            }
            for (left, tall) in [(66.0, 9.0), (112.0, 11.0), (140.0, 10.0), (158.0, 13.0)] {
                context.oceaniaBlades(CGPoint(x: left, y: 129), height: tall, spread: 7, count: 7, ink.oceaniaForest)
            }
            context.oceaniaThicket(150...224, base: 130, height: 6, ink)
            context.ground(ink)
        }

        static func plume(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let reach = 0.42 + 0.58 * sin(travel * .pi / 2)
            for index in stride(from: 6, through: 0, by: -1) {
                let part = Double(index) / 6 * reach, churn = travel * 2 + Double(index) * 1.3
                let center = CGPoint(
                    x: 150 - 52 * pow(part, 1.5) + 2.4 * sin(churn * 1.7), y: 41 - 21 * sin(part * .pi * 0.62))
                let size = 11 + 17 * part
                context.fill(
                    .oceaniaCrown(center, CGSize(width: size, height: size * 0.8), lobes: 9, turn: churn),
                    with: .color(ink.slope))
                context.fill(
                    .oceaniaCrown(
                        CGPoint(x: center.x + size * 0.05, y: center.y - size * 0.1),
                        CGSize(width: size * 0.8, height: size * 0.56), lobes: 8,
                        turn: churn + 0.6), with: .color(ink.stone))
                context.fill(
                    .oceaniaCrown(
                        CGPoint(x: center.x + size * 0.1, y: center.y - size * 0.2),
                        CGSize(width: size * 0.42, height: size * 0.26), lobes: 6, turn: churn), with: .color(ink.haze))
            }
            for (index, bomb) in [(-15.0, 27.0), (13.0, 31.0), (22.0, 20.0), (-7.0, 34.0), (7.0, 24.0)].enumerated() {
                let age = (travel * 1.5 + 0.34 + Double(index) * 0.21).truncatingRemainder(dividingBy: 1)
                let spot = CGPoint(x: 150 + bomb.0 * age * 1.2, y: 45 - bomb.1 * sin(age * .pi) * 0.9)
                let tail = [spot.x - bomb.0 * 0.12, spot.y + bomb.1 * 0.26 * cos(age * .pi)]
                context.oceania(ink.roof, [spot.x - 1.3, spot.y], tail, [spot.x + 1.3, spot.y])
                context.fill(
                    .oceaniaCrown(spot, CGSize(width: 3.8, height: 3.2), lobes: 5, turn: age * 6),
                    with: .color(ink.accent))
            }
        }
    }
#endif
