#if os(iOS)
    import SwiftUI

    enum NativeNewCaledoniaScene {
        static let pines: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.stone, [46, 132], [90, 93], [112, 84], [128, 90], [190, 80], [208, 70], [222, 74], [222, 132])
            context.oceania(ink.slope, [22, 132], [78, 103, 120, 102], [180, 99, 222, 99], [222, 132])
            for (foot, tall) in [(116.0, 80.0), (105.0, 58.0), (127.0, 62.0), (212.0, 94.0), (201.0, 70.0)] {
                pine(context, ink, foot, tall)
            }
            context.oceaniaThicket(74...224, base: 114, height: 12, ink)
        }

        private static func pine(_ context: GraphicsContext, _ ink: NativeCountryInk, _ foot: Double, _ tall: Double) {
            context.fill(.box(foot - 0.9, 112 - tall * 0.94, 1.8, tall * 0.94), with: .color(ink.oceaniaHusk))
            let tiers = Int(tall / 5.4), half = tall * 0.082
            for tier in 0..<tiers {
                let part = Double(tier) / Double(tiers), top = 112 - tall * (1 - part * 0.86)
                let wide = half * (0.42 + 0.58 * min(part * 3.4, 1)) * (tier % 3 == 1 ? 0.86 : 1)
                context.oceania(
                    ink.oceaniaForest, [foot, top], [foot + wide * 0.7, top + 1.8], [foot + wide, top + 1],
                    [foot + wide * 0.6, top + 5],
                    [foot, top + 6], [foot - wide * 0.6, top + 5], [foot - wide, top + 1],
                    [foot - wide * 0.7, top + 1.8])
                context.oceania(
                    ink.leaf, [foot, top], [foot, top + 5], [foot - wide * 0.6, top + 4], [foot - wide, top + 1],
                    [foot - wide * 0.7, top + 1.8])
            }
        }

        static let house: NativeCountryDrawing = { context, ink in
            context.oceania(ink.leaf, [30, 132], [70, 116, 110, 114], [222, 113], [222, 132])
            context.oceaniaOval(ink.oceaniaForest, 122, 112, (90, 9))
            context.oceaniaStones(
                CGRect(x: 133, y: 109, width: 68, height: 8), course: 4.2, [ink.stone, ink.slope, ink.haze, ink.slope])
            context.fill(.box(138, 92, 58, 18), with: .color(ink.oceaniaHusk))
            for index in 0..<14 {
                context.fill(.box(139 + Double(index) * 4.1, 92, 2.6, 18), with: .color(ink.oceaniaReed))
            }
            roof(context, ink)
            door(context, ink)
            spire(context, ink)
        }

        private static func roof(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let cone = Path.oceania([
                [128, 98], [134, 84, 142, 66], [152, 42, 163, 21], [171, 21], [182, 42, 192, 66], [200, 84, 206, 98],
                [167, 107, 128, 98],
            ])
            context.fill(cone, with: .color(ink.oceaniaThatch))
            let lit = Path.oceania([
                [128, 98], [134, 84, 142, 66], [152, 42, 163, 21], [165, 21], [158, 50, 146, 102], [136, 101, 128, 98],
            ])
            context.fill(lit, with: .color(ink.oceaniaStraw))
            let dusk = Path.oceania([
                [168, 21], [171, 21], [182, 42, 192, 66], [200, 84, 206, 98], [196, 101, 186, 102], [180, 60, 168, 21],
            ])
            context.fill(dusk, with: .color(ink.oceaniaReed))
            let rows = Array(stride(from: 30.0, through: 94, by: 8))
            context.oceaniaThatched(cone, rows, across: 124...210, bend: 5, ink.oceaniaReed)
            context.oceaniaThatched(lit, rows, across: 124...210, bend: 5, ink.oceaniaThatch)
            context.oceaniaThatched(dusk, rows, across: 124...210, bend: 5, ink.oceaniaHusk)
            context.oceania(ink.oceaniaHusk, [128, 98], [167, 107, 206, 98], [206, 99.6], [167, 109.4, 128, 99.6])
        }

        private static func door(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.oceania(ink.oceaniaThatch, [154, 101], [159, 92], [175, 92], [180, 101])
            context.fill(.box(160, 98, 14, 13), with: .color(ink.deep))
            for left in [155.0, 174.0] {
                context.fill(.box(left, 96, 5, 15.4), with: .color(ink.oceaniaHusk))
                for step in 0..<3 {
                    let top = 98.4 + Double(step) * 4
                    context.oceania(
                        ink.oceaniaStraw, [left + 0.8, top + 1.4], [left + 2.5, top], [left + 4.2, top + 1.4],
                        [left + 2.5, top + 2.8])
                }
            }
            context.fill(.box(154, 95, 26, 2), with: .color(ink.oceaniaHusk))
            context.fill(.box(158, 110.4, 18, 2), with: .color(ink.stone))
        }

        private static func spire(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.oceaniaPill(ink.oceaniaHusk, 160.6, 19.4, (12.8, 4.2))
            context.oceaniaPill(ink.oceaniaStraw, 161.4, 17.6, (11.2, 2.8))
            context.oceania(ink.oceaniaHusk, [166.2, 18], [166.5, 5], [167.5, 5], [167.8, 18])
            context.oceania(ink.oceaniaReed, [163, 14], [167, 11.4], [171, 14], [167, 16.6])
            context.disc(CGPoint(x: 167, y: 14), 1, ink.oceaniaStraw)
            context.oceania(ink.oceaniaHusk, [164.2, 9.8], [167, 8.2], [169.8, 9.8], [167, 11])
            context.disc(CGPoint(x: 167, y: 6), 1.3, ink.pale)
        }

        static let lawn: NativeCountryDrawing = { context, ink in
            context.oceania(ink.oceaniaForest, [16, 132], [60, 121, 120, 122], [180, 121, 222, 119], [222, 132])
            context.oceania(ink.oceaniaPandan, [156, 113], [178, 113], [190, 132], [140, 132])
            for (left, tall) in [(128.0, 9.0), (196.0, 12.0), (212.0, 15.0), (108.0, 8.0)] {
                context.oceaniaBlades(CGPoint(x: left, y: 129), height: tall, spread: 7, count: 7, ink.oceaniaMeadow)
            }
            context.oceaniaThicket(192...224, base: 131, height: 7, ink)
            for (left, wide) in [(136.0, 6.0), (100.0, 5.0), (184.0, 6.0)] {
                context.oceaniaRock(CGPoint(x: left, y: 128), CGSize(width: wide, height: 3.6), ink)
            }
            context.ground(ink)
        }

        static func kagu(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pace = travel * 4 * 2 * .pi + 1.885, bob = abs(sin(pace))
            let bird = context.oceaniaPlaced(CGPoint(x: 38 + 32 * travel, y: 109 - 0.6 * bob), scale: 1.42)
            bird.oceaniaStride(
                ink.accent, [-0.6, 3], (10.6, 4.4), [pace + .pi, 1.2, -1], foot: ink.accent)
            bird.oceania(ink.slope, [-9, -2], [-18, -0.6], [-19, 2.4], [-10, 4])
            bird.oceania(
                ink.stone, [-12, 1], [-11, -7.6, -1, -8.6], [4, -9, 6, -12], [8.4, -16.6, 12.4, -15.2],
                [15, -13.8, 13.6, -10.4],
                [12.6, -7, 11.8, -3], [9.4, 6.4, -1, 6.6], [-9, 6, -12, 1])
            bird.oceania(
                ink.haze, [3, -5], [7.4, -7, 9, -11], [11.4, -13, 12.8, -10.8], [12, -7, 11, -3], [8.6, 5.4, 1, 5.8],
                [4.4, 0, 3, -5])
            bird.oceania(ink.slope, [-13, 1], [-6, -7, 3, -5], [4, 1, -4, 2.8], [-9, 3.4, -13, 1])
            for (left, drop) in [(-9.6, 1.6), (-6.4, 2.2), (-3.0, 2.2)] {
                bird.oceaniaLine(ink.mid, 0.9, [left, drop], [left + 4.4, drop - 4.6])
            }
            let raise = 0.5 + 0.5 * sin(travel * .pi / 2)
            for (index, lean) in [0.0, 1.0, 2.0].enumerated() {
                let tip = [-3 + lean * 2.4 * raise, -12.6 - lean * 3.2 * raise]
                bird.oceania(
                    index == 1 ? ink.slope : ink.haze, [11.6, -15.4], [6, -17.8 - lean * 1.4 * raise, tip[0], tip[1]],
                    [4.4, -14 - lean * raise, 8.6, -12])
            }
            bird.oceania(ink.accent, [13.4, -14], [17.6, -13, 19.6, -10.4], [16, -10.8, 13.4, -11])
            bird.disc(CGPoint(x: 11.8, y: -13.2), 1.1, ink.roof)
            bird.oceaniaStride(
                ink.accent, [0, 3.4], (10.4, 4.4), [pace, 1.4, -1], foot: ink.accent)
        }
    }
#endif
