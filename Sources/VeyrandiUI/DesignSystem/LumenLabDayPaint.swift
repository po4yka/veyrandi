#if os(iOS) && DEBUG
    import SwiftUI

    enum LumenLabDayVariant: String, CaseIterable, Sendable {
        case prototype
        case fringe
        case pulse
        case course
        case loom
    }

    struct LumenLabDayScene: Sendable {
        let days: LumenLabDays
        let variant: LumenLabDayVariant
        var hidden = false
        var selection: Int?
        var loop = false
        var kinds: [Color] = []
        var mood: [Color] = []

        var height: CGFloat {
            switch variant {
            case .prototype: LumenLabDayDrawing.height
            case .fringe, .pulse: 64
            case .course: 72
            case .loom: days.rows.map { CGFloat($0) * LumenLabDayPaint.pitch + 4 } ?? 32
            }
        }
    }

    struct LumenLabDayPaint {
        static let pitch: CGFloat = 16
        static let fold = 1.25

        let scene: LumenLabDayScene
        let frame: LumenLabFrame
        let size: CGSize

        var days: LumenLabDays { scene.days }
        var step: CGFloat { size.width / CGFloat(max(days.slots.count, 1)) }
        var end: CGFloat { days.todaySlot.map { CGFloat($0 + 1) * step } ?? size.width }
        var weight: CGFloat { frame.weight + 0.8 }
        var lit: Bool { days.hasRecords || scene.hidden }

        var style: StrokeStyle {
            StrokeStyle(lineWidth: weight, lineCap: frame.plain ? .butt : .round, lineJoin: .round)
        }

        static func draw(
            _ scene: LumenLabDayScene, _ frame: LumenLabFrame, _ context: inout GraphicsContext, _ size: CGSize
        ) {
            let paint = LumenLabDayPaint(scene: scene, frame: frame, size: size)
            switch scene.variant {
            case .prototype: break
            case .fringe: paint.fringe(in: &context)
            case .pulse: paint.pulse(in: &context)
            case .course: paint.course(in: &context)
            case .loom: paint.loom(in: &context)
            }
        }

        func middle(_ slot: Int) -> CGFloat { (CGFloat(slot) + 0.5) * step }

        func strength(_ slot: Int) -> Double {
            guard let chosen = scene.selection else { return LumenLabThread.lit }
            return chosen == slot ? 1 : LumenLabThread.out
        }

        func kind(_ slot: Int) -> Color {
            guard !frame.plain, !scene.kinds.isEmpty else { return frame.ink }
            return scene.kinds[days.slots[slot].kind % scene.kinds.count]
        }

        func line(_ start: CGFloat, _ finish: CGFloat, at level: CGFloat) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: start, y: level))
            path.addLine(to: CGPoint(x: finish, y: level))
            return path
        }

        func rule(_ place: CGFloat, _ top: CGFloat, _ foot: CGFloat) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: place, y: top))
            path.addLine(to: CGPoint(x: place, y: foot))
            return path
        }

        func ink(_ path: Path, _ color: Color, _ strength: Double, in context: inout GraphicsContext) {
            context.stroke(path, with: .color(color.opacity(strength)), style: style)
        }

        func ground(
            _ level: CGFloat, from start: CGFloat = 0, to finish: CGFloat? = nil, in context: inout GraphicsContext
        )
            -> Path
        {
            let finish = finish ?? size.width
            let turn = lit ? min(max(end, start), finish) : start
            if turn < finish { ink(line(turn, finish, at: level), frame.ink, LumenLabThread.out, in: &context) }
            let past = line(start, turn, at: level)
            if turn > start { ink(past, frame.ink, scene.selection == nil ? LumenLabThread.lit : 0.4, in: &context) }
            return past
        }

        var front: Double? {
            guard scene.loop, scene.selection == nil, days.hasRecords, !scene.hidden else { return nil }
            return frame.turn(seed: 0, speed: 1).map { $0 * Self.fold - 0.1 }
        }

        func glow(_ place: CGFloat) -> Double {
            guard let front, end > 0 else { return 0 }
            let offset = Double(place - CGFloat(front) * end) / 26
            return exp(-offset * offset)
        }

        func run(_ path: Path, in context: inout GraphicsContext) {
            guard let front, front > 0 else { return }
            let shade = frame.dark ? Color.white : frame.tint
            for (tail, strength) in [(0.14, 0.3), (0.05, 0.85)] where front - tail < 1 {
                let part = path.trimmedPath(from: max(front - tail, 0), to: min(front, 1))
                context.stroke(
                    part, with: .color(shade.opacity(strength)),
                    style: StrokeStyle(lineWidth: weight + 0.7, lineCap: .round, lineJoin: .round))
            }
        }

        func gap(at point: CGPoint, in context: inout GraphicsContext) {
            let reach = min(step * 0.42, 4.5)
            for shift in [CGFloat(0), 3] {
                var path = Path()
                path.move(to: CGPoint(x: point.x - reach, y: point.y + shift + 1.5))
                path.addLine(to: CGPoint(x: point.x + reach, y: point.y + shift - 1.5))
                context.stroke(path, with: .color(frame.ink), lineWidth: frame.plain ? 2 : 1)
            }
        }

        func today(_ point: CGPoint, in context: inout GraphicsContext) {
            if days.todaySlot != nil, scene.selection == nil { frame.head(at: point, color: frame.tint, in: &context) }
        }
    }
#endif
