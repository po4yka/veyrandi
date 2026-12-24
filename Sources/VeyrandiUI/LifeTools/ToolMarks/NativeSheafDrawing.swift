#if os(iOS)
    import SwiftUI

    struct NativeSheafDrawing: NativeLifeToolDrawing {
        struct Item: Hashable {
            let id: UUID
            let taken: Bool
        }

        static let blank = NativeSheafDrawing(items: [])
        static let most = 14
        private static let ghosts = 5
        private static let free = 0.07
        private static let knot = 0.68

        let items: [Item]

        func draw(
            from old: Self, at time: Double, _ ink: NativeLifeToolInk, _ context: inout GraphicsContext, _ size: CGSize
        ) {
            let slide = Motion.phase(time, in: 0...0.5)
            let before = Dictionary(old.items.enumerated().map { ($1.id, (index: $0, taken: $1.taken)) }) { first, _ in
                first
            }
            let changed = items.filter { before[$0.id]?.taken != $0.taken }
            let kept = Set(items.map(\.id))
            var tracks = Path()
            var lines = Path()
            for (index, item) in items.enumerated() {
                let origin = before[item.id]
                let beat = changed.firstIndex(of: item).map { Self.beat($0, of: changed.count, at: time) } ?? 1
                let seat = Self.seat(index, of: items.count)
                let first = origin.map { Self.seat($0.index, of: old.items.count) } ?? seat
                let thread = Self.thread(
                    (Self.mix(first.free, seat.free, slide), Self.mix(first.tied, seat.tied, slide)), size)
                if origin == nil, slide < 1 {
                    context.stroke(thread, with: .color(ink.dim.opacity(slide)), style: ink.style())
                } else {
                    tracks.addPath(thread)
                }
                let reach = Self.mix(origin.map { $0.taken ? 1 : Self.free } ?? 0, item.taken ? 1 : Self.free, beat)
                lines.addPath(thread.trimmedPath(from: 0, to: reach))
            }
            for (index, item) in old.items.enumerated() where !kept.contains(item.id) && slide < 1 {
                let thread = Self.thread(Self.seat(index, of: old.items.count), size)
                context.stroke(thread, with: .color(ink.dim.opacity(1 - slide)), style: ink.style())
                lines.addPath(thread.trimmedPath(from: 0, to: (item.taken ? 1 : Self.free) * (1 - slide)))
            }
            let ghosts = Self.mix(old.items.isEmpty ? 1 : 0, items.isEmpty ? 1 : 0, slide)
            if ghosts > 0 {
                var blank = Path()
                for index in 0..<Self.ghosts { blank.addPath(Self.thread(Self.seat(index, of: Self.ghosts), size)) }
                context.stroke(blank, with: .color(ink.dim.opacity(ghosts)), style: ink.style())
            }
            context.stroke(tracks, with: .color(ink.dim), style: ink.style())
            let knot = size.width * Self.knot
            for (edge, width, color) in [(0, knot, ink.full), (knot, size.width - knot, ink.lit)] {
                var side = context
                side.clip(to: Path(CGRect(x: edge, y: 0, width: width, height: size.height)))
                side.stroke(lines, with: .color(color), style: ink.style(lit: true))
            }
        }

        private static func seat(_ index: Int, of count: Int) -> (free: Double, tied: Double) {
            let place = count == 1 ? 0 : Double(index) / Double(count - 1) * 2 - 1
            return (place, place * min(Double(count - 1) * 1.6, 13))
        }

        private static func thread(_ seat: (free: Double, tied: Double), _ size: CGSize) -> Path {
            let middle = size.height / 2
            let level = middle + seat.free * (middle - 3)
            let tied = middle + seat.tied
            let knot = size.width * knot
            var path = Path()
            path.move(to: CGPoint(x: 2, y: level))
            path.addCurve(
                to: CGPoint(x: knot, y: tied), control1: CGPoint(x: knot * 0.55, y: level),
                control2: CGPoint(x: knot * 0.6, y: tied))
            path.addLine(to: CGPoint(x: size.width - 2, y: tied))
            return path
        }
    }
#endif
