#if os(iOS)
    import SwiftUI

    extension NativeAustriaScene {
        static let hub = CGPoint(x: 171, y: 58)

        static func portico(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeBars(ink.mid, [[76, 97, 24, 21]])
            context.westernEuropeArches(ink.deep, [[85.4, 104, 5.2, 14]])
            for index in 0..<6 {
                context.westernEuropeBars(ink.pale, [[76.4 + Double(index) * 4.3, 97, 2, 20]])
            }
            context.westernEuropeBars(ink.pale, [[75, 95, 26, 2.8]])
            context.westernEuropeShapes([
                (ink.pale, [(74, 95.4), (88, 88), (102, 95.4)]), (ink.stone, [(79, 94.2), (88, 89.6), (97, 94.2)]),
            ])
            context.westernEuropeBars(ink.haze, [[73, 117, 30, 1.6], [71, 118.4, 34, 1.8]])
        }

        static let wheel: NativeCountryDrawing = { context, ink in
            pylon(context, ink.mid, spread: 17)
            context.westernEuropeTower(
                CGRect(x: 142, y: 109, width: 58, height: 12), light: ink.westernEuropeSand, shade: ink.stone)
            context.westernEuropeShapes([
                (ink.ridge, [(139, 109.6), (144, 105), (164, 105), (164, 109.6)]),
                (ink.ridge, [(178, 109.6), (178, 105), (198, 105), (203, 109.6)]),
            ])
            context.westernEuropeArches(
                ink.deep, [[146, 112, 5, 9], [154, 112, 5, 9], [183, 112, 5, 9], [191, 112, 5, 9]])
        }

        static func pylon(_ context: GraphicsContext, _ color: Color, spread: Double) {
            var lattice = Path()
            for side in [-1.0, 1.0] {
                let foot = hub.x + side * spread
                context.westernEuropeShape(
                    color, [(hub.x - 1.6, hub.y), (hub.x + 1.6, hub.y), (foot + 1.2, 121), (foot - 1.2, 121)])
            }
            for step in 1..<7 {
                let top = hub.y + Double(step) * 9, half = spread * (top - hub.y) / (121 - hub.y)
                lattice.move(to: CGPoint(x: hub.x - half, y: top))
                lattice.addLine(to: CGPoint(x: hub.x + half, y: top))
            }
            context.stroke(lattice, with: .color(color), lineWidth: 0.8)
        }

        static let park: NativeCountryDrawing = { context, ink in
            context.westernEuropeShapes([
                (ink.leaf, [(24, 132), (40, 122), (60, 118.6), (220, 118.6), (220, 132)]),
                (ink.westernEuropeSand, [(70, 132), (96, 123), (150, 121), (190, 121), (160, 125), (146, 132)]),
            ])
            for (left, height) in [(47.0, 21.0), (124.0, 25.0), (208.0, 27.0), (219.0, 22.0)] {
                context.westernEuropeTree(CGPoint(x: left, y: 124), height: height, ink)
            }
            for left in [66.0, 112.0] {
                context.westernEuropeBars(ink.deep, [[left, 108, 1.2, 20], [left - 1, 126.4, 3.2, 2]])
                context.disc(CGPoint(x: left + 0.6, y: 106.6), 2, ink.accent)
            }
            for left in [58.0, 138.0, 192.0] {
                context.westernEuropeBush(CGPoint(x: left, y: 129.6), width: 12, bloom: ink.pale, ink)
            }
            context.ground(ink)
        }

        static func cabins(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let turn = (travel - 1) * 0.92
            var spokes = Path(), lattice = Path(), bodies = Path(), roofs = Path(), panes = Path(), glass = Path()
            for index in 0..<30 {
                let angle = turn + Double(index) * .pi / 15, next = angle + .pi / 15
                spokes.move(to: hub)
                spokes.addLine(to: rim(angle, 38))
                lattice.move(to: rim(angle, 34.6))
                lattice.addLine(to: rim(next, 38.4))
            }
            for index in 0..<15 {
                let angle = turn + (Double(index) + 0.5) * .pi * 2 / 15, seat = rim(angle, 42)
                bodies.addRect(CGRect(x: seat.x - 5, y: seat.y - 2.4, width: 10, height: 5.8))
                roofs.addPath(
                    .polygon([
                        (seat.x - 5.6, seat.y - 2.2), (seat.x - 3.8, seat.y - 4.4), (seat.x + 3.8, seat.y - 4.4),
                        (seat.x + 5.6, seat.y - 2.2),
                    ]))
                for pane in 0..<3 {
                    let left = seat.x - 4.2 + Double(pane) * 3
                    panes.addRect(CGRect(x: left - 0.3, y: seat.y - 1.6, width: 2.7, height: 3))
                    glass.addRect(CGRect(x: left + 0.2, y: seat.y - 1.1, width: 1.7, height: 2))
                }
            }
            context.stroke(spokes, with: .color(ink.slope), lineWidth: 0.7)
            context.stroke(lattice, with: .color(ink.mid), lineWidth: 0.8)
            for size in [34.6, 38.6] {
                context.stroke(
                    Path(ellipseIn: CGRect(x: hub.x - size, y: hub.y - size, width: size * 2, height: size * 2)),
                    with: .color(ink.ridge), lineWidth: 1.5)
            }
            context.fill(bodies, with: .color(ink.roof))
            context.fill(roofs, with: .color(ink.westernEuropeBrick))
            context.fill(panes, with: .color(ink.pale))
            context.fill(glass, with: .color(ink.deep))
            pylon(context, ink.ridge, spread: 25)
            context.disc(hub, 4, ink.deep)
            context.disc(hub, 2, ink.stone)
        }

        static func rim(_ angle: Double, _ size: Double) -> CGPoint {
            CGPoint(x: hub.x + cos(angle) * size, y: hub.y + sin(angle) * size)
        }
    }
#endif
