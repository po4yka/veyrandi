#if os(iOS)
    import SwiftUI

    struct NativeRosterDrawing: NativeLifeToolDrawing {
        struct Stretch: Hashable {
            let id: UUID
            let part: Int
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
            func thread(_ row: Double, _ start: Double, _ end: Double) -> Path {
                var path = Path()
                let level = 5 + 7 * row
                path.move(to: CGPoint(x: 3 + (size.width - 6) * start, y: level))
                path.addLine(to: CGPoint(x: 3 + (size.width - 6) * end, y: level))
                return path
            }
            for row in 0..<Self.rows {
                context.stroke(thread(Double(row), 0, 1), with: .color(ink.dim), style: ink.style())
            }
            let slide = Motion.phase(time, in: 0...0.5)
            func same(_ stretch: Stretch, in stretches: [Stretch]) -> Stretch? {
                stretches.first { $0.id == stretch.id && $0.part == stretch.part }
            }
            for stretch in old.stretches where same(stretch, in: stretches) == nil {
                let end = Self.mix(stretch.end, stretch.start, slide)
                guard end > stretch.start else { continue }
                context.stroke(thread(Double(stretch.row), stretch.start, end), with: .color(ink.full), style: ink.run)
            }
            let changed = stretches.filter { stretch in
                same(stretch, in: old.stretches).map { $0.start != stretch.start || $0.end != stretch.end } ?? true
            }
            for stretch in stretches {
                let beat = changed.firstIndex(of: stretch).map { Self.beat($0, of: changed.count, at: time) } ?? 1
                let origin = same(stretch, in: old.stretches)
                let row = Self.mix(Double(origin?.row ?? stretch.row), Double(stretch.row), slide)
                let start = Self.mix(origin?.start ?? stretch.start, stretch.start, beat)
                let end = Self.mix(origin?.end ?? stretch.start, stretch.end, beat)
                guard end > start else { continue }
                context.stroke(
                    thread(row, start, end), with: .color(stretch.row == Self.rows - 1 ? ink.lit : ink.full),
                    style: ink.run)
            }
        }
    }
#endif
