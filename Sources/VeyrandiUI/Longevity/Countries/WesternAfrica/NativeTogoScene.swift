#if os(iOS)
    import SwiftUI

    enum NativeTogoScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(
                ink.slope, [(46, 142), (74, 104), (100, 86), (130, 80), (160, 66), (192, 60), (236, 66), (236, 142)])
            for (center, height, width) in [(204.0, 88.0, 46.0), (112.0, 58.0, 30.0)] {
                context.westAfricaBox(ink.deep, center - 2, 126 - height * 0.6, 4, height * 0.6)
                for (across, down, share) in [(-0.62, 0.24, 0.66), (-0.04, 0.28, 0.66), (-0.36, 0.0, 0.76)] {
                    context.westAfricaOval(
                        ink.leaf, center + width * across, 126 - height + width * down, width * share, width * 0.58)
                }
            }
        }

        static let tower: NativeCountryDrawing = { context, ink in
            context.westAfricaCurve(ink.mid, [(66, 142), (100, 122), (150, 116), (236, 114), (236, 142)])
            turret(context, ink, CGRect(x: 157, y: 58, width: 22, height: 40), cone: 28)
            context.westAfricaShape(ink.westAfricaClay, [(144, 132), (146, 82), (190, 82), (192, 132)])
            context.westAfricaShape(ink.roof, [(146, 82), (190, 82), (190.4, 87), (145.8, 87)])
            for beam in 0..<5 {
                context.westAfricaBox(ink.westAfricaThatchShade, 150 + Double(beam) * 8, 88.4, 2.4, 2.4)
            }
            for line in 0..<4 {
                context.westAfricaBox(ink.roof, 147, 95 + Double(line) * 8.6, 43, 1)
            }
            turret(context, ink, CGRect(x: 124, y: 74, width: 25, height: 58), cone: 32)
            turret(context, ink, CGRect(x: 186, y: 70, width: 27, height: 62), cone: 34)
            var door = Path(ellipseIn: CGRect(x: 159, y: 100, width: 18, height: 18))
            door.addRect(CGRect(x: 159, y: 109, width: 18, height: 23))
            context.fill(door, with: .color(ink.westAfricaClayShade))
            var opening = Path(ellipseIn: CGRect(x: 162, y: 104, width: 12, height: 12))
            opening.addRect(CGRect(x: 162, y: 110, width: 12, height: 22))
            context.fill(opening, with: .color(ink.deep))
        }

        private static func turret(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, cone: Double
        ) {
            let left = frame.minX, right = frame.maxX, top = frame.minY, base = frame.maxY, width = frame.width
            let shape = Path.polygon([
                (left + 1.4, top), (right - 1.4, top), (right, top + frame.height * 0.4), (right + 1.4, base),
                (left - 1.4, base), (left, top + frame.height * 0.4),
            ])
            context.fill(shape, with: .color(ink.roof))
            var clipped = context
            clipped.clip(to: shape)
            clipped.westAfricaBox(ink.westAfricaClayShade, left + width * 0.66, top, width, frame.height)
            for line in 0..<Int(frame.height / 8) {
                clipped.westAfricaBox(ink.westAfricaClay, left - 2, top + 7 + Double(line) * 8, width * 0.66 + 2, 1)
            }
            context.westAfricaOval(ink.deep, left + width * 0.36, top + frame.height * 0.3, 4.4, 5)
            let middle = frame.midX
            context.westAfricaCurve(
                ink.westAfricaThatch,
                [
                    (left - 5, top + 3), (left + width * 0.2, top - cone * 0.46), (middle, top - cone),
                    (right - width * 0.2, top - cone * 0.46), (right + 5, top + 3), (middle, top + 4.6),
                ])
            context.westAfricaShape(
                ink.westAfricaThatchShade,
                [
                    (middle, top - cone), (right - width * 0.2, top - cone * 0.46), (right + 4.6, top + 3),
                    (middle + 4, top + 4.2),
                ])
        }

        static let yard: NativeCountryDrawing = { context, ink in
            context.westAfricaLine(ink.westAfricaThatch, 2.6, [(178, 129), (184, 84)])
            for step in 0..<5 {
                context.westAfricaBox(ink.deep, 177 + Double(step) * 1.1, 121 - Double(step) * 8, 4, 1.2)
            }
            for (left, width) in [(110.0, 12.0), (206.0, 16.0)] {
                context.westAfricaOval(ink.leaf, left, 130 - width * 0.7, width, width)
            }
            context.ground(ink)
        }

        static func guineaFowl(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, bird) in [(18.0, 0.86), (36.0, 1.0), (58.0, 1.12)].enumerated() {
                let pace = travel + Double(index) * 0.06, hop = abs(sin(pace * 10 * .pi)) * 0.8
                let local = context.westAfricaLocal(bird.0 + 32 * travel, 129, scale: bird.1)
                local.westAfricaLegs(ink.accent, [(8, -5, 0.5), (10.6, -5, 2.6)], width: 1.2, reach: 2.2, pace)
                let body = local.westAfricaLocal(0, -hop)
                body.westAfricaCurve(
                    ink.ridge,
                    [
                        (-1, -6), (3, -11), (9, -13.6), (14, -13), (16.6, -17), (18.6, -17), (18, -11), (14, -5.6),
                        (8, -4), (2, -4.4),
                    ])
                for (left, top) in [
                    (3.0, -8.4), (6.0, -10.6), (6.6, -7.2), (9.6, -11.6), (10.0, -8.4), (13.0, -10.4), (12.6, -7.0),
                ] {
                    body.disc(CGPoint(x: left, y: top), 0.7, ink.pale)
                }
                body.disc(CGPoint(x: 18, y: -18), 2.1, ink.pale)
                body.westAfricaShape(ink.roof, [(16.6, -19.6), (17.6, -22.4), (19.4, -19.6)])
                body.westAfricaShape(ink.accent, [(19.6, -18.8), (22.4, -17.4), (19.6, -16.8)])
                body.westAfricaOval(ink.roof, 18.4, -16.6, 1.6, 2.2)
            }
        }
    }
#endif
