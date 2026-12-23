#if os(iOS)
    import SwiftUI

    enum NativeGuatemalaScene {
        static let volcano: NativeCountryDrawing = { context, ink in
            context.americasShape(
                ink.slope,
                [
                    (20, 132), (46, 112), (70, 92), (88, 74), (102, 57), (112, 42), (120, 29), (126, 24), (131, 25.4),
                    (136, 23), (142, 28), (151, 41), (163, 57), (178, 73), (196, 88), (222, 104), (222, 132),
                ])
            context.americasShape(
                ink.mid,
                [
                    (131, 25.4), (136, 23), (142, 28), (151, 41), (163, 57), (178, 73), (196, 88), (222, 104),
                    (222, 132),
                    (150, 132), (146, 90), (140, 70), (142, 50), (134, 38),
                ])
            for gully: NativeAmericasPoints in [
                [(122, 32), (118, 48), (108, 62), (114, 56), (123, 46)],
                [(128, 34), (128, 52), (120, 72), (127, 64), (132, 48)],
                [(100, 66), (90, 82), (76, 96), (88, 90), (99, 78)],
            ] { context.americasShape(ink.stone, gully) }
            context.americasShape(ink.ridge, [(144, 36), (152, 50), (166, 68), (160, 68), (150, 56)])
            context.americasCloud(ink.haze, 62, base: 58, width: 34)
            context.americasCloud(ink.pale, 172, base: 50, width: 34)
            context.americasFoliage(ink.leaf, ink.americasLeafShade, [(56, 114, 13), (68, 108, 15)], floor: 126)
            context.americasFoliage(
                ink.leaf, ink.americasLeafShade, [(128, 100, 14), (140, 97, 16), (156, 98, 16), (171, 99, 15)],
                floor: 112)
            context.americasShape(ink.haze, [(118, 132), (142, 114), (158, 114), (182, 132)])
            for (near, far, wall) in [(120.0, 141.0, ink.americasSand), (180.0, 159.0, ink.pale)] {
                context.americasShape(wall, [(near, 102), (far, 107), (far, 115), (near, 130)])
                context.americasShape(ink.roof, [(near, 97), (far, 104.6), (far, 107.4), (near, 102.6)])
                for part in [0.42, 0.68] {
                    let place = near + (far - near) * part, size = 6 - part * 4
                    context.americasBox(ink.ridge, place - 1.2, 107 + part * 1.6, 2.4, size + 2)
                }
            }
        }

        static let arch: NativeCountryDrawing = { context, ink in
            let wall = ink.accent.mix(with: ink.pale, by: 0.34),
                shade = ink.americasWood.mix(with: ink.accent, by: 0.35)
            house(&context, ink, frame: CGRect(x: 74, y: 88, width: 42, height: 38), wall: ink.americasSand)
            house(&context, ink, frame: CGRect(x: 186, y: 84, width: 40, height: 42), wall: ink.pale)
            var front = Path.box(108, 62, 84, 64)
            front.move(to: CGPoint(x: 122, y: 126))
            front.addLine(to: CGPoint(x: 122, y: 105))
            front.addArc(
                center: CGPoint(x: 150, y: 105), radius: 28, startAngle: .degrees(180), endAngle: .degrees(0),
                clockwise: false)
            front.addLine(to: CGPoint(x: 178, y: 126))
            front.closeSubpath()
            context.fill(front, with: .color(wall), style: FillStyle(eoFill: true))
            var inner = Path()
            inner.move(to: CGPoint(x: 178, y: 126))
            inner.addLine(to: CGPoint(x: 178, y: 105))
            inner.addArc(
                center: CGPoint(x: 150, y: 105), radius: 28, startAngle: .degrees(0), endAngle: .degrees(-100),
                clockwise: true)
            inner.addArc(
                center: CGPoint(x: 144, y: 106), radius: 27, startAngle: .degrees(-86), endAngle: .degrees(0),
                clockwise: false)
            inner.addLine(to: CGPoint(x: 171, y: 126))
            inner.closeSubpath()
            context.fill(inner, with: .color(shade))
            var band = Path()
            band.addArc(
                center: CGPoint(x: 150, y: 105), radius: 29.4, startAngle: .degrees(180), endAngle: .degrees(0),
                clockwise: false)
            context.stroke(band, with: .color(ink.pale), lineWidth: 2.4)
            trim(&context, ink, shade: shade)
            turret(&context, ink, wall: wall, shade: shade)
        }

        private static func trim(_ context: inout GraphicsContext, _ ink: NativeCountryInk, shade: Color) {
            for (left, top, width) in [(105.0, 59.6, 90.0), (107.0, 72.4, 86.0)] {
                context.americasBox(ink.pale, left, top, width, 2.6)
                context.americasBox(shade, left + 1, top + 2.6, width - 2, 0.9)
            }
            for left in [108.0, 187.0] {
                context.americasBox(ink.pale, left, 75, 5, 51)
                context.americasBox(ink.stone, left - 1, 101, 7, 2.6)
                context.americasBox(ink.stone, left - 1, 122, 7, 4)
            }
            for index in 0..<4 {
                let left = 116 + Double(index) * 20 + (index > 1 ? 2.4 : 0)
                context.americasBox(ink.pale, left - 1.2, 63.4, 9.4, 8)
                context.americasBox(ink.ridge, left, 64.6, 7, 6.8)
            }
        }

        private static func turret(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, wall: Color, shade: Color
        ) {
            context.americasShape(wall, [(132, 60), (138, 54), (162, 54), (168, 60)])
            context.americasBox(wall, 139, 35, 22, 21)
            context.americasBox(shade, 156, 35, 5, 21)
            for left in [138.4, 153.6] { context.americasBox(ink.pale, left, 35, 2.4, 21) }
            context.americasBox(ink.pale, 136.6, 33, 26.8, 2.8)
            context.disc(CGPoint(x: 147.4, y: 45), 6, ink.pale)
            context.disc(CGPoint(x: 147.4, y: 45), 4.8, ink.haze)
            context.americasLine(ink.deep, 1, [(147.4, 41.6), (147.4, 45), (150, 46.4)])
            context.americasBox(wall, 142, 27, 16, 6)
            context.arches(CGRect(x: 143, y: 27, width: 14, height: 6), count: 3, ink.ridge)
            context.americasBox(ink.pale, 140.6, 25.4, 18.8, 1.8)
            context.dome(150, base: 25.4, width: 17, height: 9.6, ink.accent)
            context.americasShape(shade, [(152, 16.4), (156, 19.6), (158.4, 25.4), (154, 25.4), (153.6, 20)])
            context.americasBox(ink.pale, 149.2, 11, 1.6, 5)
            for left in [111.0, 184.0] {
                context.americasShape(
                    ink.pale, [(left, 59.6), (left + 1, 54), (left + 2.5, 51), (left + 4, 54), (left + 5, 59.6)])
            }
        }

        private static func house(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, frame: CGRect, wall: Color
        ) {
            let left = frame.minX, top = frame.minY, width = frame.width
            context.americasBox(wall, left, top, width, frame.height)
            context.americasBox(ink.americasSandShade, left, frame.maxY - 7, width, 7)
            context.americasShape(
                ink.roof,
                [
                    (left - 3, top + 1.6), (left + 3, top - 8), (left + width + 2, top - 8),
                    (left + width + 2, top + 1.6),
                ])
            for offset in stride(from: 2.0, to: width, by: 4.4) {
                context.americasLine(
                    ink.americasSandShade, 0.9, [(left + offset + 1.6, top - 7.4), (left + offset, top + 1)])
            }
            for offset in [5.0, 17.6, 30.2] {
                context.americasBox(ink.pale, left + offset - 1.2, top + 6.4, 9.4, 17)
                context.americasBox(ink.deep, left + offset, top + 7.6, 7, 14)
                for bar in [2.0, 4.4] { context.americasBox(ink.slope, left + offset + bar, top + 7.6, 0.8, 14) }
                context.americasBox(ink.stone, left + offset - 1.8, top + 22.4, 10.6, 1.8)
            }
        }

        static let street: NativeCountryDrawing = { context, ink in
            context.americasLand(ink.stone, [(30, 132), (62, 125.4), (104, 124.6), (222, 124.6)])
            context.americasBox(ink.pale, 74, 124.2, 40, 1.4)
            context.americasBox(ink.pale, 184, 124.2, 38, 1.4)
            for (left, top) in [
                (66.0, 127.0), (88.0, 126.6), (104.0, 127.4), (128.0, 126.6), (146.0, 127.4), (168.0, 126.6),
                (190.0, 127.4), (206.0, 126.8),
            ] {
                context.americasPill(ink.slope, left, top, 8, 1.2)
            }
            context.ground(ink)
        }

        static let bus: NativeCountryTravel = { context, ink, travel in
            let distance = 62 * travel
            let local = context.americasPlaced(CGPoint(x: 14 + distance, y: 129))
            for (left, width, color) in [(8.0, 9.0, ink.leaf), (18.0, 7.0, ink.pale), (26.0, 10.0, ink.americasSand)] {
                local.americasBox(color, left, -37, width, 5)
            }
            local.americasLine(ink.ridge, 0.9, [(5, -30.6), (5, -33.6), (40, -33.6), (40, -30.6)])
            local.americasShape(ink.roof, [(1, -7), (0, -28), (2.4, -31), (40, -31), (43, -28), (43.6, -7)])
            local.americasShape(ink.roof, [(43, -17.6), (51, -16.4), (54.4, -13), (54.4, -6), (43, -6)])
            local.americasBox(ink.pale, 0.6, -28, 42.4, 1.4)
            for index in 0..<6 { local.americasBox(ink.deep, 3 + Double(index) * 5.8, -25.4, 4.6, 6.6) }
            local.americasShape(ink.deep, [(38.2, -25.4), (42.4, -25.4), (43, -18.8), (38.2, -18.8)])
            local.americasBox(ink.accent, 0.4, -17, 43, 3)
            local.americasBox(ink.leaf, 0.6, -13.4, 53.6, 2.4)
            local.americasBox(ink.pale, 0.8, -10.4, 53.4, 1.2)
            local.americasBox(ink.accent, 44.4, -15.4, 6.6, 1.2)
            local.americasBox(ink.pale, 53, -13, 2.4, 6.4)
            local.disc(CGPoint(x: 52, y: -10.4), 1.5, ink.haze)
            local.americasBox(ink.stone, 51, -6.4, 6, 2.2)
            local.americasBox(ink.stone, -1.6, -6.6, 5, 2)
            for center in [10.6, 45.0] {
                local.disc(CGPoint(x: center, y: -6), 5.8, ink.ridge)
                local.americasTire(
                    ink, CGPoint(x: center, y: -4.8), radius: 4.8, turn: NativeAmericasGait.turn(distance, radius: 4.8))
            }
        }
    }
#endif
