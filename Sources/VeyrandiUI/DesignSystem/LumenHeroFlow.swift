#if os(iOS)
    import SwiftUI

    /// A side of the hero current.
    enum LumenHeroSide: Hashable, Sendable {
        case income
        case spending
    }

    /// A part of the spending of the hero current: a category with its part of the spending and its color.
    struct LumenHeroPart: Equatable {
        let fraction: Double
        let color: Color
    }

    /// The hero current (docs/design/overview-visual-foundation.md, Halo): the cash flow as fine threads of light,
    /// the rays of the aurora. The current is the larger of the income and the spending. The lower threads are
    /// the money that came in and went out: their light goes out along the way. The upper threads are the
    /// difference. In a surplus they lift off the current and stay lit; in a deficit they come down into it from
    /// the leading side, in the deficit colors. The side of the lift tells the state without color. A neutral mood
    /// draws the current with no light.
    ///
    /// The current shows the same month as the summary sentence. The threads that go out take the colors of the
    /// categories of `spent`, each category with its part of the threads, so the eye sees where the money went.
    /// `pace` is the spending as a part of the income: more spending makes the flow faster.
    ///
    /// The current flows: a slow wave moves through its threads, and a light runs along each thread from the
    /// leading side to the trailing side. It flows only while it is on screen in an active scene, without Reduce
    /// Motion and without Low Power Mode; in each other condition it draws no new frame. The current draws from
    /// the leading edge when it first shows and draws again when `refill` changes (beat 3 of `LumenHeroMotion`).
    /// Reduce Motion shows the final current at once, with no flow.
    struct LumenHeroCurrent<Refill: Equatable>: View {
        /// The threads of the difference, from 0 to `LumenHeroThreads.count`.
        let lit: Int
        let mood: LumenMood
        var pace = 0.0
        var spent: [LumenHeroPart] = []
        /// A press on the hero makes the glow of the difference stronger.
        var pressed = false
        let refill: Refill
        @State private var shown = false
        @State private var appeared = false
        /// A current outside a scroll view gets no visibility change, so it starts as visible.
        @State private var visible = true
        @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        /// The flow time is `phase` plus the time from `origin` at the speed of the pace. A change of the pace
        /// or a pause moves the two values, so the flow goes on from its place with no jump.
        @State private var phase = 0.0
        @State private var origin = Date()
        @State private var pausedAt: Date?
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.scenePhase) private var scenePhase

        /// The time of the flow at `date`, in seconds at the speed of the pace. A paused flow keeps its time.
        private func flowTime(at date: Date, pace: Double) -> Double {
            phase + max((pausedAt ?? date).timeIntervalSince(origin), 0) * LumenHeroThreads.speed(pace: pace)
        }

        var body: some View {
            let flows = appeared && visible && scenePhase == .active && !reduceMotion && !lowPower
            KeyframeAnimator(initialValue: 1.0, trigger: refill) { progress in
                let drawn = reduceMotion ? 1 : (shown ? progress : 0)
                ZStack {
                    // The glow is not in the frames of the flow: a blur for each frame costs too much.
                    LumenHeroCurrentGlow(
                        lit: Double(lit), progress: drawn, press: pressed ? 1 : 0, time: reduceMotion ? 0 : nil,
                        mood: mood)
                    TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !flows)) { timeline in
                        LumenHeroCurrentBody(
                            lit: Double(lit), progress: drawn,
                            time: reduceMotion ? 0 : flowTime(at: timeline.date, pace: pace), mood: mood, spent: spent)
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
            // A current that the page scrolled away draws no new frame.
            .onScrollVisibilityChange(threshold: 0.05) { visible = $0 }
            .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
                Task { @MainActor in lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled }
            }
            .accessibilityHidden(true)
        }
    }

    /// The thread count of the hero current.
    enum LumenHeroThreads {
        static let count = 24

        /// The speed of the flow for `pace`, the spending as a part of the income: from about half of the base
        /// speed with no spending to about twice with spending far above the income.
        static func speed(pace: Double) -> Double {
            // `max(0, pace)` gives 0 for a value that is not a number.
            0.55 + 0.9 * min(1.5, max(0, pace))
        }

        /// The threads of the difference: its part of the larger of the two totals. A difference that is not zero
        /// has one thread or more, and so has the money that came in and went out.
        static func lit(income: Double, spending: Double) -> Int {
            let total = max(income, spending)
            guard total > 0, income != spending else { return 0 }
            let through = min(income, spending)
            let share = Int(((1 - through / total) * Double(count)).rounded())
            return min(max(share, 1), through > 0 ? count - 1 : count)
        }

        /// The threads of each part of `fractions`, for `threads` threads in all. Each part gets the whole
        /// threads of its share, and the threads that are left go to the parts with the largest remainders, so
        /// the counts add up to `threads`.
        static func split(_ fractions: [Double], into threads: Int) -> [Int] {
            // `max(0, value)` gives 0 for a value that is not a number.
            let parts = fractions.map { max(0, $0) }
            let total = parts.reduce(0, +)
            guard total > 0, total.isFinite, threads > 0 else { return parts.map { _ in 0 } }
            let shares = parts.map { $0 / total * Double(threads) }
            var counts = shares.map { Int($0) }
            let left = shares.indices.map { shares[$0] - Double(counts[$0]) }
            // With equal remainders the earlier part gets the thread.
            let order = shares.indices.sorted { left[$0] != left[$1] ? left[$0] > left[$1] : $0 < $1 }
            for index in order.prefix(max(threads - counts.reduce(0, +), 0)) { counts[index] += 1 }
            return counts
        }
    }

    /// The glow of the difference: its threads, wide and soft, under the sharp threads. It is a drawing of its own
    /// that changes only with the difference, the drawn part, and a press, so no frame of the flow has a blur.
    /// The threads of the flow move a few points around it. A larger difference has a stronger glow, and a press
    /// makes it stronger. Increase Contrast has no glow.
    private struct LumenHeroCurrentGlow: View, Animatable {
        var lit: Double
        var progress: Double
        /// The press on the hero, from 0 to 1.
        var press: Double
        /// The time of a current that does not flow; nil gives the middle form of a current that flows.
        let time: Double?
        let mood: LumenMood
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
            let shape = LumenHeroCurrentShape(lit: lit, progress: progress, time: time, mood: mood)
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

    /// The threads of the current and the light that runs along them. The thread count and the drawn part are
    /// animatable, so a change lifts or lowers the threads one after the other. One `Canvas` draws all threads in
    /// one layer; threads with the same light are one stroke, so a frame of the flow has few strokes.
    private struct LumenHeroCurrentBody: View, Animatable {
        /// The threads of the difference. A part of a thread shows only while the count changes.
        var lit: Double
        /// The part of the current that is drawn, from 0 to 1.
        var progress: Double
        /// The time of the flow in seconds, at the speed of the flow.
        let time: Double
        let mood: LumenMood
        let spent: [LumenHeroPart]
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
            let shape = LumenHeroCurrentShape(lit: lit, progress: progress, time: time, mood: mood)
            let frame = LumenHeroCurrentFrame(
                shape: shape,
                paint: LumenHeroCurrentPaint(
                    mood: mood, tint: Lumen.tint(palette), dark: dark, plain: plain, lit: shape.litCount, spent: spent),
                time: time, line: line, dark: dark, plain: plain)
            // A canvas shows each drawing on the main thread and waits for it. At 30 frames each second the main
            // thread then has no idle time, so the canvas draws on another thread. The frame is a value with no
            // main actor state, and the closure is `@Sendable`, so the drawing has no place on the main actor.
            return Canvas(rendersAsynchronously: true) { @Sendable context, size in
                frame.draw(in: &context, size: size)
            }
            .frame(height: LumenHeroCurrentShape.height)
            // The current runs with the reading direction: it draws left to right and mirrors as one image.
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
        }
    }

    /// One frame of the threads as values, for a drawing on a thread that is not the main thread.
    private struct LumenHeroCurrentFrame: Sendable {
        let shape: LumenHeroCurrentShape
        let paint: LumenHeroCurrentPaint
        /// The time of the flow in seconds, at the speed of the flow.
        let time: Double
        let line: CGFloat
        let dark: Bool
        let plain: Bool

        func draw(in context: inout GraphicsContext, size: CGSize) {
            // A current with no width has no place for a thread.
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

        /// The run of thread `index`: a short brighter part that moves from the leading side to the trailing
        /// side, so the eye sees the direction of the money. It goes out where the light of its thread goes out,
        /// and it stays to the head of a thread that keeps its light.
        private func drawRun(_ index: Int, light: Gradient, width: CGFloat, in context: inout GraphicsContext) {
            let mood = shape.mood
            guard mood != .neutral else { return }
            // Each thread has its own speed and its own start, so the runs do not move as one line.
            let seed = Double((index * 37) % LumenHeroThreads.count) / Double(LumenHeroThreads.count)
            let turn = (time * (0.12 + 0.06 * seed) + seed * 7).truncatingRemainder(dividingBy: 1)
            // The run is past the trailing edge before its turn starts again.
            let head = CGFloat(turn) * 1.35 - 0.1
            let lit = index < shape.litCount
            var strength: CGFloat = 1
            if !lit {
                strength -= LumenHeroCurrentShape.ease((head - 0.2) / 0.4)
            } else if mood == .deficit {
                strength -= LumenHeroCurrentShape.ease((head - 0.45) / 0.3)
            }
            // The run comes in with the light of the thread at the leading edge.
            strength *= LumenHeroCurrentShape.ease(head / 0.14)
            let span = shape.span(index, width: width)
            let (tail, front) = ((head - 0.22) * width, head * width)
            let (start, end) = (max(span.start, tail), min(span.end, front))
            guard strength > 0.02, end - start > 3 else { return }
            // White shows on the dark page only. On the light page the run is a heavier part in the color that
            // its thread has at that place, so a run never has a color that its thread does not have.
            let color = dark ? Color.white : LumenHeroCurrentPaint.color(of: light, at: min(max(head - 0.05, 0), 1))
            strength *= dark ? 0.6 : 0.8
            let run = Gradient(stops: [
                .init(color: color.opacity(0), location: 0), .init(color: color.opacity(strength), location: 0.8),
                .init(color: color.opacity(0), location: 1),
            ])
            // The light of the run has its place on the whole run, so a run that an edge cuts does not jump.
            context.stroke(
                shape.part(index, width: width, from: start, to: end),
                with: .linearGradient(run, startPoint: CGPoint(x: tail, y: 0), endPoint: CGPoint(x: front, y: 0)),
                style: StrokeStyle(lineWidth: line + 0.7, lineCap: .butt, lineJoin: .round))
        }
    }

    /// The colors of the current at one moment: the light of each thread along the width.
    private struct LumenHeroCurrentPaint: Sendable {
        let mood: LumenMood
        /// The two colors of the mood, from the start of a lit thread to its head.
        let stops: [Color]
        let income: Color
        /// The color of the head of a lit thread.
        let bright: Color
        /// The strength of the ink of a thread with no light and no category.
        let dim: Double
        let lit: Int
        /// The category color of each thread that goes out, from the first of them; a thread after the last
        /// color goes out in ink.
        let out: [Color]

        init(mood: LumenMood, tint: Color, dark: Bool, plain: Bool, lit: Int, spent: [LumenHeroPart]) {
            self.mood = mood
            stops = mood.arc(tint: tint)
            income = LumenMood.surplus.arc(tint: tint)[0]
            bright = dark ? .white : stops[1]
            dim = plain ? 0.7 : 0.4
            self.lit = lit
            // In a deficit all threads go out; in a surplus the threads below the difference do.
            let going = LumenHeroThreads.count - (mood == .deficit ? 0 : lit)
            let counts = LumenHeroThreads.split(spent.map(\.fraction), into: going)
            out = zip(spent, counts).flatMap { part, count in Array(repeating: part.color, count: count) }
        }

        /// The glow of the difference along the width: strong where the threads keep their light.
        static func glow(mood: LumenMood, color: Color) -> Gradient {
            Gradient(
                stops: mood == .surplus
                    ? [.init(color: color.opacity(0), location: 0.28), .init(color: color, location: 0.7)]
                    : [.init(color: color, location: 0.25), .init(color: color.opacity(0), location: 0.62)])
        }

        /// The light of thread `index` along the width.
        func light(_ index: Int) -> Gradient {
            let ink = Color.primary
            // The ends of the threads are not in one line.
            let end = 0.88 + 0.12 * CGFloat((index * 7) % 5) / 4
            if mood == .neutral {
                return Gradient(stops: [
                    .init(color: ink.opacity(0), location: 0), .init(color: ink.opacity(dim / 2), location: 0.1),
                    .init(color: ink.opacity(dim / 2), location: 0.8), .init(color: ink.opacity(0), location: end),
                ])
            }
            if index < lit, mood == .surplus {
                // A thread of a surplus: the income color, then the mood colors to a bright head.
                return Gradient(stops: [
                    .init(color: income.opacity(0), location: 0), .init(color: income.opacity(0.9), location: 0.07),
                    .init(color: stops[0], location: 0.3), .init(color: stops[1], location: 0.7),
                    .init(color: stops[1], location: 0.92), .init(color: bright, location: 1),
                ])
            }
            // A thread that goes out takes the color of its category on the way; with no category it is ink.
            let place = index - (mood == .deficit ? 0 : lit)
            let category = out.indices.contains(place) ? out[place] : nil
            let last = category?.opacity(0.9) ?? ink.opacity(dim)
            let gone = (category ?? ink).opacity(0)
            if index < lit {
                // A thread of a deficit: a bright head in the mood colors, then its last color as it goes out.
                return Gradient(stops: [
                    .init(color: bright, location: 0), .init(color: stops[0], location: 0.08),
                    .init(color: stops[1], location: 0.42), .init(color: last, location: 0.7),
                    .init(color: gone, location: end),
                ])
            }
            // The money that came in and went out: the income color, then its last color as it goes out.
            return Gradient(stops: [
                .init(color: income.opacity(0), location: 0), .init(color: income.opacity(0.9), location: 0.07),
                .init(color: income.opacity(0.8), location: 0.22), .init(color: last, location: 0.62),
                .init(color: gone, location: end),
            ])
        }

        /// The color of `gradient` at `place`, from 0 to 1.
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

    /// The form of the current at one moment: where each thread runs.
    private struct LumenHeroCurrentShape: Sendable {
        /// The threads of the difference, as the count changes.
        let lit: Double
        /// The part of the current that is drawn, from 0 to 1.
        let progress: Double
        /// The time of the flow in seconds, at the speed of the flow; nil gives the middle form, with no wave.
        let time: Double?
        let mood: LumenMood

        private static let pitch: CGFloat = 2.3
        private static let lift: CGFloat = 22
        private static let sway: CGFloat = 4
        private static let sink: CGFloat = 7
        private static let pad: CGFloat = 5
        /// The distance between two points of a thread.
        private static let step: CGFloat = 3

        static var height: CGFloat {
            lift + CGFloat(LumenHeroThreads.count) * pitch * 1.14 + sway * 2 + sink + pad * 2
        }

        /// The threads that have the light of the difference.
        var litCount: Int { mood == .neutral ? 0 : Int(lit.rounded(.up)) }

        static func ease(_ value: CGFloat) -> CGFloat {
            let part = min(max(value, 0), 1)
            return part * part * part * (part * (part * 6 - 15) + 10)
        }

        /// The drawn part of thread `index`, from the leading edge. The free end of a difference thread stops
        /// before its edge: the ends make a pointed head. The threads draw one after the other, the outer thread
        /// first.
        func span(_ index: Int, width: CGFloat) -> (start: CGFloat, end: CGFloat) {
            var start: CGFloat = 0
            var end = width
            if index < litCount {
                // The count as it changes, so the head keeps its form with no step.
                let middle = max(CGFloat(lit) - 1, 0) / 2
                let away = litCount > 1 ? abs(CGFloat(index) - middle) / max(middle, 1) : 0
                // The head stops before the edge, so the edge of the hero does not cut its glow.
                let inset = 14 + pow(away, 1.4) * min(CGFloat(litCount) * Self.pitch, 30)
                if mood == .deficit { start = inset } else { end = width - inset }
            }
            let drawn = min(max(progress * 1.3 - 0.3 * Double(index) / Double(LumenHeroThreads.count), 0), 1)
            return (start, start + (end - start) * CGFloat(drawn))
        }

        /// The drawn part of thread `index` as a line.
        func thread(_ index: Int, width: CGFloat) -> Path {
            let span = span(index, width: width)
            return part(index, width: width, from: span.start, to: span.end)
        }

        /// A part of thread `index` as a line.
        func part(_ index: Int, width: CGFloat, from start: CGFloat, to end: CGFloat) -> Path {
            var points = stride(from: start, to: end, by: Self.step).map { offset in
                CGPoint(x: offset, y: level(index, at: offset, width: width))
            }
            points.append(CGPoint(x: end, y: level(index, at: end, width: width)))
            var path = Path()
            path.addLines(points)
            return path
        }

        /// The vertical place of thread `index` at `offset` from the leading edge.
        private func level(_ index: Int, at offset: CGFloat, width: CGFloat) -> CGFloat {
            let part = offset / width
            let threads = CGFloat(LumenHeroThreads.count)
            var top = Self.lift + Self.pad + Self.sway + threads * Self.pitch * 0.57
            var turn: CGFloat = 1
            if let time {
                let flow = CGFloat(time)
                // The whole current sways, and it turns as a ribbon does: its threads come closer and part
                // again. The two waves move to the trailing side with the time.
                turn += 0.14 * sin(part * .pi * 2.1 + 2.2 - flow * 0.3)
                top += Self.sway * sin(part * .pi * 1.6 + 0.3 - flow * 0.45)
                // Each thread has a small wave of its own, so the current moves as water does.
                top += 0.5 * sin(part * .pi * 5 - flow * 1.1 + CGFloat(index) * 0.4)
            }
            top += (CGFloat(index) - (threads - 1) / 2) * Self.pitch * turn
            if index < litCount {
                // The threads leave the current one after the other, the outer thread first.
                let leave = width * 0.14 + CGFloat(index) * min(width * 0.013, width * 0.24 / CGFloat(max(lit, 1)))
                let along = mood == .deficit ? width - offset : offset
                let lifted = CGFloat(min(max(lit - Double(index), 0), 1))
                top -= Self.lift * Self.ease((along - leave) / (width * 0.34)) * lifted
                // The free ends come together: the light gathers at its head.
                let gather = 0.35 * Self.ease((along - width * 0.7) / (width * 0.3))
                top -= (CGFloat(index) - max(CGFloat(lit) - 1, 0) / 2) * Self.pitch * turn * gather
            }
            if index >= litCount || mood == .deficit {
                // The light that goes out sinks and parts.
                let first = mood == .deficit ? 0 : litCount
                let below = CGFloat(index - first + 1) / CGFloat(LumenHeroThreads.count - first)
                top += Self.sink * below * Self.ease((part - 0.45) / 0.55)
            }
            return top
        }
    }
#endif
