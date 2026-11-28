#if os(iOS)
    import SwiftUI

    enum LumenHeroSide: Hashable, Sendable {
        case income
        case spending
    }

    struct LumenHeroPart: Equatable {
        let fraction: Double
        let color: Color
    }

    struct LumenHeroCurrent<Refill: Equatable>: View {
        let lit: Int
        let mood: LumenMood
        var pace = 0.0
        var spent: [LumenHeroPart] = []
        var pressed = false
        var wave = true
        let refill: Refill
        @State private var shown = false
        @State private var appeared = false
        @State private var visible = true
        @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        @State private var phase = 0.0
        @State private var origin = Date()
        @State private var pausedAt: Date?
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.scenePhase) private var scenePhase

        private func flowTime(at date: Date, pace: Double) -> Double {
            phase + max((pausedAt ?? date).timeIntervalSince(origin), 0) * LumenHeroThreads.speed(pace: pace)
        }

        var body: some View {
            let flows = appeared && visible && scenePhase == .active && !reduceMotion && !lowPower
            KeyframeAnimator(initialValue: 1.0, trigger: refill) { progress in
                let drawn = reduceMotion ? 1 : (shown ? progress : 0)
                ZStack {
                    LumenHeroCurrentGlow(
                        lit: Double(lit), progress: drawn, press: pressed ? 1 : 0, time: reduceMotion ? 0 : nil,
                        mood: mood, wave: wave)
                    TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !flows)) { timeline in
                        LumenHeroCurrentBody(
                            lit: Double(lit), progress: drawn,
                            time: reduceMotion ? 0 : flowTime(at: timeline.date, pace: pace), mood: mood, spent: spent,
                            wave: wave)
                    }
                }
            } keyframes: { _ in
                KeyframeTrack {
                    LinearKeyframe(0, duration: Motion.seconds(LumenHeroMotion.beat))
                    SpringKeyframe(
                        1, duration: Motion.seconds(LumenHeroMotion.fill),
                        spring: Motion.calmSpring(LumenHeroMotion.fill))
                }
            }
            .animation(reduceMotion ? nil : Motion.settle(LumenHeroMotion.fill), value: lit)
            .animation(reduceMotion ? nil : Motion.settle(Motion.fast), value: pressed)
            .onAppear {
                appeared = true
                lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
                guard !shown else { return }
                if reduceMotion {
                    shown = true
                } else {
                    withAnimation(Motion.settle(LumenHeroMotion.fill).delay(Motion.seconds(LumenHeroMotion.beat))) {
                        shown = true
                    }
                }
            }
            .onDisappear { appeared = false }
            .onChange(of: pace) { old, _ in
                let now = pausedAt ?? Date()
                phase = flowTime(at: now, pace: old)
                origin = now
            }
            .onChange(of: flows) { _, running in
                if running {
                    if let pausedAt { origin = origin.addingTimeInterval(Date().timeIntervalSince(pausedAt)) }
                    pausedAt = nil
                } else {
                    pausedAt = Date()
                }
            }
            .onScrollVisibilityChange(threshold: 0.05) { visible = $0 }
            .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
                Task { @MainActor in lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled }
            }
            .accessibilityHidden(true)
        }
    }

    enum LumenHeroThreads {
        static let count = 24

        static func speed(pace: Double) -> Double {
            0.55 + 0.9 * min(1.5, max(0, pace))
        }

        static func lit(income: Double, spending: Double) -> Int {
            let total = max(income, spending)
            guard total > 0, income != spending else { return 0 }
            let through = min(income, spending)
            let share = Int(((1 - through / total) * Double(count)).rounded())
            return min(max(share, 1), through > 0 ? count - 1 : count)
        }

        static func split(_ fractions: [Double], into threads: Int) -> [Int] {
            let parts = fractions.map { max(0, $0) }
            let total = parts.reduce(0, +)
            guard total > 0, total.isFinite, threads > 0 else { return parts.map { _ in 0 } }
            let shares = parts.map { $0 / total * Double(threads) }
            var counts = shares.map { Int($0) }
            let left = shares.indices.map { shares[$0] - Double(counts[$0]) }
            let order = shares.indices.sorted { left[$0] != left[$1] ? left[$0] > left[$1] : $0 < $1 }
            for index in order.prefix(max(threads - counts.reduce(0, +), 0)) { counts[index] += 1 }
            return counts
        }
    }

    private struct LumenHeroCurrentGlow: View, Animatable {
        var lit: Double
        var progress: Double
        var press: Double
        let time: Double?
        let mood: LumenMood
        var wave = true
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) private var line: CGFloat = 1.4

        var animatableData: AnimatablePair<Double, AnimatablePair<Double, Double>> {
            get { .init(lit, .init(progress, press)) }
            set { (lit, progress, press) = (newValue.first, newValue.second.first, newValue.second.second) }
        }

        var body: some View {
            let shape = LumenHeroCurrentShape(lit: lit, progress: progress, time: time, mood: mood, wave: wave)
            let glow = LumenHeroCurrentPaint.glow(mood: mood, color: mood.arc(tint: Lumen.tint(palette))[1])
            let strength = colorScheme == .dark ? 0.8 : 0.3
            return Canvas { context, size in
                guard size.width > 0, shape.litCount > 0, contrast != .increased else { return }
                var threads = Path()
                for index in 0..<shape.litCount { threads.addPath(shape.thread(index, width: size.width)) }
                let share = 0.7 + 0.3 * Double(shape.litCount) / Double(LumenHeroThreads.count)
                context.opacity = min(strength * share * (1 + 0.4 * press), 1)
                context.addFilter(.blur(radius: 8))
                context.stroke(
                    threads, with: .linearGradient(glow, startPoint: .zero, endPoint: CGPoint(x: size.width, y: 0)),
                    style: StrokeStyle(lineWidth: line * 2.6, lineCap: .round))
            }
            .frame(height: LumenHeroCurrentShape.height)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
        }
    }

    private struct LumenHeroCurrentBody: View, Animatable {
        var lit: Double
        var progress: Double
        let time: Double
        let mood: LumenMood
        let spent: [LumenHeroPart]
        var wave = true
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) private var line: CGFloat = 1.4

        var animatableData: AnimatablePair<Double, Double> {
            get { .init(lit, progress) }
            set { (lit, progress) = (newValue.first, newValue.second) }
        }

        var body: some View {
            let plain = contrast == .increased
            let dark = colorScheme == .dark
            let shape = LumenHeroCurrentShape(lit: lit, progress: progress, time: time, mood: mood, wave: wave)
            let frame = LumenHeroCurrentFrame(
                shape: shape,
                paint: LumenHeroCurrentPaint(
                    mood: mood, tint: Lumen.tint(palette), dark: dark, plain: plain, lit: shape.litCount, spent: spent),
                time: time, line: line, dark: dark, plain: plain)
            return Canvas(rendersAsynchronously: true) { @Sendable context, size in
                frame.draw(in: &context, size: size)
            }
            .frame(height: LumenHeroCurrentShape.height)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
        }
    }

    private struct LumenHeroCurrentFrame: Sendable {
        let shape: LumenHeroCurrentShape
        let paint: LumenHeroCurrentPaint
        let time: Double
        let line: CGFloat
        let dark: Bool
        let plain: Bool

        func draw(in context: inout GraphicsContext, size: CGSize) {
            guard size.width > 0 else { return }
            let across = CGPoint(x: size.width, y: 0)
            var strokes: [(light: Gradient, lit: Bool, threads: Path)] = []
            for index in 0..<LumenHeroThreads.count {
                let light = paint.light(index)
                let lit = index < shape.litCount
                let thread = shape.thread(index, width: size.width)
                if let last = strokes.indices.last, strokes[last].light == light, strokes[last].lit == lit {
                    strokes[last].threads.addPath(thread)
                } else {
                    strokes.append((light, lit, thread))
                }
            }
            for stroke in strokes {
                let weight = (stroke.lit ? line + 0.2 : line) + (plain ? 0.5 : 0)
                context.stroke(
                    stroke.threads, with: .linearGradient(stroke.light, startPoint: .zero, endPoint: across),
                    style: StrokeStyle(lineWidth: weight, lineCap: .round, lineJoin: .round))
            }
            for index in 0..<LumenHeroThreads.count {
                drawRun(index, light: paint.light(index), width: size.width, in: &context)
            }
        }

        private func drawRun(_ index: Int, light: Gradient, width: CGFloat, in context: inout GraphicsContext) {
            let mood = shape.mood
            guard mood != .neutral else { return }
            let seed = Double((index * 37) % LumenHeroThreads.count) / Double(LumenHeroThreads.count)
            let turn = (time * (0.12 + 0.06 * seed) + seed * 7).truncatingRemainder(dividingBy: 1)
            let head = CGFloat(turn) * 1.35 - 0.1
            let lit = index < shape.litCount
            var strength: CGFloat = 1
            if !lit {
                strength -= LumenHeroCurrentShape.ease((head - 0.2) / 0.4)
            } else if mood == .deficit {
                strength -= LumenHeroCurrentShape.ease((head - 0.45) / 0.3)
            }
            strength *= LumenHeroCurrentShape.ease(head / 0.14)
            let span = shape.span(index, width: width)
            let (tail, front) = ((head - 0.22) * width, head * width)
            let (start, end) = (max(span.start, tail), min(span.end, front))
            guard strength > 0.02, end - start > 3 else { return }
            let color = dark ? Color.white : LumenHeroCurrentPaint.color(of: light, at: min(max(head - 0.05, 0), 1))
            strength *= dark ? 0.6 : 0.8
            let run = Gradient(stops: [
                .init(color: color.opacity(0), location: 0), .init(color: color.opacity(strength), location: 0.8),
                .init(color: color.opacity(0), location: 1),
            ])
            context.stroke(
                shape.part(index, width: width, from: start, to: end),
                with: .linearGradient(run, startPoint: CGPoint(x: tail, y: 0), endPoint: CGPoint(x: front, y: 0)),
                style: StrokeStyle(lineWidth: line + 0.7, lineCap: .butt, lineJoin: .round))
        }
    }

    private struct LumenHeroCurrentPaint: Sendable {
        let mood: LumenMood
        let stops: [Color]
        let income: Color
        let bright: Color
        let dim: Double
        let lit: Int
        let out: [Color]

        init(mood: LumenMood, tint: Color, dark: Bool, plain: Bool, lit: Int, spent: [LumenHeroPart]) {
            self.mood = mood
            stops = mood.arc(tint: tint)
            income = LumenMood.surplus.arc(tint: tint)[0]
            bright = dark ? .white : stops[1]
            dim = plain ? 0.7 : 0.4
            self.lit = lit
            let going = LumenHeroThreads.count - (mood == .deficit ? 0 : lit)
            let counts = LumenHeroThreads.split(spent.map(\.fraction), into: going)
            out = zip(spent, counts).flatMap { part, count in Array(repeating: part.color, count: count) }
        }

        static func glow(mood: LumenMood, color: Color) -> Gradient {
            Gradient(
                stops: mood == .surplus
                    ? [.init(color: color.opacity(0), location: 0.28), .init(color: color, location: 0.7)]
                    : [.init(color: color, location: 0.25), .init(color: color.opacity(0), location: 0.62)])
        }

        func light(_ index: Int) -> Gradient {
            let ink = Color.primary
            let end = 0.88 + 0.12 * CGFloat((index * 7) % 5) / 4
            if mood == .neutral {
                return Gradient(stops: [
                    .init(color: ink.opacity(0), location: 0), .init(color: ink.opacity(dim / 2), location: 0.1),
                    .init(color: ink.opacity(dim / 2), location: 0.8), .init(color: ink.opacity(0), location: end),
                ])
            }
            if index < lit, mood == .surplus {
                return Gradient(stops: [
                    .init(color: income.opacity(0), location: 0), .init(color: income.opacity(0.9), location: 0.07),
                    .init(color: stops[0], location: 0.3), .init(color: stops[1], location: 0.7),
                    .init(color: stops[1], location: 0.92), .init(color: bright, location: 1),
                ])
            }
            let place = index - (mood == .deficit ? 0 : lit)
            let category = out.indices.contains(place) ? out[place] : nil
            let last = category?.opacity(0.9) ?? ink.opacity(dim)
            let gone = (category ?? ink).opacity(0)
            if index < lit {
                return Gradient(stops: [
                    .init(color: bright, location: 0), .init(color: stops[0], location: 0.08),
                    .init(color: stops[1], location: 0.42), .init(color: last, location: 0.7),
                    .init(color: gone, location: end),
                ])
            }
            return Gradient(stops: [
                .init(color: income.opacity(0), location: 0), .init(color: income.opacity(0.9), location: 0.07),
                .init(color: income.opacity(0.8), location: 0.22), .init(color: last, location: 0.62),
                .init(color: gone, location: end),
            ])
        }

        static func color(of gradient: Gradient, at place: CGFloat) -> Color {
            let stops = gradient.stops
            guard let next = stops.firstIndex(where: { $0.location >= place }) else {
                return stops.last?.color ?? .clear
            }
            guard next > 0 else { return stops[0].color }
            let (before, after) = (stops[next - 1], stops[next])
            let span = after.location - before.location
            return before.color.mix(with: after.color, by: span > 0 ? (place - before.location) / span : 0)
        }
    }

    private struct LumenHeroCurrentShape: Sendable {
        let lit: Double
        let progress: Double
        let time: Double?
        let mood: LumenMood
        var wave = true

        private static let pitch: CGFloat = 2.3
        private static let lift: CGFloat = 22
        private static let sway: CGFloat = 4
        private static let sink: CGFloat = 7
        private static let pad: CGFloat = 5
        private static let step: CGFloat = 3

        static var height: CGFloat {
            lift + CGFloat(LumenHeroThreads.count) * pitch * 1.14 + sway * 2 + sink + pad * 2
        }

        var litCount: Int { mood == .neutral ? 0 : Int(lit.rounded(.up)) }

        static func ease(_ value: CGFloat) -> CGFloat {
            let part = min(max(value, 0), 1)
            return part * part * part * (part * (part * 6 - 15) + 10)
        }

        func span(_ index: Int, width: CGFloat) -> (start: CGFloat, end: CGFloat) {
            var start: CGFloat = 0
            var end = width
            if index < litCount {
                let middle = max(CGFloat(lit) - 1, 0) / 2
                let away = litCount > 1 ? abs(CGFloat(index) - middle) / max(middle, 1) : 0
                let inset = 14 + pow(away, 1.4) * min(CGFloat(litCount) * Self.pitch, 30)
                if mood == .deficit { start = inset } else { end = width - inset }
            }
            let drawn = min(max(progress * 1.3 - 0.3 * Double(index) / Double(LumenHeroThreads.count), 0), 1)
            return (start, start + (end - start) * CGFloat(drawn))
        }

        func thread(_ index: Int, width: CGFloat) -> Path {
            let span = span(index, width: width)
            return part(index, width: width, from: span.start, to: span.end)
        }

        func part(_ index: Int, width: CGFloat, from start: CGFloat, to end: CGFloat) -> Path {
            var points = stride(from: start, to: end, by: Self.step).map { offset in
                CGPoint(x: offset, y: level(index, at: offset, width: width))
            }
            points.append(CGPoint(x: end, y: level(index, at: end, width: width)))
            var path = Path()
            path.addLines(points)
            return path
        }

        private func level(_ index: Int, at offset: CGFloat, width: CGFloat) -> CGFloat {
            let part = offset / width
            let threads = CGFloat(LumenHeroThreads.count)
            var top = Self.lift + Self.pad + Self.sway + threads * Self.pitch * 0.57
            var turn: CGFloat = 1
            if let time, wave {
                let flow = CGFloat(time)
                turn += 0.14 * sin(part * .pi * 2.1 + 2.2 - flow * 0.3)
                top += Self.sway * sin(part * .pi * 1.6 + 0.3 - flow * 0.45)
                top += 0.5 * sin(part * .pi * 5 - flow * 1.1 + CGFloat(index) * 0.4)
            }
            top += (CGFloat(index) - (threads - 1) / 2) * Self.pitch * turn
            if index < litCount {
                let leave = width * 0.14 + CGFloat(index) * min(width * 0.013, width * 0.24 / CGFloat(max(lit, 1)))
                let along = mood == .deficit ? width - offset : offset
                let lifted = CGFloat(min(max(lit - Double(index), 0), 1))
                top -= Self.lift * Self.ease((along - leave) / (width * 0.34)) * lifted
                let gather = 0.35 * Self.ease((along - width * 0.7) / (width * 0.3))
                top -= (CGFloat(index) - max(CGFloat(lit) - 1, 0) / 2) * Self.pitch * turn * gather
            }
            if index >= litCount || mood == .deficit {
                let first = mood == .deficit ? 0 : litCount
                let below = CGFloat(index - first + 1) / CGFloat(LumenHeroThreads.count - first)
                top += Self.sink * below * Self.ease((part - 0.45) / 0.55)
            }
            return top
        }
    }
#endif
