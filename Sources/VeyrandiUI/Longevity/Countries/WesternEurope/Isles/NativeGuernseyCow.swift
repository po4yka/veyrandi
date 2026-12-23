#if os(iOS)
    import SwiftUI

    extension NativeGuernseyScene {
        static let meadow: NativeCountryDrawing = { context, ink in
            var field = Path()
            field.move(to: CGPoint(x: 14, y: 132))
            field.addQuadCurve(to: CGPoint(x: 116, y: 119), control: CGPoint(x: 60, y: 120))
            field.addQuadCurve(to: CGPoint(x: 220, y: 111), control: CGPoint(x: 180, y: 119))
            field.addLine(to: CGPoint(x: 220, y: 132))
            context.fill(field, with: .color(ink.leaf))
            context.westernEuropeShape(
                ink.westernEuropeForest, [(150, 132), (176, 122), (204, 121), (220, 117), (220, 132)])
            for (center, base, width) in [(172.0, 124.0, 12.0), (190.0, 122.0, 17.0), (210.0, 121.0, 19.0)] {
                context.westernEuropeBush(CGPoint(x: center, y: base), width: width, bloom: ink.accent, ink)
            }
            for left in [34.0, 78.0, 146.0, 158.0, 200.0] {
                context.westernEuropeShape(
                    ink.westernEuropeForest,
                    [(left, 129.4), (left - 1, 125), (left + 1.4, 128), (left + 2.4, 124), (left + 3.4, 129.4)])
            }
            context.ground(ink)
        }

        static func cow(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 34 + 62 * travel, y: 129)
            let coat = ink.accent.mix(with: ink.pale, by: 0.18), shade = ink.westernEuropeBrown
            let walked = 62 * travel, nod = sin(walked * 0.74) * 0.6
            for (left, phase, knee) in [(9.0, 0.52, -1.1), (30.0, 0.78, 0.7)] {
                let leg = NativeWesternEuropeLeg(hip: CGPoint(x: left, y: -11), phase: phase, knee: knee)
                local.westernEuropeLeg(leg, walked: walked, shade, hoof: ink.deep)
            }
            local.westernEuropeLine(shade, 1.1, [(3, -22), (0.8 + nod * 0.4, -17), (1.2 + nod, -10)])
            local.westernEuropeCurve(shade, [(0.4 + nod, -11), (2.4 + nod, -10.4), (1.6 + nod, -5.6), (0.2 + nod, -7)])
            local.westernEuropeCurve(
                ink.westernEuropeSand, [(8, -10), (17, -10.6), (16.4, -6.4), (12.4, -5), (8.8, -6.6)])
            local.westernEuropeBars(ink.westernEuropeSand, [[10.6, -6, 1.2, 2.2], [13.8, -6, 1.2, 2.2]])
            local.westernEuropeCurve(
                coat,
                [
                    (3, -22.4), (8, -23.6), (18, -22), (29, -23.8), (35, -20), (34.4, -13), (30, -9.6), (22, -8.4),
                    (13, -9.6), (6, -10), (2.8, -15),
                ])
            local.westernEuropeCurve(ink.pale, [(13, -22.8), (20, -22.2), (21, -16), (16.6, -12), (12.4, -15.6)])
            local.westernEuropeCurve(ink.pale, [(26, -9), (32, -12.6), (34.4, -14.6), (33, -10.6), (28.4, -8.6)])
            for (left, phase, knee) in [(6.4, 0.0, -1.1), (31.0, 0.26, 0.7)] {
                let leg = NativeWesternEuropeLeg(hip: CGPoint(x: left, y: -11.6), phase: phase, knee: knee, width: 2.8)
                local.westernEuropeLeg(leg, walked: walked, coat, hoof: ink.deep)
            }
            head(local, ink, nod: nod)
        }

        static func head(_ context: GraphicsContext, _ ink: NativeCountryInk, nod: Double) {
            var local = context
            local.translateBy(x: 34, y: -20 + nod)
            let coat = ink.accent.mix(with: ink.pale, by: 0.18), shade = ink.westernEuropeBrown
            local.westernEuropeCurve(
                coat, [(-7, -3.8), (-1, -6.6), (4, -6.6), (6.6, -2), (3, 5), (0, 8.6), (-3, 8), (-7, 3)])
            local.translateBy(x: 1, y: 1.6)
            local.westernEuropeCurve(shade, [(3, -7), (0, -10.4), (-3.4, -10.6), (-3, -8.4), (0.4, -6)])
            local.westernEuropeCurve(
                coat,
                [
                    (1.6, -8), (4.4, -9.8), (7.6, -8.8), (10.6, -4), (13.6, 1), (13, 4.4), (9.4, 4.6), (5.4, 2),
                    (1.8, -2),
                ])
            local.westernEuropeCurve(ink.pale, [(6, -9.4), (8, -8.4), (11, -3.6), (13, 0), (11, -0.4), (8.4, -4.6)])
            local.westernEuropeCurve(
                ink.westernEuropeSand, [(10.4, -0.2), (13.4, 0), (14.6, 2.6), (13.4, 5.2), (10, 5.2), (8.8, 2.6)])
            local.westernEuropeCurve(coat, [(3.6, -7.4), (0.6, -6.4), (-2.8, -4), (-1.6, -2.8), (2, -4), (4.4, -5.6)])
            local.disc(CGPoint(x: 7, y: -4.4), 0.9, ink.deep)
            local.disc(CGPoint(x: 13, y: 2), 0.6, ink.deep)
            local.westernEuropeLine(shade, 0.7, [(13.4, 4), (10.8, 3.8)])
        }
    }
#endif
