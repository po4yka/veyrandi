#if os(iOS)
    import SwiftUI

    struct NativeRingsDrawing: NativeLifeToolDrawing {
        static let blank = NativeRingsDrawing(rings: nil, year: 12)
        private static let pitch = 12.0
        private static let least = 24

        let rings: Double?
        let year: Int
        var ended = false

        func draw(
            from old: Self, at time: Double, _ ink: NativeLifeToolInk, _ context: inout GraphicsContext, _ size: CGSize
        ) {
            let room = max(Int((size.width - 4) / Self.pitch), Self.least)
            let pitch = (size.width - 4) / Double(room)
            let grown = Self.mix(old.year == year ? old.rings ?? 0 : 0, rings ?? 0, Motion.phase(time))
            let middle = size.height / 2
            func ring(_ index: Int, _ share: Double) -> (path: Path, end: CGPoint) {
                let radius = 30 + pitch * Double(index)
                let half = (middle - 3) * (index.isMultiple(of: year) ? 1 : 0.66)
                let reach = asin(min(half / radius, 1))
                let end = reach - 2 * reach * share
                var path = Path()
                path.addArc(
                    center: CGPoint(x: -30, y: middle), radius: radius, startAngle: .radians(reach),
                    endAngle: .radians(end), clockwise: true)
                return (path, CGPoint(x: -30 + radius * cos(end), y: middle + radius * sin(end)))
            }
            for index in 1...room {
                let share = min(max(grown - Double(index - 1), 0), 1)
                if share < 1 { context.stroke(ring(index, 1).path, with: .color(ink.dim), style: ink.style()) }
                guard rings != nil else { continue }
                if share == 1 {
                    context.stroke(ring(index, 1).path, with: .color(ink.full), style: ink.style(lit: true))
                } else if Double(index - 1) <= grown {
                    let part = ring(index, share)
                    context.stroke(part.path, with: .color(ended ? ink.full : ink.lit), style: ink.style(lit: true))
                    if !ended { ink.paint.head(at: part.end, color: ink.lit, in: &context) }
                }
            }
        }
    }
#endif
