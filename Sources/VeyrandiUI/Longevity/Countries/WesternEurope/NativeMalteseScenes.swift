#if os(iOS)
    import SwiftUI

    enum NativeMaltaScene {
        static let church: NativeCountryDrawing = { context, ink in
            let light = ink.westernEuropeSand, shade = light.mix(with: ink.mid, by: 0.35)
            for (left, top, width) in [(98.0, 78.0, 18.0), (116.0, 70.0, 16.0), (206.0, 66.0, 14.0)] {
                context.westernEuropeTower(
                    CGRect(x: left, y: top, width: width, height: 116 - top), light: ink.stone, shade: ink.slope)
                context.windows(
                    CGRect(x: left + 1, y: top + 3, width: width - 2, height: 20), columns: 3, rows: 2, ink.ridge)
            }
            context.westernEuropeTower(CGRect(x: 156, y: 42, width: 28, height: 18), light: light, shade: shade)
            context.arches(CGRect(x: 157, y: 45, width: 26, height: 13), count: 5, ink.ridge)
            context.fill(.box(154, 40.6, 32, 2.4), with: .color(ink.pale))
            context.dome(170, base: 41, width: 31, height: 21, ink.roof)
            context.fill(.box(167, 14, 6, 7), with: .color(ink.pale))
            context.dome(170, base: 14.4, width: 7, height: 4.4, ink.roof)
            context.westernEuropeTower(CGRect(x: 144, y: 60, width: 52, height: 54), light: light, shade: shade)
            context.westernEuropeShape(ink.pale, [(154, 62), (170, 52), (186, 62)])
            context.fill(.box(142, 60.6, 56, 2.2), with: .color(ink.pale))
            context.fill(.box(142, 82, 56, 2), with: .color(ink.pale))
            context.arches(CGRect(x: 163, y: 66, width: 14, height: 14), count: 1, ink.ridge)
            context.arches(CGRect(x: 161, y: 88, width: 18, height: 28), count: 1, ink.ridge)
            for left in [138.0, 188.0] {
                context.westernEuropeTower(CGRect(x: left, y: 48, width: 14, height: 66), light: light, shade: shade)
                context.arches(CGRect(x: left + 1.6, y: 52, width: 10.8, height: 13), count: 1, ink.deep)
                context.fill(.box(left - 1, 46.4, 16, 2), with: .color(ink.pale))
                context.fill(.box(left - 1, 70, 16, 2), with: .color(ink.pale))
                context.dome(left + 7, base: 46.6, width: 13, height: 9, ink.roof)
                context.disc(CGPoint(x: left + 7, y: 36.8), 1.2, ink.accent)
                context.disc(CGPoint(x: left + 7, y: 77), 3, ink.pale)
            }
        }

        static let bastion: NativeCountryDrawing = { context, ink in
            let light = ink.westernEuropeSand
            let boxes = [ink.leaf, ink.roof, ink.mid, ink.leaf]
            for (index, place) in [
                (86.0, 88.0, 17.0), (103.0, 80.0, 18.0), (121.0, 86.0, 16.0), (203.0, 82.0, 17.0),
            ].enumerated() {
                let (left, top, width) = place
                context.fill(.box(left, top, width, 112 - top), with: .color(index % 2 == 0 ? ink.pale : light))
                context.fill(.box(left, top, width, 1.8), with: .color(ink.stone))
                context.fill(.box(left + width / 2 - 3.8, top + 6, 7.6, 9.6), with: .color(boxes[index]))
                context.windows(
                    CGRect(x: left + width / 2 - 3.4, y: top + 7, width: 6.8, height: 5), columns: 2, rows: 1, ink.pale)
                context.fill(.box(left + width / 2 - 3, top + 15.6, 6, 1.4), with: .color(ink.stone))
                for side in [2.0, width - 4.6] {
                    context.fill(.box(left + side, top + 19, 2.6, 5), with: .color(ink.ridge))
                }
            }
            let wall = light.mix(with: ink.accent, by: 0.18)
            context.westernEuropeShape(wall, [(62, 122), (68, 102), (220, 102), (220, 122)])
            context.westernEuropeShape(light.mix(with: ink.mid, by: 0.4), [(62, 122), (68, 102), (92, 102), (98, 122)])
            context.fill(.box(66, 100.6, 154, 2.4), with: .color(ink.pale))
            for (left, top, width) in [
                (108.0, 107.0, 12.0), (128.0, 112.0, 14.0), (150.0, 107.6, 12.0), (172.0, 111.0, 14.0),
                (196.0, 108.0, 12.0),
            ] {
                context.fill(.box(left, top, width, 1.1), with: .color(ink.stone))
            }
            context.westernEuropeShape(ink.stone, [(65, 101), (68, 108), (74, 108), (78, 101)])
            context.westernEuropeTower(CGRect(x: 65, y: 87, width: 13, height: 14.4), light: light, shade: wall)
            context.fill(.box(69, 90, 3.4, 6), with: .color(ink.deep))
            context.fill(.box(63.6, 85.6, 15.8, 2), with: .color(ink.pale))
            context.dome(71.5, base: 85.8, width: 13, height: 8, ink.stone)
            context.disc(CGPoint(x: 71.5, y: 77.4), 1.2, ink.stone)
        }

        static let harbour: NativeCountryDrawing = { context, ink in
            context.water(top: 117, from: 20, ink)
            context.ground(ink)
        }

        static func luzzu(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 38 + 102 * travel, y: 127.4 + sin(travel * 14) * 0.7)
            let hull: [(Double, Double)] = [
                (-2, -15), (1.4, -15), (4, -9.4), (14, -7.4), (28, -7.6), (38, -10), (42, -17), (45, -17), (44, -8),
                (39, -1.6), (33, 0), (10, 0), (3, -1.8), (-1, -7),
            ]
            local.fill(.box(10, -13, 11, 6), with: .color(ink.pale))
            local.fill(.box(8.6, -14.6, 14, 2), with: .color(ink.roof))
            local.fill(.box(12, -11.4, 3, 3), with: .color(ink.deep))
            local.fill(.box(16.4, -11.4, 3, 3), with: .color(ink.deep))
            local.westernEuropeCurve(ink.accent, hull)
            var paint = local
            paint.clip(to: .westernEuropeCurve(hull))
            for (rise, color) in [(-6.0, ink.leaf), (-3.6, ink.roof), (-1.4, ink.deep)] {
                paint.westernEuropeLine(color, 2.2, [(-4, rise - 3), (6, rise), (34, rise), (46, rise - 4)])
            }
            local.fill(Path(ellipseIn: CGRect(x: 36, y: -11, width: 4.6, height: 3)), with: .color(ink.pale))
            local.disc(CGPoint(x: 38.6, y: -9.5), 1, ink.deep)
        }
    }
#endif
