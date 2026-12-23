#if os(iOS)
    import SwiftUI

    extension GraphicsContext {
        func middleEastHull(
            _ color: Color, _ ends: SIMD4<Double>, dip: Double, keel: Double, inset: SIMD2<Double>
        ) {
            let middle = (ends.x + ends.z) / 2
            var hull = Path()
            hull.move(to: CGPoint(x: ends.x, y: ends.y))
            hull.addQuadCurve(to: CGPoint(x: ends.z, y: ends.w), control: CGPoint(x: middle, y: dip))
            hull.addLine(to: CGPoint(x: ends.z - inset.y, y: keel))
            hull.addLine(to: CGPoint(x: ends.x + inset.x, y: keel))
            hull.closeSubpath()
            fill(hull, with: .color(color))
        }

        func middleEastSail(_ color: Color, _ low: CGPoint, _ high: CGPoint, _ clew: CGPoint) {
            var cloth = Path()
            cloth.move(to: low)
            cloth.addLine(to: high)
            cloth.addQuadCurve(
                to: clew,
                control: CGPoint(x: max(high.x, clew.x) + abs(high.y - clew.y) * 0.12, y: (high.y + clew.y) / 2))
            cloth.addQuadCurve(
                to: low, control: CGPoint(x: (low.x + clew.x) / 2, y: max(low.y, clew.y) + 3))
            fill(cloth, with: .color(color))
        }
    }

    enum NativeMiddleEastBoats {
        static func abra(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.middleEastBoxes(
                ink.deep, [[8, -17, 1.2, 12], [18, -17, 1.2, 12], [28, -17, 1.2, 12], [38, -17, 1.2, 12]])
            context.middleEastBoxes(ink.ridge, [[9, -9, 29, 3]])
            context.middleEastHull(ink.accent, [0, -8, 49, -10], dip: -4.4, keel: 0, inset: [6, 8])
            context.middleEastHull(ink.roof, [3.6, -3.4, 43, -3.4], dip: -3.4, keel: 0, inset: [2.4, 2.4])
            context.middleEastPaint([
                (ink.pale, [(5, -17), (8, -20.6), (38, -20.6), (42, -17)]),
                (ink.roof, [(5, -17.2), (42, -17.2), (42, -15.6), (5, -15.6)]),
            ])
        }

        static func dhow(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let wood = ink.roof.mix(with: ink.deep, by: 0.35)
            context.middleEastLine(ink.deep, 1.1, [(27, -7), (30, -38)])
            context.middleEastSail(ink.pale, CGPoint(x: 50, y: -18), CGPoint(x: 17, y: -45), CGPoint(x: 11, y: -11))
            context.middleEastSail(ink.stone, CGPoint(x: 50, y: -18), CGPoint(x: 35, y: -30.4), CGPoint(x: 38, y: -9.6))
            context.middleEastLine(ink.deep, 1, [(52, -16.4), (15.6, -46.2)])
            context.middleEastHull(wood, [0, -12, 58, -13], dip: -3, keel: 0, inset: [6, 14])
            context.middleEastHull(ink.accent, [1.6, -9, 54.6, -9.8], dip: -0.4, keel: -0.6, inset: [16, 24])
            context.middleEastBoxes(wood, [[1, -14, 11, 5]])
        }

        static func gull(_ context: GraphicsContext, _ ink: NativeCountryInk, flap: Double) {
            context.middleEastMold([
                (ink.mid, [(5, -0.6), (6.6, -4 * flap), (4, -9 * flap), (2.6, -9.4 * flap), (4, -4 * flap), (3, 0)]),
                (ink.stone, [(-1, 0.6), (3, -1), (8, -1.2), (10.6, -0.4), (8, 1.4), (3, 1.4)]),
                (
                    ink.slope,
                    [
                        (6.4, -0.4), (6.6, -4.6 * flap), (1, -10 * flap), (-1.4, -10.6 * flap), (2.4, -5 * flap),
                        (3, 0.4),
                    ]
                ),
            ])
            context.middleEastPaint([
                (ink.accent, [(10.2, -0.9), (12.4, 0), (10.2, 0.4)]),
                (ink.deep, [(1.6, -9.3 * flap), (-1.8, -11.2 * flap), (0.4, -7.6 * flap)]),
            ])
        }
    }
#endif
