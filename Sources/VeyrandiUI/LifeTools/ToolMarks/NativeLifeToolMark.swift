#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeLifeToolInk: Sendable {
        let paint: LumenThreadPaint
        let over: Color

        var full: Color { paint.ink }
        var lit: Color { paint.tint }
        var dim: Color { paint.ink.opacity(paint.dim) }

        var run: StrokeStyle { StrokeStyle(lineWidth: paint.runWeight, lineCap: .round) }

        var dashed: StrokeStyle {
            StrokeStyle(lineWidth: paint.weight(), lineCap: .butt, dash: LumenThreadPaint.dash)
        }

        func style(lit: Bool = false) -> StrokeStyle { paint.style(lit: lit) }
    }

    protocol NativeLifeToolDrawing: Hashable, Sendable {
        static var blank: Self { get }
        func draw(
            from old: Self, at time: Double, _ ink: NativeLifeToolInk, _ context: inout GraphicsContext, _ size: CGSize)
    }

    extension NativeLifeToolDrawing {
        static func beat(_ index: Int, of count: Int, at time: Double) -> Double {
            guard count > 1 else { return Motion.phase(time) }
            let span = 0.55
            let start = (1 - span) * Double(index) / Double(count - 1)
            return Motion.phase(time, in: start...(start + span))
        }

        static func mix(_ old: Double, _ new: Double, _ part: Double) -> Double { old + (new - old) * part }
    }

    @MainActor
    final class NativeLifeToolMemory {
        private var opened: Set<UUID>?
        private var shown: [UUID: AnyHashable] = [:]

        func open(_ ids: @autoclosure () -> [UUID]) {
            if opened == nil { opened = Set(ids()) }
        }

        func last<Drawing: NativeLifeToolDrawing>(_ id: UUID, now: Drawing) -> Drawing {
            if let last = shown[id]?.base as? Drawing { return last }
            return opened?.contains(id) ?? true ? now : .blank
        }

        func settle(_ id: UUID) {
            shown[id] = nil
            opened?.insert(id)
        }

        func keep(_ id: UUID, _ drawing: some NativeLifeToolDrawing) { shown[id] = AnyHashable(drawing) }
    }

    struct NativeLifeToolMark<Drawing: NativeLifeToolDrawing>: View {
        private struct Cue: Hashable {
            let drawing: Drawing?
            let playing: Bool
        }

        let id: UUID
        let drawing: Drawing?
        let memory: NativeLifeToolMemory?
        let playing: Bool
        let moves: Bool
        @State private var old: Drawing
        @State private var new: Drawing
        @State private var start = 0.0
        @State private var travel = 1.0
        @State private var moving = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line

        init(id: UUID, drawing: Drawing?, memory: NativeLifeToolMemory?, playing: Bool, moves: Bool) {
            self.id = id
            self.drawing = drawing
            self.memory = memory
            self.playing = playing
            self.moves = moves
            let last = drawing.map { (moves ? memory?.last(id, now: $0) : nil) ?? $0 } ?? .blank
            _old = State(initialValue: last)
            _new = State(initialValue: last)
        }

        init(invitation: Drawing) {
            self.init(id: UUID(), drawing: invitation, memory: nil, playing: false, moves: false)
        }

        private var ink: NativeLifeToolInk {
            NativeLifeToolInk(
                paint: LumenThreadPaint(
                    ink: OverviewColors(palette: palette).ink, tint: Lumen.tint(palette), dark: colorScheme == .dark,
                    plain: contrast == .increased, line: min(line, LumenThreadPaint.line * 1.5)),
                over: Lumen.overspend)
        }

        private var still: Bool { reduceMotion || ProcessInfo.processInfo.isLowPowerModeEnabled }

        var body: some View {
            let kept = memory != nil && drawing != nil && moves
            let shown = kept ? new : drawing ?? .blank
            NativeLifeToolCanvas(
                old: kept ? old : shown, new: shown, start: start, travel: travel, still: still,
                ink: ink
            )
            .frame(height: NativeLifeToolCanvas<Drawing>.height)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
            .task(id: Cue(drawing: drawing, playing: playing && memory != nil)) { await play() }
        }

        private func play() async {
            guard playing, let memory, let drawing else { return }
            let last = moves ? memory.last(id, now: drawing) : drawing
            guard last != drawing else {
                if moves { memory.keep(id, drawing) } else { memory.settle(id) }
                if new != drawing { (old, new) = (drawing, drawing) }
                return
            }
            do { try await Task.sleep(for: moving ? Motion.lumenDuration : Motion.long) } catch { return }
            memory.keep(id, drawing)
            old = last
            new = drawing
            start = travel
            moving = true
            withAnimation(Motion.settle(still ? Motion.reduced : Motion.lumenDuration)) {
                travel += 1
            } completion: {
                moving = false
            }
        }
    }

    private struct NativeLifeToolCanvas<Drawing: NativeLifeToolDrawing>: View, Animatable {
        static var height: CGFloat { 52 }

        let old: Drawing
        let new: Drawing
        let start: Double
        var travel: Double
        let still: Bool
        let ink: NativeLifeToolInk

        var animatableData: Double {
            get { travel }
            set { travel = newValue }
        }

        var body: some View {
            let part = min(max(travel - start, 0), 1)
            Canvas { [old, new, still, ink] context, size in
                guard still, part < 1 else {
                    new.draw(from: old, at: Motion.settleTime(reaching: part), ink, &context, size)
                    return
                }
                for (drawing, opacity) in [(old, 1 - part), (new, part)] {
                    var layer = context
                    layer.opacity = opacity
                    drawing.draw(from: drawing, at: 1, ink, &layer, size)
                }
            }
        }
    }
#endif
