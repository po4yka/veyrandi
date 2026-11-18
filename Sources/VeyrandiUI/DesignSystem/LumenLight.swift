#if os(iOS)
    import SwiftUI

    /// How far a root page is scrolled, from 0 (at rest) to 1 (`LumenScroll.range` points or more).
    @MainActor @Observable
    final class LumenScroll {
        var value = 0.0
        static let range = 200.0
    }

    /// The Lumen aurora: soft curtains of the mood colors, fixed to the screen behind a root page. The curtains
    /// are strongest under the bars (the crown) and weaker on the rest of the page. A scrolled page makes the
    /// crown shorter, so the cards have a calm ground. The curtains move only while `animated` is true;
    /// otherwise they hold their last frame, and Reduce Motion shows one still frame. A mood change crossfades
    /// the colors over `Motion.lumen`. Reduce Transparency and Increase Contrast lower the field.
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

        /// The place of the noise for this launch, so each launch has its own pattern.
        private static let seed = CGPoint(x: .random(in: 0...64), y: .random(in: 0...64))
        private static let start = Date()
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

        var body: some View {
            let calm = contrast == .increased || reduceTransparency
            let dark = mood == .neutral ? Self.darkNeutral : Self.dark
            let strength = (calm ? 0.4 : 1) * (colorScheme == .dark ? dark : 1)
            GeometryReader { proxy in
                ZStack {
                    let paused = !animated || reduceMotion
                    let top = proxy.safeAreaInsets.top
                    // The depth below the bars at which the crown ends.
                    let reach = 420 - 240 * scrolled
                    TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: paused)) { context in
                        field(
                            time: reduceMotion ? 0 : Self.time(at: context.date), top: top, reach: reach,
                            crown: Self.crown * strength, base: Self.base * strength)
                    }
                    .id(mood)
                    .transition(.opacity)
                }
                .animation(reduceMotion ? Motion.fade : Motion.lumen, value: mood)
                .ignoresSafeArea()
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }

        private static func time(at date: Date) -> Double {
            let phase = date.timeIntervalSince(start).truncatingRemainder(dividingBy: 2 * period)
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

    /// Puts the page color and the aurora behind a root page, fixed to the screen. The aurora moves only while
    /// the root is on screen in an active scene, without Reduce Motion and without Low Power Mode. In each other
    /// condition the GPU draws no new frame of the field.
    struct LumenRootBackdrop: ViewModifier {
        let mood: LumenMood
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var scroll = LumenScroll()
        @State private var onScreen = false
        @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled

        func body(content: Content) -> some View {
            content
                .scrollContentBackground(.hidden)
                .background {
                    Lumen.page.ignoresSafeArea()
                    Light(
                        mood: mood, animated: onScreen && scenePhase == .active && !reduceMotion && !lowPower,
                        scroll: scroll)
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
