#if os(iOS)
    import SwiftUI

    enum NativeAzerbaijanScene {
        static let city: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.sun(CGPoint(x: 98, y: 42), radius: 12, ink)
            brush.land(ink.slope, [(54, 119), (78, 104), (104, 97), (140, 88), (180, 82), (221, 76)])
            brush.land(brush.dim(ink.slope, 0.16), [(74, 119), (100, 108), (130, 103), (170, 98), (221, 92)])
            mosque(brush)
            brush.block(ink.pale, 184, 84, 40, 34)
            brush.courses(ink.roof, [(182.6, 82.6, 40), (182.6, 84, 40)])
            brush.panes(CGRect(x: 188, y: 90, width: 30, height: 9), columns: 5, rows: 1, arched: true)
        }

        private static func mosque(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink, sand = brush.sand
            brush.block(ink.pale, 186, 70, 20, 15)
            brush.panes(CGRect(x: 188.4, y: 73, width: 15, height: 7), columns: 4, rows: 1, arched: true, ink.ridge)
            brush.context.dome(196, base: 70, width: 20, height: 13, ink.mid)
            brush.shape(brush.shade(ink.mid), [(199, 70), (199.4, 60), (203.6, 63.4), (206, 70)])
            brush.drum(sand, (213, 84), 9, 42, top: 0.86)
            for top in [50.0, 54.4] { brush.band(brush.dim(sand, 0.22), (213, top), 8, 1.4) }
            brush.band(sand, (213, 57), 12.6, 3.4, sag: -0.8)
            brush.corbels(213, 60.6, 11, count: 5)
            brush.context.dome(213, base: 42.4, width: 8, height: 7, ink.mid)
            brush.line(ink.accent, 0.9, [(213, 35), (213, 32)])
        }

        static let tower: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            houses(brush)
            buttress(brush)
            let sand = brush.sand, rib = brush.dim(sand, 0.24)
            brush.drum(sand, (150, 118), 44, 84, top: 0.88)
            for row in 0..<14 {
                let top = 39 + Double(row) * 3.5, width = 39 + (top - 34) * 5.3 / 84
                brush.band(rib, (150, top), width, 1.4, sag: -0.8 - (90 - top) * 0.03)
            }
            for (left, top, width) in [
                (133.0, 93.0, 6.0), (143, 96, 8), (156, 92, 5), (136, 101, 5), (150, 104, 7), (161, 99, 5),
                (132, 108, 6), (157, 111, 6), (166, 107, 3),
            ] { brush.box(brush.dim(sand, 0.18), left, top, width, 1.2) }
            brush.band(brush.lit(sand, 0.45), (150, 33.4), 40, 2.8, sag: -2.4)
            for (left, top) in [(139.0, 46.0), (145.4, 56.6), (139.4, 67), (145.6, 77.6)] {
                brush.box(brush.lit(sand, 0.5), left - 0.8, top - 1, 4.2, 7.4)
                brush.box(ink.deep, left, top, 2.6, 5.8)
            }
            brush.ogee(brush.lit(sand, 0.5), 141, 118, 10.4, 15)
            brush.ogee(ink.deep, 141, 118, 7.4, 12.4)
            brush.tree(182, 118.6, 14, 21)
            brush.spindle(197, 119, 7, 27)
            brush.shrub(202, 119, 20, 9)
        }

        private static func buttress(_ brush: NativeEasternEuropeBrush) {
            let sand = brush.sand, tint = brush.dim(sand, 0.1)
            brush.shape(tint, [(160, 118), (160, 45), (180, 44), (185, 118)])
            brush.shape(brush.dim(sand, 0.34), [(173.6, 44.4), (180, 44), (185, 118), (176.6, 118)])
            for row in 0..<13 {
                let top = 48.6 + Double(row) * 3.5
                brush.box(brush.dim(sand, 0.4), 168, top, 12.2 + (top - 44) * 0.066, 1.2)
            }
            brush.shape(tint, [(178, 118), (178, 88), (192, 91), (193, 118)])
            brush.shape(brush.dim(sand, 0.34), [(187, 90), (192, 91), (193, 118), (187.6, 118)])
            brush.box(brush.lit(sand, 0.4), 159, 43.2, 21.6, 1.6)
        }

        private static func houses(_ brush: NativeEasternEuropeBrush) {
            let ink = brush.ink
            for (left, top, wide) in [(76.0, 95.0, 24.0), (101, 87, 26)] {
                brush.block(brush.lit(brush.sand, 0.2), left, top, wide, 118 - top)
                brush.box(brush.shade(ink.roof), left - 1.4, top - 1.6, wide + 2.8, 2)
                for part in 0..<3 {
                    let middle = left + wide * (0.2 + 0.3 * Double(part))
                    brush.arch(ink.ridge, middle, 118, 5, 9.4)
                    brush.arch(ink.deep, middle + 0.5, 118, 3.4, 7.6)
                }
                balcony(brush, CGRect(x: left + 3, y: top + 3, width: wide - 9, height: 8.4))
            }
            brush.block(brush.sand, 122, 100, 12, 18)
            brush.box(brush.dim(brush.sand, 0.3), 121, 98.6, 13, 1.8)
            brush.tree(99.6, 118.6, 11, 17)
        }

        private static func balcony(_ brush: NativeEasternEuropeBrush, _ frame: CGRect) {
            let ink = brush.ink
            brush.box(brush.shade(ink.roof), frame.minX, frame.minY, frame.width, frame.height)
            brush.panes(
                frame.insetBy(dx: 1.2, dy: 1.4).offsetBy(dx: 0, dy: -0.3), columns: 5, rows: 1, arched: true, ink.haze)
            brush.box(ink.roof, frame.minX - 1, frame.maxY - 1.8, frame.width + 2, 1.8)
            for side in [frame.minX + 1, frame.maxX - 2.6] {
                brush.shape(ink.ridge, [(side, frame.maxY), (side + 1.8, frame.maxY), (side + 0.8, frame.maxY + 2.4)])
            }
        }

        static let bay: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.box(ink.stone, 58, 117.4, 163, 1.6)
            brush.box(ink.ridge, 60, 119, 161, 3)
            context.water(top: 121, from: 8, ink)
            brush.ripples([(118, 124, 13), (160, 125.4, 16), (196, 123.4, 12), (40, 125, 8)])
            for left in stride(from: 66.0, to: 216, by: 15) { brush.box(ink.deep, left, 115.6, 1.6, 2.2) }
            context.ground(ink)
        }

        static func ferry(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 22 + 38 * travel, brush = NativeEasternEuropeBrush(context, ink).moved(left, 0)
            brush.puffs(16, 101, travel * 2.4, drift: -16)
            brush.shape(ink.ridge, [(14, 107), (14.8, 100), (20.4, 100), (20.8, 107)])
            brush.box(ink.pale, 14.6, 102, 6, 1.8)
            brush.box(ink.pale, 9, 106.4, 27, 5)
            brush.panes(CGRect(x: 11, y: 107.8, width: 15, height: 2), columns: 6, rows: 1)
            brush.box(ink.pale, 27, 101.8, 9.6, 5)
            brush.shape(ink.deep, [(29, 103), (36.8, 103), (37.6, 105.4), (29, 105.4)])
            brush.line(ink.ridge, 0.9, [(31, 101.8), (31, 96.6)])
            let radar = cos(travel * 26) * 2.6
            brush.line(ink.ridge, 1.4, [(31 - radar, 96.4), (31 + radar, 96.4)])
            brush.box(ink.stone, 4, 111, 38, 1)
            brush.box(ink.pale, 5, 112, 36, 5.4)
            brush.panes(CGRect(x: 7, y: 113.4, width: 32, height: 2.2), columns: 10, rows: 1)
            for boat in [10.4, 18.4] {
                brush.blob(ink.accent, [(boat, 109), (boat + 6, 109), (boat + 5, 111.4), (boat + 1, 111.4)])
            }
            brush.shape(ink.deep, [(0, 117), (3, 127.4), (43, 127.4), (50, 115.4), (41, 117)])
            brush.shape(ink.accent, [(0.9, 120), (1.6, 122.4), (45.8, 122.4), (47.3, 120)])
            brush.box(brush.shade(ink.roof), 2.8, 125.8, 41, 1.6)
            brush.wake(-14, 123.6, 15, travel * 18)
            brush.shape(ink.pale, [(43, 127.6), (47, 123.6 + sin(travel * 18) * 0.7), (50.4, 127.6)])
        }
    }
#endif
