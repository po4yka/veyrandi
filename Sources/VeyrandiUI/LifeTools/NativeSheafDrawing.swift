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
            let count = items.isEmpty ? Self.ghosts : items.count
            var tracks = Path()
            for index in 0..<count { tracks.addPath(Self.thread(index, of: count, size)) }
            context.stroke(tracks, with: .color(ink.dim), style: ink.style())
            let before = Dictionary(old.items.map { ($0.id, $0.taken) }) { first, _ in first }
            let changed = items.filter { before[$0.id] != $0.taken }
            var lines = Path()
            for (index, item) in items.enumerated() {
                let beat = changed.firstIndex(of: item).map { Self.beat($0, of: changed.count, at: time) } ?? 1
                let start = before[item.id].map { $0 ? 1 : Self.free } ?? 0
                let reach = Self.mix(start, item.taken ? 1 : Self.free, beat)
                lines.addPath(Self.thread(index, of: count, size).trimmedPath(from: 0, to: reach))
            }
            let knot = size.width * Self.knot
            for (edge, width, color) in [(0, knot, ink.full), (knot, size.width - knot, ink.lit)] {
                var side = context
                side.clip(to: Path(CGRect(x: edge, y: 0, width: width, height: size.height)))
                side.stroke(lines, with: .color(color), style: ink.style(lit: true))
            }
        }

        private static func thread(_ index: Int, of count: Int, _ size: CGSize) -> Path {
            let place = count == 1 ? 0 : Double(index) / Double(count - 1) * 2 - 1
            let middle = size.height / 2
            let level = middle + place * (middle - 3)
            let tied = middle + place * min(Double(count - 1) * 1.3, 8)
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
