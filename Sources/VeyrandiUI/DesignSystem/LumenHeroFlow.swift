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
        @ScaledMetric(relativeTo: .body) var line: CGFloat = 1.4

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
        @ScaledMetric(relativeTo: .body) var line: CGFloat = 1.4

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
#endif
