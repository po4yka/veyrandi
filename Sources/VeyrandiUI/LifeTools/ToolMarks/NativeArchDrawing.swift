#if os(iOS)
    import SwiftUI

    struct NativeArchDrawing: NativeLifeToolDrawing {
        static let blank = NativeArchDrawing(days: 0, place: 0, left: 0)
        private static let line = 40.0
        private static let rise = 35.0
        private static let fall = 10.0

        let days: Int
        let place: Double
        let left: Double?

        func draw(
            from old: Self, at time: Double, _ ink: NativeLifeToolInk, _ context: inout GraphicsContext, _ size: CGSize
        ) {
            let part = Motion.phase(time)
            func arch(_ share: Double, _ range: ClosedRange<Double>) -> Path {
                var path = Path()
                path.addLines(
                    (0...48).map {
                        Self.point(share, Self.mix(range.lowerBound, range.upperBound, Double($0) / 48), size)
                    }
                )
                return path
            }
            context.stroke(arch(0, 0...1), with: .color(ink.dim), style: ink.style())
            for (days, opacity) in days == old.days ? [(days, 1)] : [(old.days, 1 - part), (days, part)] {
                context.stroke(Self.ticks(days, size), with: .color(ink.dim.opacity(opacity)), style: ink.style())
            }
            let whole = Self.mix(old.left == nil ? 0 : 1, left == nil ? 0 : 1, part)
            if whole > 0 {
                context.stroke(arch(1, 0...1), with: .color(ink.dim.opacity(whole)), style: ink.style())
            }
            guard self != .blank else { return }
            let now = old == .blank ? place : Self.mix(old.place, place, part)
            let share = Self.mix(old.left ?? 1, left ?? 1, part)
            let color = share < 0 ? ink.over : ink.full
            guard left != nil else {
                context.stroke(arch(share, 0...1), with: .color(ink.dim), style: ink.dashed)
                ink.paint.head(at: Self.point(share, now, size), color: ink.lit, in: &context)
                return
            }
            if now < 1 {
                context.stroke(arch(share, now...1), with: .color(color), style: ink.style(lit: true))
            }
            if now > 0 {
                context.stroke(
                    arch(share, 0...now), with: .color(share < 0 ? ink.over : ink.lit), style: ink.style(lit: true))
            }
            ink.paint.head(at: Self.point(share, now, size), color: share < 0 ? ink.over : ink.lit, in: &context)
        }

        private static func ticks(_ days: Int, _ size: CGSize) -> Path {
            var ticks = Path()
            guard (2...14).contains(days) else { return ticks }
            for day in 1..<days {
                let edge = point(0, Double(day) / Double(days), size)
                ticks.move(to: CGPoint(x: edge.x, y: edge.y - 4))
                ticks.addLine(to: CGPoint(x: edge.x, y: edge.y + 4))
            }
            return ticks
        }

        private static func point(_ share: Double, _ place: Double, _ size: CGSize) -> CGPoint {
            let height = share < 0 ? -fall * (-share).squareRoot() : rise * share
            return CGPoint(x: 4 + (size.width - 8) * place, y: line - 4 * place * (1 - place) * height)
        }
    }
#endif
