#if os(iOS)
    import SwiftUI

    enum NativeNauruScene {
        static let coast: NativeCountryDrawing = { context, ink in
            context.oceania(ink.slope, [40, 120], [60, 97, 100, 96], [222, 96], [222, 120])
            context.oceania(ink.leaf, [160, 118], [168, 88, 196, 80], [210, 77, 222, 78], [222, 118])
            context.oceaniaCanopy(
                [
                    [172, 92, 13], [182, 86, 15], [194, 81, 16], [207, 79, 16], [219, 79, 16], [188, 96, 14],
                    [212, 93, 15],
                ],
                ink)
            silo(context, ink)
        }

        private static func silo(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.oceania(ink.stone, [150, 60], [186, 38], [190, 44], [152, 68])
            context.oceania(ink.slope, [151, 64.6], [189, 41.6], [190, 44], [152, 68])
            for index in 0..<6 {
                let part = (Double(index) + 0.5) / 6
                context.fill(.box(151 + 34 * part, 60.6 - 21 * part, 2.6, 2.4), with: .color(ink.ridge))
            }
            context.fill(.box(184, 50, 36, 52), with: .color(ink.pale))
            context.fill(.box(184, 50, 6, 52), with: .color(ink.stone))
            context.fill(.box(206, 50, 14, 52), with: .color(ink.slope))
            context.fill(.box(213, 50, 7, 52), with: .color(ink.mid))
            for index in 0..<4 {
                context.fill(.box(183.4, 58 + Double(index) * 11, 37.2, 1.3), with: .color(ink.slope))
            }
            context.oceania(ink.roof, [180, 51], [198, 36], [206, 36], [224, 51])
            context.oceania(ink.roof.mix(with: ink.deep, by: 0.24), [204, 36], [206, 36], [224, 51], [210, 51])
            for left in [188.0, 194.0, 200.0] {
                context.oceaniaLine(
                    ink.roof.mix(with: ink.deep, by: 0.24), 0.8, [left, 50.4], [200 + (left - 200) * 0.2, 37])
            }
            context.fill(.box(196, 28, 12, 8.4), with: .color(ink.pale))
            context.fill(.box(204, 28, 4, 8.4), with: .color(ink.slope))
            context.fill(.box(198, 30.6, 4, 3), with: .color(ink.ridge))
            context.oceania(ink.roof, [194, 28.4], [202, 23], [210, 28.4])
        }

        static let cantilever: NativeCountryDrawing = { context, ink in
            context.oceania(ink.mid, [0, 132], [10, 108, 60, 107], [222, 107], [222, 132])
            freighter(context, ink)
            for (left, base) in [(160.0, 112.0), (122.0, 114.0)] {
                pier(context, ink, left, base)
            }
            context.oceania(ink.slope, [104, 57], [186, 57], [186, 63], [104, 63])
            for index in 0..<11 {
                context.fill(.box(107 + Double(index) * 7, 58.4, 3, 2.6), with: .color(ink.ridge))
            }
            context.fill(.box(102, 55.6, 85, 1.8), with: .color(ink.pale))
            truss(context.oceaniaPlaced(CGPoint(x: 4, y: -2.4)), ink.mid)
            truss(context, ink.ridge)
            context.oceania(ink.accent, [54, 60], [63, 60], [61, 68], [56, 68])
            context.fill(.box(57, 68, 3, 10), with: .color(ink.oceaniaHusk))
            context.fill(.box(52, 49.6, 12, 8), with: .color(ink.pale))
            context.fill(.box(60, 49.6, 4, 8), with: .color(ink.stone))
            context.fill(.box(53.6, 51.6, 4.6, 3), with: .color(ink.deep))
            context.oceania(ink.roof, [50.6, 50], [52.4, 46.8], [63.6, 46.8], [65.4, 50])
            context.oceaniaWaves(ink.pale, [28, 119, 14], [50, 112, 14], [78, 117, 16])
        }

        private static func freighter(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.oceania(ink.oceaniaSand, [57.2, 77], [59.8, 77], [62, 96], [55, 96])
            for left in [38.0, 53.0, 68.0] {
                context.fill(.box(left, 93.4, 12, 4), with: .color(ink.stone))
                context.fill(.box(left - 0.6, 92.6, 13.2, 1.2), with: .color(ink.pale))
            }
            context.oceania(ink.oceaniaSand, [54, 93], [58.6, 88.6, 64, 93])
            context.oceaniaLine(ink.oceaniaHusk, 1, [32, 97], [32, 87])
            context.fill(.box(84, 87, 15, 9), with: .color(ink.pale))
            context.fill(.box(94, 87, 5, 9), with: .color(ink.stone))
            context.fill(.box(82.6, 84.4, 13, 2.8), with: .color(ink.stone))
            context.fill(.box(92, 80.6, 4.6, 4), with: .color(ink.accent))
            context.windows(CGRect(x: 84.6, y: 87.6, width: 9, height: 7), columns: 3, rows: 2, ink.ridge)
            context.oceania(
                ink.ridge, [22, 94], [34, 96.4], [82, 96.4], [82, 94.6], [102, 94.6], [99, 112], [31, 112])
            context.oceania(
                ink.pale, [24, 98], [34, 98.6], [101.4, 98.6], [101.2, 99.8], [34, 99.8], [24.6, 99.2])
            context.oceania(ink.roof, [28.6, 107], [100, 107], [99, 112], [31, 112])
            context.oceaniaWaves(ink.pale, [26, 112, 22], [54, 112.4, 26], [80, 111.8, 22])
        }

        private static func truss(_ context: GraphicsContext, _ color: Color) {
            func top(_ left: Double) -> Double {
                left < 134 ? 56 - 22 * pow((left - 54) / 80, 1.3) : 34 + 22 * (left - 134) / 46
            }
            context.oceaniaLine(color, 1.8, [54, 62], [180, 62])
            var chord: [[Double]] = [[54, 56]]
            for left in stride(from: 62.0, through: 180, by: 8) { chord.append([left, top(left)]) }
            context.stroke(
                .oceania(chord), with: .color(color),
                style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
            for (index, left) in stride(from: 62.0, through: 174, by: 8).enumerated() {
                context.oceaniaLine(color, 1, [left, 62], [left, top(left)])
                let next = left + 8
                context.oceaniaLine(
                    color, 1, [left, index % 2 == 0 ? 62 : top(left)], [next, index % 2 == 0 ? top(next) : 62])
            }
        }

        private static func pier(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ left: Double, _ base: Double
        ) {
            for (foot, head) in [(1.0, 6.0), (9.0, 10.0), (20.0, 17.0), (27.0, 21.0)] {
                context.oceaniaLine(ink.ridge, 1.8, [left + foot, base - 24], [left + head, 63])
            }
            context.oceaniaLine(ink.ridge, 1, [left + 3, base - 36], [left + 25, base - 36])
            context.oceaniaLine(ink.ridge, 1, [left + 2, base - 24], [left + 24, base - 36])
            context.oceaniaLine(ink.ridge, 1, [left + 26, base - 24], [left + 4, base - 36])
            for (inset, rise, tall) in [(0.0, 13.0, 13.0), (4.0, 25.0, 12.0)] {
                let wide = 34 - inset * 2, edge = left - 3 + inset, top = base - rise
                context.fill(.box(edge, top, wide, tall), with: .color(ink.pale))
                context.fill(.box(edge + wide * 0.56, top, wide * 0.44, tall), with: .color(ink.stone))
                context.fill(.box(edge + wide * 0.82, top, wide * 0.18, tall), with: .color(ink.slope))
                context.fill(.box(edge, top + tall * 0.52, wide, 0.9), with: .color(ink.slope))
                context.oceaniaPill(ink.haze, edge - 1.4, top - 1.6, (wide + 2.8, 3))
            }
            context.fill(
                .oceaniaMound((left - 9)...(left + 37), base: base + 1.6, height: 5, phase: 2), with: .color(ink.pale))
        }

        static let wall: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.oceaniaSand, [0, 132], [34, 122.4, 90, 121], [150, 118, 176, 113], [222, 109], [222, 132])
            for (left, base, wide, tall) in [
                (102.0, 122.0, 9.0, 15.0), (111.0, 122.0, 8.0, 22.0), (119.0, 122.0, 10.0, 13.0),
                (164.0, 120.0, 9.0, 18.0), (172.0, 120.0, 10.0, 27.0), (181.0, 120.0, 9.0, 19.0),
                (210.0, 120.0, 11.0, 24.0),
            ] {
                pinnacle(context, ink, CGPoint(x: left, y: base), wide, tall)
            }
            context.oceaniaThicket(186...224, base: 122, height: 8, ink)
            context.oceaniaThicket(124...160, base: 122, height: 6, ink)
            context.oceania(ink.slope, [4, 130], [14, 124.6, 30, 124.4], [222, 122.6], [222, 130])
            for index in 0..<27 {
                context.fill(.box(14 + Double(index) * 7.8, 126.2, 3.4, 1.8), with: .color(ink.oceaniaHusk))
            }
            context.fill(.box(8, 125.2, 214, 1.1), with: .color(ink.ridge))
            context.ground(ink)
        }

        private static func pinnacle(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ wide: Double, _ tall: Double
        ) {
            func spot(_ across: Double, _ climb: Double) -> [Double] {
                [foot.x + wide * across, foot.y - tall * climb]
            }
            context.oceania(
                ink.stone, spot(-0.5, 0), spot(-0.34, 0.34), spot(-0.4, 0.5), spot(-0.14, 0.74), spot(-0.18, 0.84),
                spot(0.04, 1), spot(0.12, 0.8), spot(0.3, 0.62), spot(0.24, 0.42), spot(0.5, 0))
            context.oceania(
                ink.mid, spot(0.04, 1), spot(0.12, 0.8), spot(0.3, 0.62), spot(0.24, 0.42), spot(0.5, 0), spot(0.1, 0),
                spot(0.02, 0.36), spot(0.1, 0.58))
            context.oceania(ink.slope, spot(-0.3, 0.3), spot(-0.08, 0.5), spot(-0.12, 0.22))
        }

        static func train(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let train = context.oceaniaPlaced(CGPoint(x: 6 + 62 * travel, y: 125))
            let spin = travel * 21
            for left in [0.0, 16.6] { wagon(train, ink, left, spin) }
            train.fill(.box(33, -6, 24, 2.6), with: .color(ink.deep))
            train.fill(.box(56.4, -6.4, 2, 3.4), with: .color(ink.roof))
            train.fill(.box(42, -13, 14, 7.4), with: .color(ink.accent))
            train.fill(.box(42, -8, 14, 1.2), with: .color(ink.pale))
            for vent in 0..<4 {
                train.fill(.box(44 + Double(vent) * 2.4, -12, 1.1, 3), with: .color(ink.oceaniaHusk))
            }
            train.fill(.box(54, -12, 2.6, 2), with: .color(ink.pale))
            train.fill(.box(34, -18.6, 9.6, 13), with: .color(ink.accent))
            train.fill(.box(35.2, -17, 3, 5), with: .color(ink.deep))
            train.fill(.box(39.4, -17, 3, 5), with: .color(ink.deep))
            train.oceaniaPill(ink.roof, 32.4, -20.4, (13, 2.6))
            train.fill(.box(49, -16.4, 1.8, 3.6), with: .color(ink.ridge))
            let crank = [cos(spin) * 1.4, sin(spin) * 1.4]
            for wheel in [38.0, 45.0, 52.0] {
                train.disc(CGPoint(x: wheel, y: -2.6), 2.7, ink.ridge)
                train.disc(CGPoint(x: wheel, y: -2.6), 1.2, ink.stone)
            }
            train.oceaniaLine(ink.pale, 1, [38 + crank[0], -2.6 + crank[1]], [52 + crank[0], -2.6 + crank[1]])
        }

        private static func wagon(
            _ train: GraphicsContext, _ ink: NativeCountryInk, _ left: Double, _ spin: Double
        ) {
            train.oceania(
                ink.oceaniaSand, [left + 1, -12], [left + 4, -15.4, left + 7.4, -15],
                [left + 11, -16, left + 13.4, -12])
            train.oceania(ink.ridge, [left, -12.4], [left + 14.4, -12.4], [left + 11.4, -4.6], [left + 3, -4.6])
            train.fill(.box(left - 0.4, -13, 15.2, 1.6), with: .color(ink.mid))
            for rib in [4.2, 7.0, 9.8] {
                train.fill(.box(left + rib, -11.4, 0.9, 6.6), with: .color(ink.slope))
            }
            train.fill(.box(left + 0.6, -5, 16.6, 1.4), with: .color(ink.deep))
            for wheel in [3.4, 11.0] {
                let hub = train.oceaniaPlaced(CGPoint(x: left + wheel, y: -2.4), turn: spin)
                hub.disc(.zero, 2.4, ink.ridge)
                hub.fill(.box(-1.8, -0.45, 3.6, 0.9), with: .color(ink.stone))
            }
        }
    }
#endif
