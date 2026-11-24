#if os(iOS)
    import SwiftUI

    /// How far a root page is scrolled, from 0 (at rest) to 1 (`LumenScroll.range` points or more).
    @MainActor @Observable
    final class LumenScroll {
        var value = 0.0
        static let range = 200.0
    }

    /// The clock of one aurora loop. It counts only the time in which the loop runs, so a loop that stops and
    /// starts again continues from the frame at which it stopped (DESIGN.md section 10, Light in a transition).
    struct LumenLoop: Equatable, Sendable {
        /// The time that the loop ran before it last started or stopped, in seconds.
        private(set) var elapsed = 0.0
        private var resumed: Date?

        var isRunning: Bool { resumed != nil }

        mutating func set(running: Bool, at date: Date) {
            guard running != isRunning else { return }
            elapsed = time(at: date)
            resumed = running ? date : nil
        }

        /// The time of the field at `date`. It does not change while the loop is stopped.
        func time(at date: Date) -> Double {
            elapsed + (resumed.map { max(0, date.timeIntervalSince($0)) } ?? 0)
        }

        /// The conditions of the loop, the same for a root and a pushed page: the page is on screen in an active
        /// scene, no sheet is open above it, and Reduce Motion and Low Power Mode are off.
        static func runs(
            onScreen: Bool, sceneActive: Bool, covered: Bool, reduceMotion: Bool, lowPower: Bool
        ) -> Bool {
            onScreen && sceneActive && !covered && !reduceMotion && !lowPower
        }
    }

    /// The Lumen aurora: soft curtains of the mood colors behind a page. It is a part of its page: it stays in
    /// place while the page scrolls, and it moves with the page in a transition. The curtains are strongest
    /// under the bars (the crown) and weaker on the rest of the page. A scrolled page makes the crown shorter,
    /// so the cards have a calm ground. The curtains move only while `animated` is true; otherwise they hold
    /// their last frame, and Reduce Motion shows one still frame. A mood change crossfades the colors over
    /// `Motion.lumen`. Reduce Transparency and Increase Contrast lower the field.
    struct LumenBackdrop: View {
        let mood: LumenMood
        /// `LumenScroll.value` of the page.
        var scrolled = 0.0
        var animated = false
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
        @Environment(\.displayScale) private var displayScale
        @State private var loop = LumenLoop()

        /// The place of the noise for this launch, so each launch has its own pattern.
        private static let seed = CGPoint(x: .random(in: 0...64), y: .random(in: 0...64))
        /// The time of the field goes up for this many seconds and then down again, so the Float argument stays
        /// exact and the pattern never jumps.
        private static let period = 14400.0
        /// A curtain under the bars and a curtain on the rest of the page, as parts of `LumenMood.limits`. Page
        /// text can be at each place below the bars, so no part is more than 1.
        static let crown = 1.0
        static let base = 0.7
        /// A color on the near-black page shows more than a pastel on the light page, so dark mode has a part
        /// of the strength. The neutral mood has a smaller part: a root that tells no state of the month is
        /// quieter than the Overview root.
        static let dark = 0.75
        static let darkNeutral = 0.4
        /// The part of the strength with Increase Contrast. Text on the open page keeps 7:1 at this value;
        /// `LumenAuroraContrastTests` checks it. Lower the value, down to 0 (no aurora), when a text color or a
        /// stop changes and the test fails.
        static let increasedContrast = 0.4
        static let reducedTransparency = 0.4

        var body: some View {
            let calm = min(
                contrast == .increased ? Self.increasedContrast : 1,
                reduceTransparency ? Self.reducedTransparency : 1)
            let dark = mood == .neutral ? Self.darkNeutral : Self.dark
            let strength = calm * (colorScheme == .dark ? dark : 1)
            let paused = !animated || reduceMotion || strength == 0
            GeometryReader { proxy in
                ZStack {
                    let top = proxy.safeAreaInsets.top
                    // The depth below the bars at which the crown ends.
                    let reach = 420 - 240 * scrolled
                    TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: paused)) { context in
                        field(
                            time: reduceMotion ? 0 : Self.time(loop.time(at: context.date)), top: top,
                            reach: reach, crown: Self.crown * strength, base: Self.base * strength)
                    }
                    .id(mood)
                    .transition(.opacity)
                }
                .animation(reduceMotion ? Motion.fade : Motion.lumen, value: mood)
                .ignoresSafeArea()
            }
            .onChange(of: paused, initial: true) { loop.set(running: !paused, at: .now) }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }

        /// The time of the field for a time of the loop.
        private static func time(_ elapsed: Double) -> Double {
            let phase = elapsed.truncatingRemainder(dividingBy: 2 * period)
            return period - abs(phase - period)
        }

        private func field(time: Double, top: Double, reach: Double, crown: Double, base: Double) -> some View {
            // The alpha of a stop is its limit; the shader reads it as the strongest field of that color.
            let stops = zip(mood.stops, mood.limits(colorScheme)).map { $0.opacity($1) }
            return Rectangle().fill(.white)
                .colorEffect(
                    NativeShaderLibrary.library.lumenAurora(
                        .float(time), .color(stops[0]), .color(stops[1]), .color(stops[2]),
                        .float2(Self.seed), .float(top), .float(reach), .float(crown), .float(base),
                        .float(displayScale)))
        }
    }

    /// Puts the page color and the aurora behind a root page; see `LumenPageBackdrop`.
    struct LumenRootBackdrop: ViewModifier {
        let mood: LumenMood

        func body(content: Content) -> some View {
            content.modifier(LumenPageBackdrop(mood: mood))
        }
    }

    /// Puts the page color and the aurora behind a page, as a part of the page. The aurora moves only under the
    /// conditions of `LumenLoop.runs`. In each other condition it holds its frame, and the GPU draws no new
    /// frame of the field. `fadesIn` is for a pushed page: with Reduce Motion its light fades in over
    /// `Motion.reduced`.
    struct LumenPageBackdrop: ViewModifier {
        let mood: LumenMood
        var fadesIn = false
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var scroll = LumenScroll()
        @State private var onScreen = false
        @State private var covered = false
        @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled

        func body(content: Content) -> some View {
            let animated = LumenLoop.runs(
                onScreen: onScreen, sceneActive: scenePhase == .active, covered: covered,
                reduceMotion: reduceMotion, lowPower: lowPower)
            content
                .scrollContentBackground(.hidden)
                .background {
                    Lumen.page.ignoresSafeArea()
                    Light(mood: mood, animated: animated, scroll: scroll)
                        .opacity(fadesIn && reduceMotion && !onScreen ? 0 : 1)
                        .animation(Motion.settle(Motion.reduced), value: onScreen)
                    LumenCoverProbe { covered = $0 }
                }
                .onScrollGeometryChange(for: Double.self) { geometry in
                    min(max((geometry.contentOffset.y + geometry.contentInsets.top) / LumenScroll.range, 0), 1)
                } action: { _, value in
                    scroll.value = value
                }
                .onAppear { onScreen = true }
                .onDisappear { onScreen = false }
                .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
                    Task { @MainActor in lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled }
                }
        }

        /// Reads the scroll in its own view, so a change of it redraws only the aurora.
        private struct Light: View {
            let mood: LumenMood
            let animated: Bool
            let scroll: LumenScroll

            var body: some View {
                LumenBackdrop(mood: mood, scrolled: scroll.value, animated: animated)
            }
        }
    }

    /// Reports that a presentation covers the page: a sheet, an alert, or a menu above it. The system dims the
    /// tint of each view below a presentation, and a view gets `tintColorDidChange` for that change.
    private struct LumenCoverProbe: UIViewRepresentable {
        let onChange: (Bool) -> Void

        func makeUIView(context: Context) -> Probe {
            let probe = Probe()
            probe.isUserInteractionEnabled = false
            probe.isAccessibilityElement = false
            probe.onChange = onChange
            return probe
        }

        func updateUIView(_ probe: Probe, context: Context) {
            probe.onChange = onChange
        }

        final class Probe: UIView {
            var onChange: ((Bool) -> Void)?

            override func tintColorDidChange() {
                super.tintColorDidChange()
                onChange?(tintAdjustmentMode == .dimmed)
            }
        }
    }

    extension View {
        /// The surface of a pushed page and of the Settings cover: the page color and the neutral light behind
        /// the content (DESIGN.md section 9). Put the sections of the page on the veil with `lumenCard` or
        /// `lumenListRows`.
        func lumenPage() -> some View {
            modifier(LumenPageBackdrop(mood: .neutral, fadesIn: true))
        }

        /// The surface of a sheet: the system sheet background with no light (DESIGN.md section 9). It removes
        /// the opaque background of a form or a list. Put the sections on the veil with `lumenListRows`.
        func lumenSheet() -> some View {
            scrollContentBackground(.hidden)
        }
    }

    /// A loading placeholder bar. A band of light crosses it while it waits; Reduce Motion shows the plain fill.
    struct LumenPlaceholder: View {
        var width: CGFloat?
        var height: CGFloat = 16
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.scenePhase) private var scenePhase

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: min(height / 2, 10), style: .continuous)
            Group {
                if reduceMotion {
                    shape.fill(.fill.tertiary)
                } else {
                    // The band stops in an inactive scene and in Low Power Mode; the fill stays.
                    let paused = scenePhase != .active || ProcessInfo.processInfo.isLowPowerModeEnabled
                    TimelineView(.animation(minimumInterval: 1.0 / 60.0, paused: paused)) { context in
                        let seconds = context.date.timeIntervalSinceReferenceDate
                        let phase = seconds.truncatingRemainder(dividingBy: 1.4) / 1.4
                        GeometryReader { proxy in
                            shape.fill(.fill.tertiary)
                                .colorEffect(
                                    NativeShaderLibrary.library.lumenShimmer(.float2(proxy.size), .float(phase)))
                        }
                    }
                }
            }
            .frame(width: width, height: height)
            .accessibilityHidden(true)
        }
    }
#endif
