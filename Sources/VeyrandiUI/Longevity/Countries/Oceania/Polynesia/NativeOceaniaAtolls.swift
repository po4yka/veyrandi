#if os(iOS)
    import SwiftUI

    enum NativeTokelauScene {
        static let sky: NativeCountryDrawing = { context, ink in
            for (left, top, width) in [(124.0, 40.0, 22.0), (152.0, 36.0, 30.0), (190.0, 41.0, 24.0)] {
                context.oceaniaPill(ink.haze, left, top + 7, (width, 4))
                context.fill(
                    .oceaniaMound((left + 2)...(left + width - 2), base: top + 9, height: 8, phase: 1),
                    with: .color(ink.haze))
                context.fill(.box(left + 5, top + 9, width - 10, 1), with: .color(ink.stone))
            }
            context.oceania(ink.slope, [94, 72], [104, 59, 126, 58], [222, 58], [222, 90])
        }

        static let atoll: NativeCountryDrawing = { context, ink in
            context.oceania(ink.mid, [0, 132], [14, 98, 70, 75], [100, 61, 140, 61], [222, 61], [222, 132])
            context.oceaniaOval(ink.pale, 76, 66, (156, 44))
            context.oceaniaOval(ink.oceaniaSand, 79, 67.6, (150, 40.6))
            context.oceaniaOval(ink.slope, 83, 70, (142, 35))
            context.oceaniaOval(ink.mid, 100, 74, (108, 23))
            for (left, top, width) in [
                (96.0, 80.0, 9.0), (113.0, 90.0, 12.0), (136.0, 84.0, 8.0), (158.0, 78.0, 10.0), (152.0, 92.0, 9.0),
                (182.0, 87.0, 12.0),
            ] {
                context.oceaniaOval(ink.stone, left, top, (width, width * 0.28))
            }
            for (left, top, width) in [
                (108.0, 69.0, 21.0), (136.0, 67.0, 26.0), (170.0, 67.0, 20.0), (198.0, 70.0, 24.0),
                (88.0, 75.0, 17.0), (78.0, 86.0, 16.0),
            ] {
                motu(context, ink, left, top, width)
            }
            context.oceaniaWaves(
                ink.pale, [40, 116, 13], [62, 104, 12], [94, 118, 15], [58, 126, 14], [48, 106, 8])
        }

        private static func motu(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ left: Double, _ top: Double, _ width: Double
        ) {
            context.oceaniaOval(ink.oceaniaSand, left, top - 1.6, (width, 4.6))
            let count = Int(width / 4)
            context.oceaniaCanopy(
                (0..<count).map { index in
                    let part = (Double(index) + 0.5) / Double(count)
                    return [left + 2 + part * (width - 4), top - 1.6 - 2 * sin(part * .pi), 5.6 + 1.4 * sin(part * 9)]
                }, ink)
            context.oceaniaPalm(CGPoint(x: left + width * 0.36, y: top - 1), height: 11, lean: -1.6, ink)
            context.oceaniaPalm(CGPoint(x: left + width * 0.66, y: top - 1), height: 13, lean: 2, ink)
        }

        static let village: NativeCountryDrawing = { context, ink in
            context.oceania(ink.oceaniaSand, [104, 132], [116, 118, 134, 116], [150, 107, 222, 105], [222, 132])
            context.oceania(ink.leaf, [124, 122], [140, 109, 168, 108], [222, 106], [222, 126], [124, 126])
            for (left, height, lean) in [(140.0, 40.0, -5.0), (183.0, 46.0, 4.0), (213.0, 54.0, -5.0)] {
                context.oceaniaPalm(CGPoint(x: left, y: 111), height: height, lean: lean, ink)
            }
            context.oceaniaThicket(146...224, base: 112, height: 8, ink)
            context.oceaniaCottage(CGRect(x: 146, y: 99, width: 22, height: 14), roof: ink.roof, ink)
            context.oceaniaCottage(CGRect(x: 171, y: 97, width: 26, height: 16), roof: ink.leaf, ink)
            context.oceaniaCottage(CGRect(x: 200, y: 98, width: 24, height: 15), roof: ink.roof, ink)
            panels(context, ink)
            context.oceaniaCottage(CGRect(x: 192, y: 106, width: 32, height: 17), roof: ink.oceaniaThatch, ink)
            context.oceaniaTree(CGPoint(x: 187, y: 123), CGSize(width: 13, height: 19), ink)
            context.oceaniaStones(
                CGRect(x: 126, y: 121, width: 98, height: 8), course: 4, [ink.stone, ink.slope, ink.pale, ink.slope])
            context.fill(.box(125, 119.8, 99, 1.8), with: .color(ink.pale))
            context.oceaniaRock(CGPoint(x: 119, y: 129), CGSize(width: 11, height: 7), ink)
            context.ground(ink)
        }

        private static func panels(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for (left, base) in [(130.0, 119.0), (148.0, 119.0), (166.0, 119.0)] {
                for post in [3.0, 13.0] {
                    context.fill(.box(left + post, base - 5, 0.9, 5.4), with: .color(ink.ridge))
                }
                context.oceania(
                    ink.pale, [left, base - 2.4], [left + 3, base - 10], [left + 17.4, base - 10],
                    [left + 14.6, base - 2.4])
                context.oceania(
                    ink.deep, [left + 1, base - 3.1], [left + 3.6, base - 9.3], [left + 16.3, base - 9.3],
                    [left + 14, base - 3.1])
                for part in 1..<4 {
                    let shift = Double(part) * 3.24
                    context.oceaniaLine(
                        ink.slope, 0.7, [left + 1 + shift, base - 3.2], [left + 3.6 + shift, base - 9.2])
                }
                context.oceaniaLine(ink.slope, 0.7, [left + 2.3, base - 6.2], [left + 15.1, base - 6.2])
            }
        }

        static func ship(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 22 + 32 * travel, pitch = 0.014 * sin(travel * 9)
            context.oceaniaWake(ink.pale, (left - 26)...(left + 6), 121.4, travel)
            let ship = context.oceaniaPlaced(CGPoint(x: left + 26, y: 121), turn: pitch, scale: 1.06)
            ship.oceania(
                ink.deep, [-27, -9], [-25, 1], [20, 1], [23, -3, 29, -12.6], [19, -11.4], [16, -8.4], [-10, -8.4],
                [-10, -9.4])
            ship.oceania(ink.roof, [-25.6, -1.8], [-25, 1], [20, 1], [22.2, -1.8])
            ship.oceania(
                ink.pale, [-27, -9.4], [-10, -9.4], [-10, -8], [16, -8], [19, -11.8], [29, -13], [28, -10.6],
                [19.6, -9.6], [16.6, -6.6], [-26.6, -6.6])
            ship.fill(.box(-25, -15.4, 14, 6.2), with: .color(ink.pale))
            ship.fill(.box(-23.4, -20.6, 11.4, 5.6), with: .color(ink.haze))
            ship.fill(.box(-22, -25.4, 9.4, 5.2), with: .color(ink.pale))
            ship.fill(.box(-23, -26.4, 11.4, 1.4), with: .color(ink.roof))
            ship.fill(.box(-19, -24.4, 6.4, 2.4), with: .color(ink.deep))
            for deck in 0..<4 {
                ship.disc(CGPoint(x: -21.6 + Double(deck) * 2.8, y: -17.6), 0.8, ink.ridge)
                ship.disc(CGPoint(x: -23 + Double(deck) * 3.2, y: -12.2), 0.9, ink.ridge)
            }
            ship.oceania(ink.accent, [-25, -20.6], [-24.4, -28.6], [-21.6, -28.6], [-21.4, -26.4], [-22.4, -20.6])
            ship.fill(.box(-24.8, -26.6, 3.2, 1.6), with: .color(ink.pale))
            ship.oceaniaLine(ink.ridge, 0.9, [-16.6, -26], [-16.6, -33.6])
            ship.oceaniaLine(ink.ridge, 0.9, [-19, -31], [-14.2, -31])
            for (spot, color) in [(-8.0, ink.accent), (-1.0, ink.leaf), (11.0, ink.roof)] {
                ship.fill(.box(spot, -13, 6.4, 5), with: .color(color))
                ship.fill(.box(spot + 2, -13, 0.8, 5), with: .color(ink.pale))
                ship.fill(.box(spot + 4, -13, 0.8, 5), with: .color(ink.pale))
            }
            ship.oceaniaLine(ink.roof, 1.6, [7.4, -8.4], [7.4, -22])
            ship.oceaniaLine(ink.roof, 1.2, [7.4, -16], [-6, -26])
            ship.oceaniaLine(ink.ridge, 0.7, [7.4, -22], [-6, -26], [-6, -15])
            ship.fill(.box(-7.6, -16, 3.2, 2.2), with: .color(ink.oceaniaThatch))
            ship.oceaniaLine(ink.ridge, 0.7, [20, -14.6], [28.4, -15.6])
            ship.oceania(ink.pale, [17, 1.6], [22, -3], [26.6, -1.6, 30, 1.6])
        }
    }

    enum NativeTuvaluScene {
        static let palms: NativeCountryDrawing = { context, ink in
            context.oceania(ink.slope, [44, 118], [70, 96, 110, 94], [222, 92], [222, 118])
            for (left, height, lean) in [
                (98.0, 45.0, -6.0), (120.0, 50.0, 5.0), (149.0, 47.0, -4.0), (214.0, 66.0, -6.0),
            ] {
                context.oceaniaPalm(CGPoint(x: left, y: 104), height: height, lean: lean, ink)
            }
            context.oceaniaThicket(54...224, base: 105, height: 14, ink)
        }

        static let church: NativeCountryDrawing = { context, ink in
            context.translateBy(x: 0, y: -4)
            context.oceania(ink.leaf, [44, 118], [62, 104, 88, 102.6], [222, 102], [222, 122], [44, 122])
            context.fill(.box(82, 87, 96, 16), with: .color(ink.pale))
            for index in 0..<8 {
                let left = 88 + Double(index) * 11.4
                context.fill(.box(left + 5.8, 87, 2, 16), with: .color(ink.stone))
                context.oceaniaPill(ink.mid, left, 91, (3.8, 8))
                context.fill(.box(left, 95, 3.8, 5), with: .color(ink.mid))
                context.fill(.box(left + 1.5, 91.4, 0.8, 8.6), with: .color(ink.pale))
            }
            context.fill(.box(82, 87, 96, 1.4), with: .color(ink.slope))
            context.oceania(ink.roof, [80, 87.4], [84.6, 78], [178, 78], [178, 87.4])
            context.fill(.box(85, 73.4, 93, 5), with: .color(ink.pale))
            for index in 0..<15 {
                context.fill(.box(88 + Double(index) * 6, 75, 2.6, 2.2), with: .color(ink.ridge))
            }
            context.oceania(ink.roof, [83, 74], [88, 61], [178, 61], [178, 74])
            for index in 0..<14 {
                let left = 92 + Double(index) * 6.3, tint = ink.roof.mix(with: ink.deep, by: 0.2)
                context.oceaniaLine(tint, 0.8, [left, 61.8], [left - 1.6, 73.2])
                context.oceaniaLine(tint, 0.8, [left - 0.4, 78.8], [left - 2, 86.6])
            }
            for left in [101.0, 121.0, 141.0, 161.0] {
                context.fill(.box(left - 2.4, 57.4, 4.8, 5), with: .color(ink.pale))
                context.fill(.box(left + 0.8, 57.4, 1.6, 5), with: .color(ink.slope))
                context.oceania(ink.deep, [left - 2.8, 57.6], [left, 50], [left + 2.8, 57.6])
            }
            front(context, ink)
            tower(context, ink)
        }

        private static func front(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.oceania(
                ink.haze, [78, 103], [78, 84], [80.6, 82], [80.6, 72], [83.4, 70], [83.4, 62], [87, 57], [90, 62],
                [88.4, 74], [86, 86], [86, 103])
            context.oceania(
                ink.stone, [84, 103], [84, 86], [86.4, 74], [87.6, 58], [90, 62], [88.4, 74], [86, 86], [86, 103])
            context.fill(.box(68, 93, 11, 10), with: .color(ink.pale))
            context.oceaniaPill(ink.ridge, 71, 95, (4.4, 7))
            context.fill(.box(71, 98, 4.4, 5), with: .color(ink.ridge))
            context.oceania(ink.roof, [66, 93.4], [69, 87], [79, 87], [79, 93.4])
        }

        private static func tower(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let red = ink.roof.mix(with: ink.deep, by: 0.24)
            context.fill(.box(174, 68, 26, 35), with: .color(ink.pale))
            context.fill(.box(192, 68, 8, 35), with: .color(ink.stone))
            context.oceania(ink.roof, [172, 70], [177, 64.6], [197, 64.6], [202, 70])
            context.oceania(red, [192, 70], [192, 64.6], [197, 64.6], [202, 70])
            context.fill(.box(177, 38, 20, 27), with: .color(ink.pale))
            context.fill(.box(191, 38, 6, 27), with: .color(ink.stone))
            for (left, top) in [(179.0, 42.0), (183.0, 42.0), (187.0, 42.0), (192.0, 42.0), (194.4, 42.0)] {
                context.fill(.box(left, top, left > 190 ? 1.5 : 2.2, 6.4), with: .color(ink.deep))
            }
            for top in [52.0, 57.0] { context.fill(.box(182.4, top, 3.2, 2.8), with: .color(ink.ridge)) }
            for left in [178.0, 187.6] { context.disc(CGPoint(x: left + 2, y: 74), 1.2, ink.ridge) }
            context.oceaniaPill(ink.mid, 180, 82, (7, 12))
            context.fill(.box(180, 88, 7, 15), with: .color(ink.mid))
            context.fill(.box(183, 82.6, 1, 20.4), with: .color(ink.pale))
            context.fill(.box(180, 92, 7, 1), with: .color(ink.pale))
            for left in [176.4, 191.6] {
                context.oceania(
                    ink.roof, [left, 38.4], [left + 0.4, 34], [left + 3, 27.6], [left + 5.6, 34], [left + 6, 38.4])
                context.oceania(red, [left + 3.6, 38.4], [left + 3, 27.6], [left + 5.6, 34], [left + 6, 38.4])
            }
            context.oceania(
                ink.roof, [181, 38.4], [181.4, 30], [183, 23], [187, 10], [191, 23], [192.6, 30], [193, 38.4])
            context.oceania(red, [188, 38.4], [188.4, 24], [187, 10], [191, 23], [192.6, 30], [193, 38.4])
            context.fill(.box(181.6, 30, 11, 1.1), with: .color(ink.pale))
            context.fill(.box(183.6, 23, 7, 1), with: .color(ink.pale))
        }

        static let lagoon: NativeCountryDrawing = { context, ink in
            context.oceania(ink.oceaniaSand, [30, 120], [52, 105, 86, 103.4], [222, 102.6], [222, 120])
            for index in 0..<13 {
                let left = 84 + Double(index) * 11.6, tall = [6.4, 5, 7, 5.6, 5][index % 5]
                context.oceaniaRock(
                    CGPoint(x: left, y: 110 + Double(index % 2)), CGSize(width: tall * 1.7, height: tall), ink)
            }
            context.oceania(ink.mid, [0, 132], [22, 111, 72, 109.6], [130, 111, 222, 108.6], [222, 132])
            context.oceania(ink.slope, [96, 132], [128, 122, 164, 124], [200, 125, 222, 120], [222, 132])
            context.oceaniaWaves(
                ink.pale, [44, 115, 13], [92, 114, 16], [130, 115.6, 18], [176, 113.4, 18], [110, 126.4, 15],
                [158, 127, 17], [200, 121, 15], [30, 125, 14])
            context.oceaniaThicket(206...224, base: 105, height: 9, ink)
            context.ground(ink)
        }

        static func fishes(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let arc = sin((0.12 + travel * 0.62) * .pi)
            for (start, run, low, high, size, phase) in [
                (92.0, 60.0, 122.0, 7.0, 0.72, 0.6), (56.0, 52.0, 125.0, 7.0, 0.84, 1.4),
            ] {
                fish(
                    context.oceaniaPlaced(
                        CGPoint(x: start + run * travel, y: low - high * arc), turn: 0.24 * (travel - 0.62), scale: size
                    ),
                    ink, travel, phase)
            }
            fish(
                context.oceaniaPlaced(
                    CGPoint(x: 28 + 28 * travel, y: 124 - 15.6 * arc), turn: 0.5 * (travel - 0.72), scale: 1.24), ink,
                travel, 0)
        }

        private static func fish(
            _ fish: GraphicsContext, _ ink: NativeCountryInk, _ travel: Double, _ phase: Double
        ) {
            let lift = 0.92 + 0.14 * sin(travel * 46 + phase), sway = 1.1 * sin(travel * 60 + phase)
            for (index, drop) in [(-17.0, 4.0), (-20.4, 1.6), (-21.6, 6.0), (-25.0, 4.2)].enumerated() {
                fish.disc(CGPoint(x: drop.0 - travel * 3, y: drop.1 + travel * Double(index)), 0.9, ink.slope)
            }
            fish.oceaniaWing(
                ink.slope, [[6, -2], [5, -14], [-4, -18], [-8, -15], [-10, -11], [-10.4, -7], [0, -1]], lift: lift,
                notch: 0.1)
            fish.oceania(ink.ridge, [-13, 0], [-20, -5.4 + sway], [-17, 0.4], [-20.6, 7.4 + sway], [-12, 1.6])
            fish.oceania(
                ink.pale, [-14, 0.6], [-4, -3.4, 8, -3.2], [13, -3, 15, 0], [12, 3.4, 4, 3.4], [-6, 3, -14, 0.6])
            fish.oceania(ink.ridge, [-14, 0.4], [-4, -4, 8, -3.6], [13, -3.2, 15, -0.2], [6, -0.9, -14, 0.4])
            fish.oceania(ink.mid, [-7, -2], [-10.6, -5.4], [-11.6, -1.2])
            fish.oceania(ink.slope, [-3, 2.6], [-8.6, 7], [-7.4, 2.4])
            fish.oceaniaWing(
                ink.haze, [[7, -0.6], [3, -12], [-8, -14], [-12, -11], [-14, -7.4], [-13.4, -4], [0, 1]], lift: lift,
                notch: 0.1)
            for tip in [[-6.4, -11.6], [-10, -8.8], [-11.4, -5.6]] {
                fish.oceaniaLine(ink.slope, 0.8, [5, -0.4], [tip[0], -0.6 + (tip[1] + 0.6) * lift])
            }
            fish.disc(CGPoint(x: 11, y: -0.9), 1.7, ink.pale)
            fish.disc(CGPoint(x: 11.2, y: -0.9), 1, ink.deep)
        }
    }
#endif
