#if os(iOS)
    import SwiftUI

    enum NativeDenmarkScene {
        static let spire: NativeCountryDrawing = { context, ink in
            context.cloud(70, 40, width: 24, ink)
            context.westernEuropeTower(
                CGRect(x: 118, y: 46, width: 20, height: 40), light: ink.roof,
                shade: ink.roof.mix(with: ink.deep, by: 0.25))
            context.arches(CGRect(x: 122, y: 52, width: 12, height: 14), count: 2, ink.deep)
            context.fill(.box(116, 44, 24, 2.4), with: .color(ink.pale))
            context.westernEuropeShape(ink.ridge, [(119, 44), (127, 10), (129, 10), (137, 44)])
            for index in 0..<5 {
                let top = 15 + Double(index) * 6.4, half = 1.8 + (top - 10) * 0.25
                context.westernEuropeLine(ink.accent, 1.6, [(128 - half, top + 2.8), (128 + half, top - 0.6)])
            }
            context.disc(CGPoint(x: 128, y: 9), 2.2, ink.accent)
        }

        static let harbour: NativeCountryDrawing = { context, ink in
            let paint = [
                ink.westernEuropeSand, ink.roof, ink.slope, ink.accent.mix(with: ink.pale, by: 0.35), ink.pale,
                ink.westernEuropeMeadow, ink.roof.mix(with: ink.pale, by: 0.45), ink.stone,
            ]
            let places = [
                (62.0, 34.0, 17.0), (79.0, 46.0, 19.0), (98.0, 40.0, 17.0), (115.0, 52.0, 21.0), (136.0, 43.0, 18.0),
                (154.0, 55.0, 22.0), (176.0, 46.0, 20.0), (196.0, 52.0, 24.0),
            ]
            for (index, place) in places.enumerated() {
                let (left, height, width) = place, top = 114 - height
                let roof = index % 2 == 0 ? ink.roof.mix(with: ink.deep, by: 0.3) : ink.ridge
                context.fill(.box(left, top, width, height), with: .color(paint[index]))
                context.westernEuropeShape(
                    roof, [(left, top), (left + 2.4, top - 9), (left + width - 2.4, top - 9), (left + width, top)])
                context.fill(.box(left + width / 2 - 2.6, top - 7, 5.2, 6), with: .color(paint[index]))
                context.fill(.box(left + width / 2 - 1.4, top - 5.6, 2.8, 4), with: .color(ink.deep))
                context.fill(.box(left + width - 5.4, top - 12.6, 2.6, 5), with: .color(ink.stone))
                let rows = Int((height - 12) / 9)
                context.windows(
                    CGRect(x: left + 1, y: top + 1.4, width: width - 2, height: Double(rows) * 9),
                    columns: 3, rows: rows, index == 1 || index == 2 ? ink.pale : ink.ridge)
                context.fill(.box(left + 2, 105, width - 4, 9), with: .color(ink.deep))
                context.fill(
                    .box(left + 1, 103.6, width - 2, 2.4), with: .color(index % 2 == 0 ? ink.pale : ink.accent))
            }
        }

        static let quay: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(ink.stone, [(34, 122), (46, 113), (220, 113), (220, 122)])
            context.water(top: 118, from: 22, ink)
            context.ground(ink)
        }

        static func ketch(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 32 + 96 * travel, y: 128 + sin(travel * 13) * 0.7)
            local.westernEuropeLine(ink.deep, 1.3, [(15, -6), (15, -36)])
            local.westernEuropeLine(ink.deep, 1.3, [(32, -6), (32, -42)])
            local.westernEuropeLine(ink.deep, 1, [(44, -8), (54, -11)])
            local.westernEuropeShape(ink.pale, [(14, -10), (1, -11), (4, -25), (14, -31)])
            local.westernEuropeShape(ink.pale, [(31, -10), (18, -11), (20, -29), (31, -37)])
            local.westernEuropeShape(ink.stone, [(33.6, -40), (43, -12), (33.6, -11)])
            local.westernEuropeShape(ink.pale, [(36, -38), (53, -12), (45, -12.6)])
            local.westernEuropeShape(
                ink.accent, [(-2, -10), (4, -8), (38, -8), (47, -11), (44, -3.4), (39, 0), (6, 0), (0, -4)])
            local.westernEuropeShape(ink.deep, [(-1, -5), (45, -5), (43.6, -3), (39, 0), (6, 0), (0, -4)])
        }
    }

    enum NativeBelgiumScene {
        static let belfry: NativeCountryDrawing = { context, ink in
            let light = ink.westernEuropeSand, shade = light.mix(with: ink.mid, by: 0.4)
            context.westernEuropeTower(CGRect(x: 106, y: 86, width: 88, height: 30), light: light, shade: shade)
            context.westernEuropeShape(ink.ridge, [(104, 86), (110, 77), (190, 77), (196, 86)])
            context.arches(CGRect(x: 108, y: 91, width: 84, height: 15), count: 10, ink.ridge)
            context.westernEuropeTower(CGRect(x: 134, y: 54, width: 32, height: 62), light: light, shade: shade)
            context.arches(CGRect(x: 139, y: 60, width: 22, height: 17), count: 2, ink.ridge)
            context.arches(CGRect(x: 137, y: 82, width: 26, height: 12), count: 3, ink.ridge)
            context.westernEuropeTower(CGRect(x: 137, y: 34, width: 26, height: 21), light: light, shade: shade)
            context.arches(CGRect(x: 140, y: 38, width: 20, height: 14), count: 3, ink.ridge)
            for (left, top) in [(132.6, 53.0), (163.4, 53.0), (136.0, 34.0), (160.6, 34.0)] {
                context.fill(.box(left, top - 5, 3.6, 9), with: .color(light))
                context.westernEuropeShape(
                    ink.ridge, [(left - 0.6, top - 5), (left + 1.8, top - 12), (left + 4.2, top - 5)])
            }
            context.westernEuropeTower(CGRect(x: 141, y: 12, width: 18, height: 23), light: light, shade: shade)
            context.arches(CGRect(x: 142, y: 15, width: 16, height: 18), count: 3, ink.deep)
            context.fill(.box(139.6, 11, 20.8, 2), with: .color(ink.mid))
            context.westernEuropeBattlement(CGRect(x: 140, y: 7.4, width: 20, height: 4), count: 5, light)
            context.disc(CGPoint(x: 150, y: 56), 4.6, ink.accent)
            context.disc(CGPoint(x: 150, y: 56), 3, ink.pale)
        }

        static let houses: NativeCountryDrawing = { context, ink in
            let brick = ink.roof, dark = ink.roof.mix(with: ink.deep, by: 0.25)
            for (index, place) in [
                (56.0, 100.0, 15.0), (71.0, 90.0, 17.0), (88.0, 96.0, 16.0), (174.0, 92.0, 17.0), (191.0, 84.0, 18.0),
                (209.0, 94.0, 16.0),
            ].enumerated() {
                let wall = [ink.pale, brick, ink.stone, dark, ink.pale, brick][index]
                house(&context, ink, CGRect(x: place.0, y: place.1, width: place.2, height: 116 - place.1), wall)
            }
            context.fill(.box(119, 98, 2.4, 18), with: .color(ink.deep))
            context.westernEuropeCurve(
                ink.leaf, [(120, 82), (130, 88), (133, 104), (128, 111), (120, 106), (112, 111), (107, 103), (110, 88)])
        }

        private static func house(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, _ wall: Color
        ) {
            context.fill(Path(frame), with: .color(wall))
            for step in 0..<4 {
                let inset = Double(step) * frame.width * 0.12
                context.fill(
                    .box(frame.minX + inset, frame.minY - Double(step) * 3 - 3, frame.width - inset * 2, 3.4),
                    with: .color(wall))
            }
            let glass = wall == ink.pale || wall == ink.stone ? ink.ridge : ink.pale
            context.fill(.box(frame.midX - 1.3, frame.minY - 6.6, 2.6, 4), with: .color(glass))
            context.windows(
                CGRect(x: frame.minX + 1, y: frame.minY + 0.6, width: frame.width - 2, height: 9), columns: 3, rows: 1,
                glass)
            context.fill(.box(frame.minX + 2.6, 107, 4, 9), with: .color(ink.deep))
            context.fill(.box(frame.minX + 8.6, 107, 4.4, 5), with: .color(glass))
        }

        static let canal: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(ink.slope, [(30, 124), (44, 114), (220, 114), (220, 124)])
            for index in 0..<11 {
                context.fill(.box(52 + Double(index) * 15.6, 116, 8, 0.9), with: .color(ink.mid))
            }
            context.water(top: 119, from: 20, ink)
            context.ground(ink)
        }

        static func swan(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 34 + 104 * travel, y: 127.4 + sin(travel * 16) * 0.6)
            local.scaleBy(x: 1.15, y: 1.15)
            var neck = Path()
            neck.move(to: CGPoint(x: 18, y: -4))
            neck.addCurve(
                to: CGPoint(x: 22, y: -20), control1: CGPoint(x: 27, y: -11), control2: CGPoint(x: 15, y: -16))
            local.stroke(neck, with: .color(ink.pale), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            local.westernEuropeCurve(ink.pale, [(20.4, -21), (24, -22.4), (26.6, -20.4), (25, -18.4), (21, -18)])
            local.westernEuropeShape(ink.accent, [(25.4, -21.2), (30.4, -18.6), (25.4, -18.4)])
            local.disc(CGPoint(x: 24.4, y: -20.6), 0.8, ink.deep)
            local.westernEuropeCurve(
                ink.pale, [(-3.6, -9.6), (3, -9), (12, -10), (19, -7), (20.6, -3), (15, 0), (4, 0), (-1, -4)])
            local.westernEuropeCurve(ink.stone, [(-3, -8), (4, -8), (12, -8), (15, -5), (9, -2.6), (2, -3)])
            local.westernEuropeCurve(ink.pale, [(-4, -10), (4, -10.4), (12, -9.4), (12.6, -7), (5, -5.4), (-0.6, -7)])
        }
    }

    enum NativeNetherlandsScene {
        static let polder: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 96, y: 50), radius: 14, ink)
            context.westernEuropeShape(ink.slope, [(40, 118), (56, 109), (220, 109), (220, 118)])
            context.fill(.box(66, 92, 7, 18), with: .color(ink.slope))
            context.westernEuropeShape(ink.slope, [(65, 92), (69.5, 74), (74, 92)])
            context.fill(.box(73, 100, 12, 10), with: .color(ink.slope))
            for (index, left) in [93.0, 111.0].enumerated() {
                let top = 96.0 - Double(index) * 4, wall = ink.leaf.mix(with: ink.deep, by: 0.25)
                context.fill(.box(left, top, 16, 114 - top), with: .color(wall))
                context.westernEuropeShape(wall, [(left, top), (left + 8, top - 10), (left + 16, top)])
                context.westernEuropeLine(
                    ink.pale, 1.4, [(left - 1, top + 0.6), (left + 8, top - 10.6), (left + 17, top + 0.6)])
                context.windows(
                    CGRect(x: left + 0.6, y: top + 2, width: 14.8, height: 8), columns: 3, rows: 1, ink.pale)
                context.fill(.box(left + 6, top + 10.6, 4, 12), with: .color(ink.pale))
            }
        }

        static let mill: NativeCountryDrawing = { context, ink in
            let wood = ink.leaf.mix(with: ink.deep, by: 0.25)
            let thatch = ink.westernEuropeBrown, shade = ink.westernEuropeTar
            context.westernEuropeShape(ink.roof, [(146, 116), (148, 94), (180, 94), (182, 116)])
            context.westernEuropeShape(
                ink.roof.mix(with: ink.deep, by: 0.25), [(168, 94), (180, 94), (182, 116), (169, 116)])
            context.windows(CGRect(x: 148, y: 98, width: 32, height: 8), columns: 4, rows: 1, ink.pale)
            context.fill(.box(159, 106, 7, 10), with: .color(ink.deep))
            context.westernEuropeShape(thatch, [(148, 92), (154, 56), (174, 56), (180, 92)])
            context.westernEuropeShape(shade, [(167, 56), (174, 56), (180, 92), (169, 92)])
            for (left, top) in [(156.0, 80.0), (161.0, 66.0), (171.4, 80.0)] {
                context.fill(.box(left, top, 3.6, 5), with: .color(ink.pale))
            }
            context.fill(.box(138, 91, 52, 2.6), with: .color(wood))
            context.fill(.box(138, 85, 52, 1), with: .color(ink.mid))
            for index in 0..<14 {
                context.fill(.box(138 + Double(index) * 3.92, 85, 1, 6.6), with: .color(ink.mid))
            }
            for (high, low) in [(141.0, 148.0), (187.0, 180.0)] {
                context.westernEuropeLine(wood, 1.4, [(high, 93), (low, 104)])
            }
            context.westernEuropeCurve(
                wood, [(151, 57), (152, 49), (159, 43), (170, 43), (176, 49), (177, 57), (164, 58.6)])
        }

        static let tulips: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(ink.mid, [(28, 124), (42, 114), (220, 114), (220, 124)])
            context.westernEuropeShape(ink.leaf, [(12, 132), (52, 118), (220, 118), (220, 132)])
            let rows = [ink.roof, ink.accent, ink.pale]
            for index in 0..<15 {
                let left = 24 + Double(index) * 17, top = 150 + (left - 150) * 0.72
                context.westernEuropeShape(
                    rows[index % 3], [(left, 130), (left + 9.4, 130), (top + 6.8, 119.4), (top, 119.4)])
            }
            context.ground(ink)
        }

        static func sails(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var wheel = context
            wheel.translateBy(x: 164, y: 51)
            wheel.rotate(by: .degrees(45 + 300 * (travel - 1)))
            for quarter in 0..<4 {
                var blade = wheel
                blade.rotate(by: .degrees(Double(quarter) * 90))
                blade.fill(.box(0.6, -41, 8, 32), with: .color(ink.pale))
                blade.fill(.box(-3.4, -41, 3, 32), with: .color(ink.stone))
                for step in 0..<7 {
                    blade.fill(.box(-3.4, -41 + Double(step) * 5.3, 12, 0.9), with: .color(ink.ridge))
                }
                blade.fill(.box(7.8, -41, 0.9, 32.6), with: .color(ink.ridge))
                blade.fill(.box(-0.9, -42, 1.8, 42), with: .color(ink.deep))
            }
            wheel.disc(.zero, 3, ink.accent)
        }
    }
#endif
