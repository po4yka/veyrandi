#if os(iOS)
    import SwiftUI

    enum NativeAlgeriaScene {
        static let plateau: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 82, y: 50), radius: 16, ink)
            context.middleEastPaint([
                (ink.haze, [(36, 132), (58, 100), (70, 94), (120, 92), (130, 84), (220, 82), (220, 132)])
            ])
        }

        static let town: NativeCountryDrawing = { context, ink in
            let ochre = ink.roof.mix(with: ink.pale, by: 0.45), center = 158.0
            context.middleEastPaint([
                (ochre, [(150, 54), (154.4, 13), (159.4, 13), (160.4, 54)]),
                (ink.roof, [(160.4, 54), (159.4, 13), (162.6, 13), (167, 54)]),
            ])
            for left in [154.0, 156.8, 159.6, 162] {
                context.middleEastPaint([(ochre, [(left - 0.9, 14), (left, 7.6), (left + 0.9, 14)])])
            }
            context.middleEastBoxes(ink.deep, [[156, 19, 1.8, 4], [155.8, 29, 1.8, 4], [155.6, 39, 1.8, 4]])
            let colors = [ink.pale, ink.stone, ochre, ink.haze, ink.slope, ink.pale, ink.haze]
            for row in 0..<7 {
                let top = 47 + Double(row) * 9.4, reach = 15 + Double(row) * 8.6
                var left = center - reach, index = row * 3
                while left < min(center + reach, 220) {
                    let width = [11.0, 14, 9, 12.6, 10][index % 5], lift = [0.0, 3.4, 1.2, 5, 2.2][(index * 2) % 5]
                    house(
                        context, ink, [left, top - lift, width, 130 - top + lift], wall: colors[index % 7],
                        kind: index % 3)
                    left += width
                    index += 1
                }
            }
        }

        static let oasis: NativeCountryDrawing = { context, ink in
            context.middleEastMold([
                (ink.slope, [(18, 138), (50, 124), (90, 118), (140, 122), (190, 118), (236, 120), (240, 138)])
            ])
            for (center, height, lean) in [
                (98.0, 30.0, -4.0), (110, 22, 3), (178, 26, -3), (190, 38, 4), (204, 28, -3), (214, 42, 3),
            ] { context.palm(center, base: 127, height: height, lean: lean, ink) }
            for (center, width) in [(104.0, 13.0), (184.0, 16.0), (199.0, 14.0), (212.0, 14.0)] {
                context.middleEastShrub(center, base: 130, width: width, ink.leaf)
            }
            context.ground(ink)
        }

        static func fennec(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastAnimals.fennec(
                context.middleEastPlaced(34 + 92 * travel, 128.6, scale: 1.12), ink, stride: travel * 40)
        }

        private static func house(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: SIMD4<Double>, wall: Color, kind: Int
        ) {
            context.middleEastBoxes(wall, [frame])
            context.middleEastBoxes(
                wall.mix(with: ink.mid, by: 0.35),
                [
                    [frame.x + frame.z * 0.72, frame.y, frame.z * 0.28, frame.w]
                ])
            if kind == 0 {
                context.middleEastArches(
                    ink.ridge, [frame.x + 1, frame.y + 2.4, frame.z * 0.66, 6], count: 2, rise: 0.8)
            } else {
                context.middleEastBoxes(ink.ridge, [[frame.x + frame.z * 0.3, frame.y + 3, 1.6, 2.6]])
            }
        }
    }

    enum NativeWesternSaharaScene {
        static let coast: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 90, y: 74), radius: 18, ink)
            context.middleEastPaint([(ink.mid, [(38, 132), (54, 99), (220, 99), (220, 132)])])
            context.middleEastBoxes(ink.pale, [[64, 102, 12, 0.9], [84, 104.4, 10, 0.9]])
            context.middleEastMold([
                (ink.haze, [(84, 122), (104, 98), (124, 84), (150, 74), (176, 78), (200, 90), (234, 94), (240, 124)]),
                (
                    ink.stone,
                    [
                        (150, 74), (146, 86), (156, 96), (150, 112), (164, 124), (236, 124), (234, 94), (200, 90),
                        (176, 78),
                    ]
                ),
            ])
        }

        static let tent: NativeCountryDrawing = { context, ink in
            let cloth = ink.roof.mix(with: ink.deep, by: 0.45), lit = ink.roof.mix(with: ink.deep, by: 0.15)
            for (top, foot) in [(102.0, 88.0), (218, 232)] {
                context.middleEastLine(ink.deep, 0.9, [(top, 97), (foot, 122)])
            }
            context.middleEastPaint([
                (ink.deep, [(108, 96), (214, 96), (210, 124), (112, 124)]),
                (cloth, [(108, 94), (124, 94), (118, 124), (106, 124)]),
                (cloth, [(214, 94), (198, 94), (206, 124), (217, 124)]),
                (ink.roof, [(120, 124), (122, 114), (202, 114), (205, 124)]),
                (ink.accent, [(121, 120), (122, 117), (203, 117), (204, 120)]),
                (ink.pale, [(130, 114), (131, 108), (146, 108), (147, 114)]),
                (ink.accent, [(178, 114), (179, 107), (194, 107), (195, 114)]),
            ])
            context.middleEastBoxes(ink.stone, [[136, 90, 1.8, 34], [161, 60, 2, 64], [186, 90, 1.8, 34]])
            context.fill(canopy(peak: 46, reach: 62, hem: 100), with: .color(cloth))
            context.fill(
                canopy(peak: 46, reach: 62, hem: 100).intersection(.box(96, 40, 62, 70)), with: .color(lit))
            for (peak, hem, color) in [(74.0, 97.0, ink.accent), (79.0, 94.6, ink.pale)] {
                let band = canopy(peak: peak, reach: 62, hem: hem).subtracting(
                    canopy(peak: peak + 5, reach: 64, hem: hem - 1.4))
                context.fill(band.intersection(canopy(peak: 46, reach: 62, hem: 100)), with: .color(color))
            }
            context.middleEastBoxes(ink.deep, [[161, 40, 2, 9]])
        }

        private static func canopy(peak: Double, reach: Double, hem: Double) -> Path {
            Path { path in
                path.move(to: CGPoint(x: 162 - reach, y: hem))
                path.addQuadCurve(
                    to: CGPoint(x: 162, y: peak), control: CGPoint(x: 162 - reach * 0.3, y: hem - (hem - peak) * 0.3))
                path.addQuadCurve(
                    to: CGPoint(x: 162 + reach, y: hem),
                    control: CGPoint(x: 162 + reach * 0.3, y: hem - (hem - peak) * 0.3))
                for step in 0..<4 {
                    let right = 162 + reach - reach * 0.5 * Double(step)
                    path.addQuadCurve(
                        to: CGPoint(x: right - reach * 0.5, y: hem),
                        control: CGPoint(x: right - reach * 0.25, y: hem - 6))
                }
                path.closeSubpath()
            }
        }

        static let sand: NativeCountryDrawing = { context, ink in
            context.middleEastMold([
                (ink.slope, [(14, 138), (48, 124), (92, 118), (150, 121), (200, 118), (236, 120), (240, 138)])
            ])
            for points in [
                [(82.0, 126.0), (80, 108), (74, 96)], [(82, 116), (90, 104), (97, 94)],
                [(80.6, 106), (86, 98), (86, 92)],
            ] { context.middleEastLine(ink.deep, 2, points) }
            context.middleEastMold([
                (ink.leaf, [(58, 96), (66, 88), (80, 90), (88, 95), (78, 98), (66, 99)]),
                (ink.leaf, [(76, 90), (88, 82), (104, 86), (112, 94), (98, 97), (84, 95)]),
            ])
            let tray = context.middleEastPlaced(94, 127.4)
            tray.middleEastBoxes(ink.pale, [[-2, 0, 20, 1.6]])
            tray.middleEastMold([(ink.accent, [(2, 0), (1, -5), (4, -8.4), (9, -8.4), (11.6, -5), (10.6, 0)])])
            tray.middleEastPaint([
                (ink.accent, [(10, -2.4), (15, -8.4), (16.4, -7.8), (11.4, 0)]),
                (ink.accent, [(4.6, -8), (6.6, -11.6), (8.6, -8)]),
            ])
            context.ground(ink)
        }

        static func flamingos(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, spot) in [(46.0, 94.0), (24.0, 100.0), (22.0, 84.0)].enumerated() {
                NativeMiddleEastBirds.flamingo(
                    context.middleEastPlaced(spot.0 + 64 * travel, spot.1 - 54 * travel, scale: 0.94), ink,
                    flap: 0.2 + 0.8 * cos((1 - travel) * .pi * 10 + Double(index) * 0.45))
            }
        }
    }

    enum NativeLibyaScene {
        static let dunes: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 100, y: 40), radius: 16, ink)
            dune(context, ink.haze, ink.slope, peak: CGPoint(x: 176, y: 20), span: 74...290)
            dune(context, ink.pale, ink.stone, peak: CGPoint(x: 112, y: 62), span: 34...226)
        }

        static let oasis: NativeCountryDrawing = { context, ink in
            for (center, height, lean) in [
                (150.0, 32.0, -5.0), (160, 44, 4), (170, 30, -3), (184, 38, 5), (198, 48, -4), (206, 32, 4),
                (216, 40, 3),
            ] { context.palm(center, base: 113, height: height, lean: lean, ink) }
            for (center, width) in [(142.0, 14.0), (156.0, 18.0), (176.0, 20.0), (196.0, 18.0), (213.0, 20.0)] {
                context.middleEastShrub(center, base: 114, width: width, ink.leaf)
            }
        }

        static let lake: NativeCountryDrawing = { context, ink in
            context.middleEastMold([
                (ink.mid, [(116, 118), (134, 112.6), (170, 112), (236, 111), (240, 128), (180, 128), (136, 124)])
            ])
            context.middleEastBoxes(ink.pale, [[140, 116, 18, 0.9], [172, 119, 22, 0.9], [198, 115.4, 14, 0.9]])
            context.middleEastMold([
                (ink.slope, [(12, 138), (46, 122), (86, 114), (122, 119), (170, 125), (234, 123), (240, 138)])
            ])
            context.ground(ink)
        }

        private static func dune(
            _ context: GraphicsContext, _ light: Color, _ shade: Color, peak: CGPoint, span: ClosedRange<Double>
        ) {
            let left = span.lowerBound, right = span.upperBound, rise = 132 - peak.y
            var lee = Path()
            lee.move(to: peak)
            lee.addCurve(
                to: CGPoint(x: peak.x + rise * 0.12, y: 132),
                control1: CGPoint(x: peak.x - rise * 0.34, y: peak.y + rise * 0.42),
                control2: CGPoint(x: peak.x + rise * 0.5, y: peak.y + rise * 0.6))
            lee.addLine(to: CGPoint(x: right, y: 132))
            lee.addQuadCurve(to: peak, control: CGPoint(x: peak.x + (right - peak.x) * 0.3, y: 132 - rise * 0.42))
            var face = Path()
            face.move(to: CGPoint(x: left, y: 132))
            face.addQuadCurve(to: peak, control: CGPoint(x: peak.x - (peak.x - left) * 0.36, y: 132 - rise * 0.3))
            face.addQuadCurve(
                to: CGPoint(x: right, y: 132),
                control: CGPoint(x: peak.x + (right - peak.x) * 0.3, y: 132 - rise * 0.42))
            face.closeSubpath()
            context.fill(face.subtracting(lee), with: .color(light))
            context.fill(lee, with: .color(shade))
        }

        static func waddan(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeMiddleEastAnimals.waddan(
                context.middleEastPlaced(34 + 54 * travel, 128.4), ink, stride: travel * 24)
        }
    }
#endif
