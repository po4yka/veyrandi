#if os(iOS)
    import SwiftUI

    struct NativeEasternAfricaWalk {
        let hind: CGPoint
        let fore: CGPoint
        let width: Double
        let ankle: Double
        let reach: Double
        var lift = 2.0
        var hock = 1.4
        var toe = 0.8

        func foot(_ phase: Double, _ distance: Double) -> CGPoint {
            let cycle = distance * 0.3 / reach + phase, part = cycle - cycle.rounded(.down)
            if part < 0.6 { return CGPoint(x: reach * (1 - part / 0.3), y: 0) }
            let swing = (part - 0.6) / 0.4
            return CGPoint(x: -reach * cos(swing * .pi), y: -lift * sin(swing * .pi))
        }

        func pair(_ distance: Double, near: Bool) -> (legs: Path, hooves: Path) {
            var legs = Path(), hooves = Path()
            for (hip, phase, bend) in [(hind, 0.0, -hock), (fore, 0.25, 0.2)] {
                let place = CGPoint(x: hip.x + (near ? 0 : width * 0.35), y: hip.y)
                let step = foot(near ? phase : phase + 0.5, distance)
                legs.addPath(leg(place, step, bend: bend))
                hooves.addPath(hoof(place, step))
            }
            return (legs, hooves)
        }

        func leg(_ hip: CGPoint, _ step: CGPoint, bend: Double) -> Path {
            let foot = CGPoint(x: hip.x + step.x, y: step.y), knee = width * 0.45 + ankle * 0.4
            let joint = CGPoint(
                x: hip.x + step.x * 0.5 + bend - step.y * (bend < 0 ? 0.1 : 0.5), y: hip.y + (foot.y - hip.y) * 0.54)
            let sole = foot.y - ankle * 0.9
            return .polygon([
                (hip.x - width / 2, hip.y), (hip.x + width / 2, hip.y), (joint.x + knee / 2, joint.y),
                (foot.x + ankle / 2, sole), (foot.x + ankle / 2 + toe, foot.y), (foot.x - ankle / 2, foot.y),
                (foot.x - ankle / 2, sole), (joint.x - knee / 2, joint.y),
            ])
        }

        func hoof(_ hip: CGPoint, _ step: CGPoint) -> Path {
            let foot = CGPoint(x: hip.x + step.x, y: step.y), sole = foot.y - ankle * 0.9
            return .polygon([
                (foot.x - ankle * 0.55, sole), (foot.x + ankle * 0.55, sole), (foot.x + ankle / 2 + toe, foot.y),
                (foot.x - ankle * 0.6, foot.y),
            ])
        }
    }

    extension GraphicsContext {
        func easternAfricaPair(
            _ walk: NativeEasternAfricaWalk, _ distance: Double, near: Bool, _ color: Color, _ hoof: Color
        ) {
            let pair = walk.pair(distance, near: near)
            fill(pair.legs, with: .color(color))
            fill(pair.hooves, with: .color(hoof))
        }
    }

    struct NativeEasternAfricaCattle {
        let coat: Color
        let spot: Color
        let hump: Double

        func draw(_ context: GraphicsContext, _ ink: NativeCountryInk, distance: Double) {
            let walk = NativeEasternAfricaWalk(
                hind: CGPoint(x: 5, y: -14), fore: CGPoint(x: 23, y: -14), width: 5, ankle: 2, reach: 4.2, lift: 2,
                hock: 1.5, toe: 0.9)
            let far = coat.mix(with: ink.deep, by: 0.42)
            context.easternAfricaPair(walk, distance, near: false, far, ink.deep)
            context.easternAfricaLine([(1.4, -20), (-1.2, -15), (-1, -10)], 1, far)
            context.fill(.polygon([(-1.8, -10.6), (-0.2, -10.6), (0, -5.6), (-2, -5.6)]), with: .color(ink.deep))
            context.fill(
                .easternAfricaCurve([
                    (0.8, -16), (2.4, -21.4), (10, -21.2), (16.4, -22), (19, -22 - hump), (23, -23.4), (27.4, -26.4),
                    (31, -26), (33.4, -22.6), (37, -17.4), (35.4, -15.2), (31.4, -17), (28.6, -17.6), (26.6, -11.6),
                    (22, -10.2), (10, -10.8), (3, -12),
                ]), with: .color(coat))
            context.easternAfricaPair(walk, distance, near: true, coat, ink.deep)
            context.fill(
                .easternAfricaCurve([(8, -20.8), (15, -21.4), (18, -17), (13, -13), (7.4, -15.6)]), with: .color(spot))
        }

        func face(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.fill(.polygon([(27.6, -24.8), (23, -25), (26.6, -22.4)]), with: .color(spot))
            context.disc(CGPoint(x: 32, y: -21.6), 0.9, ink.deep)
            context.fill(.polygon([(35, -18.8), (37, -17.6), (35.6, -15.2), (34, -16.4)]), with: .color(spot))
        }
    }
#endif
