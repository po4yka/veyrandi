#if os(iOS)
    import SwiftUI

    enum NativeSingaporeScene {
        static let garden: NativeCountryDrawing = { context, ink in

            context.eastAsiaFill(
                ink.eastAsiaGrove, .eastAsiaLand([(48, 122), (66, 109), (90, 102), (130, 90), (220, 86)], floor: 122))
            rainTree(&context, ink, CGPoint(x: 160, y: 82), 74)
            rainTree(&context, ink, CGPoint(x: 214, y: 86), 56)
            for (center, base, width) in [(88.0, 110.0, 20.0), (62.0, 116.0, 14.0)] {
                context.eastAsiaShrub(center, base: base, width: width, ink)
            }
        }

        private static func rainTree(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint, _ width: Double
        ) {
            for reach in [-0.34, -0.16, 0.08, 0.32] {
                context.eastAsiaLine(
                    ink.deep,
                    [
                        (foot.x, foot.y), (foot.x + reach * width * 0.3, foot.y - width * 0.22),
                        (foot.x + reach * width, foot.y - width * 0.42),
                    ], width: 2)
            }
            for (shift, lift, share) in [(-0.3, 0.38, 0.46), (0.3, 0.4, 0.46), (-0.02, 0.5, 0.6)] {
                let center = foot.x + shift * width, base = foot.y - lift * width, reach = share * width
                context.eastAsiaFill(ink.eastAsiaGrove, .eastAsiaPad(center, base + 1.6, reach, width * 0.17))
                context.eastAsiaFill(
                    ink.leaf, .eastAsiaPad(center - reach * 0.06, base - width * 0.02, reach * 0.8, width * 0.13))
            }
        }

        static let houses: NativeCountryDrawing = { context, ink in
            for (index, tint) in [ink.leaf, ink.accent, ink.mid, ink.roof, ink.accent].enumerated() {
                let corner = CGPoint(x: 98 + Double(index) * 25, y: index.isMultiple(of: 2) ? 72 : 67)
                let wall = ink.pale.mix(with: tint, by: index == 2 ? 0.24 : 0.46)
                upper(&context, ink, corner, wall)
                lower(&context, ink, Double(corner.x), wall)
            }
        }

        private static func upper(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ corner: CGPoint, _ wall: Color
        ) {
            let left = Double(corner.x), top = Double(corner.y), dark = ink.roof.mix(with: ink.deep, by: 0.25)
            context.eastAsiaFill(
                ink.roof, .polygon([(left, top), (left + 1.4, top - 10), (left + 23.6, top - 10), (left + 25, top)]))
            for rib in 0..<6 { context.eastAsiaFill(dark, .box(left + 2.4 + Double(rib) * 3.9, top - 9, 0.9, 8)) }
            context.eastAsiaFill(dark, .box(left + 0.6, top - 11, 23.8, 1.6))
            context.eastAsiaFill(wall, .box(left, top, 25, 112 - top))
            context.eastAsiaFill(ink.pale, .box(left, top, 25, 2), .box(left, 91.6, 25, 1.2), .box(left, 94.4, 25, 1.8))
            for dentil in 0..<8 {
                context.eastAsiaFill(ink.pale, .box(left + 1 + Double(dentil) * 3.1, top + 2, 1.5, 1.4))
            }
            for tile in 0..<7 {
                context.eastAsiaFill(
                    tile.isMultiple(of: 2) ? ink.leaf : ink.roof, .box(left + 2.4 + Double(tile) * 3, 92.8, 1.8, 1.4))
            }
            for window in 0..<3 {
                let place = left + 3.2 + Double(window) * 6.4, sill = 89.6
                context.eastAsiaFill(ink.pale, .eastAsiaArch(place - 0.6, top + 5, 6.4, sill - top - 4))
                context.eastAsiaFill(
                    ink.accent.mix(with: ink.pale, by: 0.3), .eastAsiaArch(place + 0.4, top + 6, 4.4, 3.6))
                context.eastAsiaFill(
                    ink.ridge, .box(place + 2.2, top + 6, 0.8, 3.6), .box(place + 0.4, top + 10, 4.4, sill - top - 10))
                context.eastAsiaFill(
                    ink.leaf, .box(place + 0.4, top + 10, 1.7, sill - top - 10),
                    .box(place + 3.1, top + 10, 1.7, sill - top - 10))
            }
            for pilaster in [left, left + 23] {
                context.eastAsiaFill(ink.pale, .box(pilaster, top, 2, 112 - top))
                context.eastAsiaFill(ink.stone, .box(pilaster - 0.4, top + 4, 2.8, 1), .box(pilaster - 0.4, 97, 2.8, 1))
            }
        }

        private static func lower(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ left: Double, _ wall: Color
        ) {
            context.eastAsiaFill(ink.pale, .eastAsiaArch(left + 2.8, 96.6, 19.4, 15.4))
            context.eastAsiaFill(ink.deep, .eastAsiaArch(left + 4, 97.8, 17, 14.2))
            context.eastAsiaFill(wall.mix(with: ink.deep, by: 0.3), .box(left + 5.6, 101, 13.8, 11))
            context.eastAsiaFill(
                ink.accent.mix(with: ink.pale, by: 0.5), .box(left + 9, 102.4, 3, 9.6), .box(left + 13, 102.4, 3, 9.6))
            context.eastAsiaFill(ink.pale, .box(left + 6.2, 103, 1.9, 5), .box(left + 16.9, 103, 1.9, 5))
            context.eastAsiaFill(ink.roof, .box(left + 8.6, 101, 7.8, 1))
        }
    }

    extension NativeSingaporeScene {
        static let quay: NativeCountryDrawing = { context, ink in
            travellerPalm(&context, ink, CGPoint(x: 70, y: 112))
            context.eastAsiaFill(ink.stone, .polygon([(40, 122), (46, 112), (220, 112), (220, 122)]))
            for joint in 0..<17 { context.eastAsiaFill(ink.eastAsiaDusk, .box(52 + Double(joint) * 10, 113, 0.8, 5)) }
            context.eastAsiaFill(ink.pale, .box(45, 111, 175, 1.8))
            context.eastAsiaFill(ink.haze, .polygon([(112, 112), (136, 112), (140, 118.6), (108, 118.6)]))
            for step in 0..<3 {
                let place = Double(step)
                context.eastAsiaFill(ink.mid, .box(111 - place * 1.2, 113.6 + place * 1.8, 26 + place * 2.4, 0.9))
            }
            for bollard in [84.0, 100, 150, 178, 206] {
                context.eastAsiaFill(ink.deep, .box(bollard, 108.6, 2.2, 3), .box(bollard - 0.6, 108, 3.4, 1.1))
            }
            context.water(top: 118, from: 20, ink)
            context.ground(ink)
        }

        static func bumboat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 38 + 112 * travel, y: 0.6 * sin(travel * 20))
            local.eastAsiaRipples([(-20, 124.8, 17), (-30, 127.2, 22), (-12, 122.4, 8), (10, 128, 30)], ink.pale)
            for post in [6.0, 13, 20, 27, 34] { local.eastAsiaFill(ink.deep, .box(post, 108, 1.1, 10)) }
            local.eastAsiaFill(
                ink.accent, .eastAsiaSoft([(1, 109.4), (4, 105.8), (20, 105), (36, 105.8), (40, 109.4), (20, 108.8)]))
            local.eastAsiaFill(ink.roof, .box(3.6, 108.2, 33, 1))
            local.eastAsiaFill(ink.pale, .box(6, 114, 29, 5))
            for bench in 0..<4 { local.eastAsiaFill(ink.roof, .box(8.6 + Double(bench) * 7, 114.8, 3.6, 1.6)) }
            local.eastAsiaFill(
                ink.roof,
                .eastAsiaSoft([
                    (-1, 112.6), (4, 115.6), (12, 118), (34, 118), (43, 114.6), (52, 109.6), (50, 119), (44, 126.6),
                    (24, 128), (6, 126.8), (0, 121),
                ]))
            local.eastAsiaLine(ink.accent, [(1.4, 116.6), (12, 120), (34, 120), (47, 114.6)], width: 1.8)
            local.eastAsiaLine(ink.leaf, [(2.6, 119.6), (12, 122.4), (34, 122.4), (46.6, 118)], width: 1.1)
            for tyre in [10.0, 19, 28, 37] {
                local.disc(CGPoint(x: tyre, y: 123.2), 2.2, ink.deep)
                local.disc(CGPoint(x: tyre, y: 123.2), 0.9, ink.roof)
            }
            local.disc(CGPoint(x: 45.4, y: 118.2), 2.1, ink.pale)
            local.disc(CGPoint(x: 46, y: 118.2), 1, ink.deep)
        }

        private static func travellerPalm(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ foot: CGPoint) {
            context.eastAsiaFill(
                ink.deep,
                .polygon([
                    (foot.x - 1.8, foot.y), (foot.x - 1.2, foot.y - 12), (foot.x + 1.2, foot.y - 12),
                    (foot.x + 1.8, foot.y),
                ]))
            for leaf in 0..<9 {
                let angle = .pi * (0.06 + 0.88 * Double(leaf) / 8), reach = 29.0
                let across = cos(angle), rise = sin(angle), base = foot.y - 10
                let tip = (foot.x - across * reach, base - rise * reach)
                let root = (foot.x - across * reach * 0.38, base - rise * reach * 0.38)
                let middle = (foot.x - across * reach * 0.7, base - rise * reach * 0.7)
                context.eastAsiaLine(ink.eastAsiaGrove, [(foot.x, base), root], width: 1.4)
                context.eastAsiaFill(ink.leaf, .polygon([root, (middle.0 - rise * 3.4, middle.1 + across * 3.4), tip]))
                context.eastAsiaFill(
                    ink.eastAsiaGrove, .polygon([root, (middle.0 + rise * 3.4, middle.1 - across * 3.4), tip]))
            }
        }
    }
#endif
