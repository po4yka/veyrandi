#if os(iOS)
    import SwiftUI

    enum NativeAustraliaScene {
        private static func rise(_ left: Double, _ springs: Double, _ crown: Double) -> Double {
            let part = (left - 134) / 71
            return crown + (springs - crown) * part * part
        }

        static let shore: NativeCountryDrawing = { context, ink in
            context.oceania(ink.stone, [60, 114], [82, 101, 112, 100], [160, 96, 222, 96], [222, 114])
            for (index, left) in stride(from: 84.0, to: 196, by: 11).enumerated() {
                let tall = [9.0, 13, 8, 15, 10][index % 5], wall = index % 2 == 0 ? ink.oceaniaSand : ink.pale
                context.fill(.box(left, 111 - tall, 10, tall), with: .color(wall))
                context.fill(.box(left + 7.4, 111 - tall, 2.6, tall), with: .color(ink.stone))
                context.oceania(
                    index % 3 == 0 ? ink.oceaniaThatch : ink.roof, [left - 0.8, 111 - tall], [left + 2, 107 - tall],
                    [left + 8, 107 - tall], [left + 10.8, 111 - tall])
                context.windows(
                    CGRect(x: left + 0.6, y: 112 - tall, width: 6.6, height: tall - 2), columns: 2,
                    rows: max(Int(tall / 5), 1), ink.ridge)
            }
            for (left, wide, tall) in [
                (78.0, 16.0, 15.0), (118.0, 15.0, 13.0), (152.0, 18.0, 16.0), (190.0, 17.0, 14.0),
            ] {
                context.oceaniaTree(CGPoint(x: left, y: 114), CGSize(width: wide, height: tall), ink)
            }
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            span(context.oceaniaPlaced(CGPoint(x: 3.4, y: -2)), ink.slope, ink.slope)
            tower(context, ink, 59, 0.86)
            tower(context, ink, 211, 0.86)
            context.fill(.box(48.4, 84.4, 176, 2), with: .color(ink.slope))
            for left in stride(from: 49.0, to: 222, by: 4.6) {
                context.fill(.box(left, 82, 0.8, 3), with: .color(ink.slope))
            }
            context.fill(.box(44, 86, 178, 3.6), with: .color(ink.ridge))
            context.fill(.box(44, 89.6, 178, 1.2), with: .color(ink.mid))
            span(context, ink.ridge, ink.mid)
            tower(context, ink, 55, 1)
            tower(context, ink, 207, 1)
        }

        private static func span(_ context: GraphicsContext, _ steel: Color, _ web: Color) {
            func upper(_ left: Double) -> Double {
                let edge = max(abs(left - 134) - 52, 0)
                return rise(left, 77, 41) - edge * edge * 0.022
            }
            let panels = Array(stride(from: 63.0, through: 200, by: 7.1))
            for left in panels {
                let low = rise(left, 105, 51)
                if low < 86 { context.oceaniaLine(web, 0.8, [left, low], [left, 87]) }
                context.oceaniaLine(steel, 1, [left, upper(left)], [left, low])
                let next = left < 134 ? left + 7.1 : left - 7.1
                if left != panels[10] {
                    context.oceaniaLine(steel, 0.8, [left, upper(left)], [next, rise(next, 105, 51)])
                }
            }
            for (width, level) in [(2.2, upper), (2.6, { rise($0, 105, 51) })] {
                let chord = stride(from: 63.0, through: 205, by: 3.55).map { [$0, level($0)] }
                context.stroke(
                    .oceania(chord), with: .color(steel),
                    style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            }
        }

        private static func tower(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ left: Double, _ size: Double
        ) {
            let stone = context.oceaniaPlaced(CGPoint(x: left, y: 113), scale: size)
            stone.oceania(ink.oceaniaStraw, [-7, 0], [-6, -24], [6.6, -24], [7.6, 0])
            stone.oceania(ink.oceaniaReed, [2.6, 0], [2.4, -24], [6.6, -24], [7.6, 0])
            stone.fill(.box(-7, -26.4, 14.6, 2.6), with: .color(ink.oceaniaSand))
            stone.oceania(ink.oceaniaStraw, [-5, -26], [-4.4, -52], [4.8, -52], [5.4, -26])
            stone.oceania(ink.oceaniaReed, [1.8, -26], [1.6, -52], [4.8, -52], [5.4, -26])
            stone.fill(.box(-2.8, -47, 2.6, 17), with: .color(ink.oceaniaHusk))
            stone.fill(.box(2.6, -47, 1.4, 17), with: .color(ink.oceaniaHusk))
            stone.fill(.box(-5.6, -54.4, 11.2, 2.6), with: .color(ink.oceaniaSand))
            stone.fill(.box(-4, -57, 8, 2.8), with: .color(ink.oceaniaStraw))
            stone.fill(.box(1.4, -57, 2.6, 2.8), with: .color(ink.oceaniaReed))
            for course in [-6.0, -12.0, -18.0] {
                stone.fill(.box(-6.6, course, 13.8, 0.8), with: .color(ink.oceaniaReed))
            }
        }

        static let harbour: NativeCountryDrawing = { context, ink in
            context.oceania(ink.mid, [0, 132], [24, 113, 66, 112], [222, 111], [222, 132])
            context.oceania(ink.slope, [96, 132], [126, 121, 162, 122], [198, 122, 222, 118], [222, 132])
            context.oceaniaStones(
                CGRect(x: 176, y: 110, width: 48, height: 8), course: 4, [ink.oceaniaSand, ink.stone, ink.pale])
            context.oceaniaThicket(196...224, base: 111, height: 9, ink)
            for left in stride(from: 72.0, to: 176, by: 9) {
                context.fill(.box(left, 114, 1.4, 5 - (left - 72) * 0.02), with: .color(ink.slope))
            }
            context.oceaniaWaves(
                ink.pale, [22, 121, 14], [118, 118, 16], [146, 121, 18], [188, 122, 17], [104, 126.6, 17],
                [156, 127, 20],
                [30, 127, 13])
            context.ground(ink)
        }

        static func ferry(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 34 + 40 * travel
            context.oceaniaWake(ink.pale, (left - 46)...(left - 18), 123.4, travel)
            let boat = context.oceaniaPlaced(
                CGPoint(x: left, y: 122 + 0.5 * sin(travel * 13)), turn: 0.012 * sin(travel * 11), scale: 1.08)
            boat.oceania(ink.leaf, [-30, -7], [30, -7], [27, 2.6], [-27, 2.6])
            boat.oceania(ink.oceaniaForest, [-28.6, -2], [28.6, -2], [27, 2.6], [-27, 2.6])
            boat.fill(.box(-30.4, -7.8, 60.8, 1.8), with: .color(ink.accent))
            boat.oceania(ink.oceaniaSand, [-26, -7.6], [-25, -16], [25, -16], [26, -7.6])
            boat.fill(.box(-27, -17, 54, 1.6), with: .color(ink.accent))
            boat.oceania(ink.pale, [-22, -17], [-20.6, -25], [20.6, -25], [22, -17])
            boat.fill(.box(-22.6, -26.4, 45.2, 1.8), with: .color(ink.leaf))
            boat.windows(CGRect(x: -25, y: -16, width: 50, height: 7.4), columns: 11, rows: 1, ink.deep)
            boat.windows(CGRect(x: -20, y: -24.6, width: 40, height: 6.8), columns: 9, rows: 1, ink.deep)
            for end in [-1.0, 1.0] {
                boat.oceania(
                    ink.oceaniaSand, [end * 11, -26.4], [end * 11.6, -32], [end * 18.4, -32], [end * 19, -26.4])
                boat.fill(.box(min(end * 12.4, end * 17.6), -31, 5.2, 2.6), with: .color(ink.deep))
                boat.fill(.box(min(end * 10.8, end * 19.4), -33.4, 8.6, 1.6), with: .color(ink.leaf))
                boat.oceaniaPill(ink.roof, end * 6 - 1.8, -11, (3.6, 3.6))
            }
            boat.oceaniaLine(ink.ridge, 1, [0, -26.4], [0, -38])
            boat.oceaniaLine(ink.ridge, 0.9, [-3.6, -34], [3.6, -34])
            boat.fill(.box(-5, -29, 10, 2.8), with: .color(ink.stone))
            boat.oceania(ink.pale, [24, 3.4], [28, -1.6], [32, 1, 35, 3.4])
            for step in 0..<3 {
                boat.oceaniaWaves(ink.pale, [-24 + Double(step) * 16, 3.6, 13])
            }
        }
    }
#endif
