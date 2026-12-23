#if os(iOS)
    import SwiftUI

    enum NativeKiribatiScene {
        static let palms: NativeCountryDrawing = { context, ink in
            context.oceania(ink.slope, [48, 118], [70, 100, 110, 99], [222, 98], [222, 118])
            context.oceaniaPalm(CGPoint(x: 205, y: 112), height: 86, lean: 5, ink)
            context.oceaniaPalm(CGPoint(x: 194, y: 112), height: 73, lean: -4, ink)
            context.oceaniaPalm(CGPoint(x: 66, y: 113), height: 32, lean: 4, ink)
            context.oceaniaThicket(52...224, base: 112, height: 11, ink)
        }

        static let maneaba: NativeCountryDrawing = { context, ink in
            context.oceania(ink.oceaniaSand, [26, 132], [58, 112, 96, 110], [222, 109], [222, 132])
            context.oceania(ink.pale, [70, 113], [222, 109.4], [222, 115], [66, 118])
            context.oceaniaStones(
                CGRect(x: 72, y: 111.4, width: 150, height: 4), course: 4, [ink.stone, ink.slope, ink.haze, ink.stone])
            context.oceania(ink.ridge, [76, 96], [216, 96], [214, 111], [78, 111])
            for index in 0..<9 {
                context.fill(.box(86 + Double(index) * 14.6, 96, 1.8, 14), with: .color(ink.oceaniaHusk))
            }
            context.oceania(ink.oceaniaStraw, [112, 110.6], [118, 107.4], [150, 107.4], [146, 110.6])
            context.oceania(ink.oceaniaThatch, [160, 110.6], [164, 108], [190, 108], [188, 110.6])
            for index in 0..<10 {
                let left = 101 + Double(index) * 12.4
                context.oceania(
                    ink.pale, [left - 0.6, 112.4], [left + 0.4, 96], [left + 3.6, 96], [left + 4.4, 112.4])
                context.oceania(
                    ink.slope, [left + 2.6, 112.4], [left + 2.6, 96], [left + 3.6, 96], [left + 4.4, 112.4])
            }
            for left in [74.0, 84.0] {
                context.oceania(ink.stone, [left, 111], [left + 0.4, 94], [left + 3, 94], [left + 3.6, 111.6])
            }
            roof(context, ink)
        }

        private static func roof(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let shade = ink.slope.mix(with: ink.accent, by: 0.22), dusk = ink.mid.mix(with: ink.accent, by: 0.24)
            let gable = Path.oceania([[113, 40], [116, 54], [97, 101], [66, 96], [105, 50]])
            let front = Path.oceania([[113, 40], [189, 38], [200, 52], [225, 99], [97, 101], [116, 54]])
            context.fill(gable, with: .color(shade))
            context.oceaniaThatched(gable, [56, 63, 70, 77, 84, 91], across: 60...122, bend: 1, dusk)
            context.fill(front, with: .color(ink.oceaniaPandan))
            context.oceaniaThatched(
                front, [47, 54, 61, 68, 75, 82, 89, 95], across: 92...230, bend: 0.6, shade)
            for (left, reach) in [(126.0, 118.0), (146.0, 145.0), (166.0, 172.0), (184.0, 199.0)] {
                context.oceaniaLine(shade, 0.9, [left, 42], [reach, 99])
            }
            context.oceania(dusk, [97, 101], [225, 99], [225, 101], [97, 103.4])
            context.oceania(ink.mid, [66, 96], [97, 101], [97, 103.4], [66, 98.2])
            context.oceania(ink.ridge, [113, 41], [105, 51], [115.4, 54.6])
            context.oceaniaLine(ink.oceaniaStraw, 1.2, [112.4, 44], [109.6, 52])
            context.oceaniaLine(ink.oceaniaStraw, 1.5, [105, 51.4], [115.6, 55])
            context.oceania(ink.oceaniaStraw, [111, 42.6], [112, 37.6], [190, 35.6], [193, 40.6])
            for index in 0..<11 {
                let left = 117 + Double(index) * 6.8, top = 36.8 - Double(index) * 0.18
                context.oceaniaLine(ink.oceaniaHusk, 1.1, [left - 1.6, top + 6.4], [left + 1.4, top - 2.4])
            }
        }

        static let beach: NativeCountryDrawing = { context, ink in
            context.oceania(ink.mid, [6, 132], [26, 121, 62, 121.6], [96, 122, 112, 132])
            context.oceaniaWaves(ink.pale, [32, 125, 15], [58, 126.6, 14])
            context.oceania(ink.pale, [44, 121.4], [80, 119.4, 116, 132], [111, 132], [82, 122.4, 44, 122.6])
            context.oceaniaBlades(CGPoint(x: 214, y: 128), height: 13, spread: 9, count: 8, ink.oceaniaForest)
            context.oceaniaThicket(190...224, base: 130, height: 7, ink)
            context.oceania(
                ink.roof, [126, 119.4], [130, 124.4], [172, 124.4], [178, 118.4], [168, 120.4], [136, 120.4])
            context.oceania(ink.oceaniaHusk, [129.6, 124], [130, 126], [172, 126], [172.6, 123.6])
            for left in [140.0, 160.0] {
                context.oceaniaLine(ink.oceaniaHusk, 1, [left, 119.6], [left - 4, 124, left - 5, 128])
            }
            context.oceania(
                ink.oceaniaThatch, [126, 128], [130, 126.8], [160, 126.8], [164, 128], [160, 129.4], [130, 129.4])
            context.ground(ink)
        }

        static func frigatebird(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let bird = context.oceaniaPlaced(
                CGPoint(x: 66 + 14 * travel.oceaniaRise, y: 97 - 60 * travel.oceaniaRise), turn: -0.34 + 0.22 * travel,
                scale: 1.16)
            let lift = 0.58 - 0.3 * cos(travel * 5 * .pi), split = 2.6 + 0.9 * sin(travel * 17)
            blade(bird.oceaniaPlaced(CGPoint(x: 4.4, y: -1.4), turn: 0.5, scale: 0.84), ink, [0, 1], lift, ink.mid)
            bird.oceania(
                ink.deep, [-8, -1], [-15, -1.4, -26, -split - 2], [-14.6, 0.6], [-26, split + 3.4], [-14, 2.8, -7, 2])
            bird.oceania(
                ink.deep, [-10, 0.6], [-4, -3.4, 5, -3], [8, -5, 11, -4.8], [13, -4.4, 13, -2.4], [11, 0, 7, 2],
                [0, 4, -10, 0.6])
            bird.oceania(
                ink.roof, [6.6, 0], [9, -2.6, 12.4, -2.2], [15, 0.4, 13.4, 3.6], [10.6, 6.6, 7.4, 4.6],
                [5.4, 2.6, 6.6, 0])
            bird.oceania(ink.accent, [8.6, 1], [10.4, -1, 12, -0.6], [12.2, 1.2, 10.4, 2.6], [8.8, 2.8, 8.6, 1])
            blade(bird, ink, [0, 1], lift * 0.94, ink.deep)
            bird.oceaniaLine(ink.ridge, 1, [2, -4], [4.6, -3 - 9 * lift], [0, -3 - 13 * lift])
            bird.oceania(
                ink.slope, [12, -4.8], [19, -3.8, 23, -3], [25.4, -2, 23.8, 1.4], [22.6, -1, 12.8, -2])
            bird.disc(CGPoint(x: 11, y: -3.5), 0.7, ink.pale)
        }

        private static func blade(
            _ bird: GraphicsContext, _ ink: NativeCountryInk, _ place: [Double], _ lift: Double, _ color: Color
        ) {
            func spot(_ across: Double, _ climb: Double) -> [Double] {
                [across + place[0], -2 + (climb + 2) * lift * place[1]]
            }
            bird.oceania(
                color, [6 + place[0], -2.4], spot(9.4, -8) + spot(8, -13), spot(2, -22) + spot(-17, -30),
                spot(-11.4, -24.6), spot(-9, -21.8), spot(-3.4, -19), spot(-3, -16.6), spot(-0.4, -14.6), spot(-1, -11),
                spot(-3.4, -8), spot(-3, -5), [-4 + place[0], 0.4])
        }
    }

    enum NativeMarshallIslandsScene {
        static let islets: NativeCountryDrawing = { context, ink in
            context.oceania(ink.slope, [52, 116], [74, 101, 112, 100], [222, 99], [222, 116])
            context.oceaniaPalm(CGPoint(x: 112, y: 110), height: 57, lean: -6, ink)
            context.oceaniaTree(CGPoint(x: 198, y: 110), CGSize(width: 48, height: 78), ink)
            context.oceaniaPalm(CGPoint(x: 164, y: 110), height: 84, lean: -5, ink)
            context.oceaniaPalm(CGPoint(x: 178, y: 110), height: 74, lean: 5, ink)
            context.oceaniaThicket(82...224, base: 110, height: 15, ink)
        }

        static let house: NativeCountryDrawing = { context, ink in
            context.oceania(ink.leaf, [58, 122], [78, 110, 108, 109], [222, 108], [222, 124], [58, 124])
            for index in 0..<11 {
                context.fill(.box(116 + Double(index) * 9.6, 104, 2.6, 7), with: .color(ink.stone))
            }
            context.fill(.box(113, 103.4, 104, 2.2), with: .color(ink.pale))
            context.fill(.box(113, 105.6, 104, 1), with: .color(ink.ridge))
            context.fill(.box(118, 82, 94, 21.4), with: .color(ink.stone))
            context.fill(.box(118, 82, 94, 3.4), with: .color(ink.slope))
            for (index, left) in [122.0, 134.4, 146.8, 161.0, 175.4, 187.8, 200.2].enumerated() {
                let door = index == 3, tall = door ? 16.4 : 12.4
                context.fill(.box(left, 87, 7.6, tall), with: .color(ink.pale))
                context.fill(.box(left + 0.9, 87.9, 5.8, tall - 1.8), with: .color(ink.leaf))
                for slat in stride(from: 89.6, to: 86 + tall, by: 2.2) {
                    context.fill(.box(left + 1.6, slat, 4.4, 0.8), with: .color(ink.oceaniaForest))
                }
            }
            veranda(context, ink)
            roof(context, ink)
        }

        private static func veranda(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for index in 0..<9 where index != 4 {
                let left = 115 + Double(index) * 11.1 + (index > 4 ? 0.8 : 0)
                context.fill(.box(left, 95.6, 11, 1.2), with: .color(ink.pale))
                context.oceaniaLine(ink.pale, 0.8, [left + 1.6, 102.6], [left + 10, 97])
                context.oceaniaLine(ink.pale, 0.8, [left + 1.6, 97], [left + 10, 102.6])
            }
            for index in 0..<10 {
                let left = 114 + Double(index) * 11.1
                context.fill(.box(left, 82, 2, 22), with: .color(ink.pale))
                context.oceania(ink.pale, [left - 2.6, 82], [left + 4.6, 82], [left + 2, 85.6], [left, 85.6])
            }
            for step in 0..<4 {
                let top = 103.4 + Double(step) * 2.2, wide = 11 + Double(step) * 1.2
                context.fill(.box(165 - wide / 2, top, wide, 2.2), with: .color(ink.stone))
                context.fill(.box(165 - wide / 2, top, wide, 0.9), with: .color(ink.pale))
            }
        }

        private static func roof(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.oceania(ink.mid, [109, 83], [133, 53], [197, 53], [221, 83])
            context.oceania(ink.ridge, [197, 53], [221, 83], [204, 83])
            context.oceania(ink.slope, [133, 53], [109, 83], [126, 83])
            for index in 0..<13 {
                let part = Double(index) / 12
                context.oceaniaLine(ink.ridge, 0.7, [134 + 62 * part, 54], [128 + 75 * part, 82])
            }
            for left in [116.0, 121.0] {
                context.oceaniaLine(ink.mid, 0.7, [133, 54], [left, 82])
            }
            context.fill(.box(109, 82.4, 112, 1.6), with: .color(ink.pale))
            context.oceaniaPill(ink.pale, 131, 51.4, (68, 2.4))
            for left in [133.0, 197.0] {
                context.fill(.box(left - 0.7, 46.6, 1.4, 5.4), with: .color(ink.pale))
            }
            for left in [148.0, 176.0] {
                context.fill(.box(left, 68, 9, 8), with: .color(ink.pale))
                context.fill(.box(left + 1.4, 69.6, 6.2, 5), with: .color(ink.deep))
                context.fill(.box(left + 4, 69.6, 0.9, 5), with: .color(ink.pale))
                context.oceania(ink.slope, [left - 2, 68.4], [left + 4.5, 63.6], [left + 11, 68.4])
            }
        }

        static let beach: NativeCountryDrawing = { context, ink in
            for (center, height) in [(136.0, 17.0), (202.0, 21.0)] {
                context.fill(.box(center - 1.4, 119 - height * 0.4, 2.8, height * 0.4), with: .color(ink.oceaniaHusk))
                context.oceaniaBlades(
                    CGPoint(x: center, y: 119 - height * 0.34), height: height * 0.8, spread: height * 0.72, count: 11,
                    ink.oceaniaForest)
                context.oceaniaBlades(
                    CGPoint(x: center, y: 119 - height * 0.34), height: height * 0.46, spread: height * 0.6, count: 7,
                    ink.oceaniaMeadow)
            }
            context.oceania(ink.oceaniaSand, [58, 128], [92, 118, 124, 117.6], [222, 117], [222, 132], [58, 132])
            context.oceaniaThicket(152...176, base: 119, height: 5, ink)
            context.oceaniaThicket(208...224, base: 120, height: 7, ink)
            context.oceania(
                ink.mid, [0, 132], [22, 119, 70, 119], [128, 119, 150, 123], [188, 126, 222, 123], [222, 132])
            context.oceania(
                ink.pale, [74, 118.4], [128, 118.4, 150, 122.4], [188, 125.4, 222, 122.2], [222, 123.6],
                [188, 127, 150, 123.8], [128, 119.8, 74, 119.6])
            context.oceaniaWaves(ink.pale, [22, 125, 13], [112, 124.6, 17], [146, 127.4, 18], [186, 128, 16])
            context.ground(ink)
        }

        static func walap(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 44 + 32 * travel
            context.oceaniaWake(ink.pale, (left - 44)...(left - 16), 124.4, travel)
            let boat = context.oceaniaPlaced(
                CGPoint(x: left, y: 121.4 + 0.7 * sin(travel * 13)), turn: 0.035 * sin(travel * 11), scale: 1.04)
            let fill = 2.4 * sin(travel * 8)
            boat.oceaniaLine(ink.oceaniaHusk, 1.5, [2, -3], [3, -44])
            boat.oceaniaLine(ink.ridge, 0.7, [3, -44], [-25, -5])
            boat.oceaniaSail(
                [ink.oceaniaSand, ink.oceaniaStraw, ink.oceaniaHusk], [24, -7], [4, -58], [-3 + fill, -28],
                [-24, -17])
            boat.oceania(ink.roof, [4, -58], [-3.6, -60.4], [-2, -56.4])
            boat.oceaniaLine(ink.ridge, 0.7, [3, -44], [27, -6])
            boat.oceania(
                ink.oceaniaHusk, [-29, -10], [-24, -4.4], [24, -4.4], [29, -10], [28, 0, 21, 3.4], [-21, 3.4],
                [-28, 0, -29, -10])
            boat.oceania(
                ink.oceaniaThatch, [-28.6, -9], [-24, -4.6], [24, -4.6], [28.6, -9], [26.6, -3.4, 24, -2], [-24, -2],
                [-26.6, -3.4, -28.6, -9])
            for end in [-1.0, 1.0] {
                boat.oceania(ink.pale, [28 * end, -8.4], [30.6 * end, -14], [31.6 * end, -9.4])
                boat.fill(.box(end > 0 ? 17 : -20, -3.8, 3, 1.4), with: .color(ink.pale))
            }
            for spar in [-9.0, -2.0, 5.0, 12.0] {
                boat.oceaniaLine(ink.oceaniaHusk, 1.1, [spar, -5], [spar - 1, -3, spar - 2, 3.8])
            }
            boat.oceania(ink.oceaniaStraw, [-12, -6.4], [15, -6.4], [13, -2.6], [-14, -2.6])
            boat.oceania(ink.oceaniaThatch, [-11, -6], [-9.6, -13], [-1.6, -13], [0, -6])
            boat.oceania(ink.oceaniaReed, [-12.4, -11.4], [-9.6, -15], [-1.6, -15], [1, -11.4])
            boat.oceania(ink.oceaniaReed, [-20, 3], [-16, 1.6], [16, 1.6], [21, 2.6], [17, 5.4], [-16, 5.4])
            boat.oceaniaLine(ink.oceaniaHusk, 1.3, [-20, -5], [-31, 4.6])
            context.oceaniaWaves(ink.pale, [left - 20, 127.4, 17], [left + 8, 127.8, 20])
        }
    }
#endif
