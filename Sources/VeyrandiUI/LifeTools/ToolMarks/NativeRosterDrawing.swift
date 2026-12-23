#if os(iOS)
    import SwiftUI

    struct NativeRosterDrawing: NativeLifeToolDrawing {
        struct Stretch: Hashable {
            let id: UUID
            let row: Int
            let start: Double
            let end: Double
        }

        static let blank = NativeRosterDrawing(stretches: [])
        static let rows = 7

        let stretches: [Stretch]

        func draw(
            from old: Self, at time: Double, _ ink: NativeLifeToolInk, _ context: inout GraphicsContext, _ size: CGSize
        ) {
            func thread(_ row: Int, _ start: Double, _ end: Double) -> Path {
                var path = Path()
                let level = 5 + 7 * Double(row)
                path.move(to: CGPoint(x: 3 + (size.width - 6) * start, y: level))
                path.addLine(to: CGPoint(x: 3 + (size.width - 6) * end, y: level))
                return path
            }
            for row in 0..<Self.rows {
                context.stroke(thread(row, 0, 1), with: .color(ink.dim), style: ink.style())
            }
            let changed = stretches.filter { !old.stretches.contains($0) }
            for stretch in stretches {
                let beat = changed.firstIndex(of: stretch).map { Self.beat($0, of: changed.count, at: time) } ?? 1
                let origin = old.stretches.first { $0.id == stretch.id && $0.row == stretch.row }
                let start = Self.mix(origin?.start ?? stretch.start, stretch.start, beat)
                let end = Self.mix(origin?.end ?? stretch.start, stretch.end, beat)
                guard end > start else { continue }
                context.stroke(
                    thread(stretch.row, start, end), with: .color(stretch.row == Self.rows - 1 ? ink.lit : ink.full),
                    style: ink.run)
            }
        }
    }
#endif
