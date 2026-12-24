#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    struct NativeLoopDrawing: NativeLifeToolDrawing {
        enum State: Hashable {
            case kept
            case broken
            case open
        }

        struct Slot: Hashable {
            let day: FinancialDate
            let state: State
        }

        static let blank = NativeLoopDrawing(slots: [])
        static let most = 60
        private static let pitch = 20.0
        private static let floor = 41.0
        private static let rise = 30.0
        private static let sway = 8.0

        let slots: [Slot]

        func draw(
            from old: Self, at time: Double, _ ink: NativeLifeToolInk, _ context: inout GraphicsContext, _ size: CGSize
        ) {
            let room = max(Int((size.width - 4) / Self.pitch), 1)
            let shown = Array(slots.suffix(room))
            let before = Dictionary(
                old.slots.suffix(room).enumerated().map { ($1.day, (offset: $0, state: $1.state)) }
            ) { first, _ in first }
            let slide = Motion.phase(time, in: 0...0.5)
            let changed = shown.filter { before[$0.day]?.state != $0.state }
            let push =
                shown.enumerated().lazy.compactMap { index, slot in before[slot.day].map { $0.offset - index } }
                .first ?? 0
            var track = Path()
            for index in shown.count..<max(room, shown.count) { Self.loop(from: Self.start(Double(index)), in: &track) }
            context.stroke(track, with: .color(ink.dim), style: ink.style())
            for (index, slot) in shown.enumerated() {
                let beat = changed.firstIndex(of: slot).map { Self.beat($0, of: changed.count, at: time) } ?? 1
                let origin = before[slot.day].map { Double($0.offset) } ?? Double(index + push)
                let left = Self.start(Self.mix(origin, Double(index), slide))
                if beat < 1 { Self.leave(before[slot.day]?.state, at: left, beat, ink, &context) }
                var path = Path()
                let color = slot.state == .open ? ink.dim : index == shown.count - 1 ? ink.lit : ink.full
                Self.line(slot.state, at: left, beat, in: &path)
                context.stroke(
                    path, with: .color(slot.state == .open ? color.opacity(beat) : color),
                    style: slot.state == .open ? ink.dashed : ink.style(lit: true))
            }
        }

        private static func start(_ index: Double) -> Double { 2 + pitch * index }
    }

    extension NativeLoopDrawing {
        private static func leave(
            _ state: State?, at left: Double, _ beat: Double, _ ink: NativeLifeToolInk, _ context: inout GraphicsContext
        ) {
            var path = Path()
            line(state ?? .kept, at: left, 1, in: &path)
            context.stroke(
                path, with: .color((state == nil || state == .open ? ink.dim : ink.full).opacity(1 - beat)),
                style: state == .open ? ink.dashed : ink.style(lit: state != nil))
        }

        private static func line(_ state: State, at left: Double, _ beat: Double, in path: inout Path) {
            guard state != .kept else {
                var whole = Path()
                loop(from: left, in: &whole)
                path = whole.trimmedPath(from: 0, to: beat)
                return
            }
            let gap = state == .broken ? pitch * 0.26 * beat : 0
            path.move(to: CGPoint(x: left, y: floor))
            path.addLine(to: CGPoint(x: left + pitch / 2 - gap, y: floor))
            if gap > 0 { path.move(to: CGPoint(x: left + pitch / 2 + gap, y: floor)) }
            path.addLine(to: CGPoint(x: left + pitch, y: floor))
        }

        private static func loop(from left: Double, in path: inout Path) {
            let points = (0...32).map { step in
                let turn = Double(step) / 32
                return CGPoint(
                    x: left + pitch * turn + sway * sin(turn * 2 * .pi), y: floor - rise * (1 - cos(turn * 2 * .pi)) / 2
                )
            }
            path.addLines(points)
        }
    }
#endif
