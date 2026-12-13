#if os(iOS)
    import Combine
    import SwiftUI

    @MainActor @Observable
    final class LumenScroll {
        var value = 0.0
        static let range = 200.0
    }

    @MainActor @Observable
    final class LumenCover {
        var isCovered = false
    }

    struct LumenBackdrop: View {
        let mood: LumenMood
        var scrolled = 0.0
        var animated = false
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.displayScale) private var displayScale
        @Environment(\.lumenClock) private var clock
        @State private var loop = LumenLoop()

        private static let seed = CGPoint(x: .random(in: 0...64), y: .random(in: 0...64))
        private static let period = 14400.0
        static let crown = 1.0
        static let base = 0.7
        nonisolated static let dark = 0.75
        nonisolated static let darkNeutral = 0.4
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
                    let reach = 420 - 240 * scrolled
                    LumenClockSource(clock: clock, paused: paused) { date in
                        field(
                            time: reduceMotion ? 0 : Self.time(loop.time(at: date)), top: top,
                            reach: reach, crown: Self.crown * strength, base: Self.base * strength)
                    }
                    .id(mood)
                    .transition(.opacity)
                }
                .animation(hidden ? nil : reduceMotion ? Motion.fade : Motion.lumen, value: mood)
                .ignoresSafeArea()
            }
            .onChange(of: paused, initial: true) { loop.set(running: !paused, at: .now) }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }

        private static func time(_ elapsed: Double) -> Double {
            let phase = elapsed.truncatingRemainder(dividingBy: 2 * period)
            return period - abs(phase - period)
        }

        private func field(time: Double, top: Double, reach: Double, crown: Double, base: Double) -> some View {
            let stops = zip(mood.stops, mood.limits(colorScheme)).map { $0.opacity($1) }
            return Rectangle().fill(.white)
                .colorEffect(
                    NativeShaderLibrary.library.lumenAurora(
                        .float(time), .color(stops[0]), .color(stops[1]), .color(stops[2]),
                        .float2(Self.seed), .float(top), .float(reach), .float(crown), .float(base),
                        .float(displayScale)))
        }
    }

    struct LumenRootBackdrop: ViewModifier {
        let mood: LumenMood
        var optics = false

        func body(content: Content) -> some View {
            content.modifier(LumenPageBackdrop(mood: mood, optics: optics))
        }
    }

    struct LumenPageBackdrop: ViewModifier {
        let mood: LumenMood
        var fadesIn = false
        var optics = false
        var splitScroll: LumenScroll?
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.applicationLockSession) private var lock
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
        @Environment(\.horizontalSizeClass) private var width
        @State private var scroll = LumenScroll()
        @State private var onScreen = false
        @State private var cover = LumenCover()
        @State private var clock = LumenClock()
        @State private var inSheet: Bool?
        @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        @State private var hot = LumenLoop.isHot(ProcessInfo.processInfo.thermalState)
        @Environment(\.lumenLightBehind) private var lightBehind

        private var moves: Bool {
            #if DEBUG
                if LumenLaunchArgument.stopped.contains("light") { return false }
            #endif
            return LumenLoop.Conditions(
                onScreen: onScreen, sceneActive: scenePhase == .active,
                covered: cover.isCovered || inSheet != false || lock?.shouldCover == true,
                reduceMotion: reduceMotion, lowPower: lowPower, hot: hot
            ).runs
        }

        func body(content: Content) -> some View {
            let animated = moves
            let usesOptics = optics && width == .compact && contrast != .increased && !reduceTransparency
            if lightBehind {
                content.environment(\.lumenOpticsLight, nil)
                    .scrollContentBackground(.hidden)
                    .containerBackground(.clear, for: .navigation)
                    .containerBackground(.clear, for: .navigationSplitView)
            } else if optics {
                let page = LumenOpticsPage(
                    mood: mood, isActive: usesOptics, isShown: inSheet == false, animated: animated,
                    lowPower: lowPower)
                lit(content.modifier(page), animated: animated, plain: !usesOptics)
            } else {
                lit(content.environment(\.lumenOpticsLight, nil), animated: animated, plain: true)
            }
        }

        private func lit(_ content: some View, animated: Bool, plain: Bool) -> some View {
            content
                .environment(\.lumenCover, cover)
                .scrollContentBackground(.hidden)
                .background {
                    Group {
                        if inSheet == false, plain {
                            Lumen.page.ignoresSafeArea()
                            Light(mood: mood, animated: animated, scroll: splitScroll ?? scroll)
                                .opacity(fadesIn && reduceMotion && !onScreen ? 0 : 1)
                                .animation(Motion.settle(Motion.reduced), value: onScreen)
                        }
                        LumenCoverProbe(onChange: { cover.isCovered = $0 }, onSheet: { inSheet = $0 })
                        if !plain {
                            LumenClockSource(clock: clock, paused: !animated) { _ in Color.clear }
                        }
                    }
                    .accessibilityHidden(true)
                }
                .lumenScrollSource(splitScroll == nil ? scroll : nil)
                .onAppear {
                    onScreen = true
                    hot = LumenLoop.isHot(ProcessInfo.processInfo.thermalState)
                }
                .onDisappear { onScreen = false }
                .onChange(of: animated, initial: true) { clock.driven = animated }
                .environment(\.lumenClock, clock)
                .onReceive(
                    NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange).receive(
                        on: DispatchQueue.main)
                ) { _ in
                    lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
                }
                .onReceive(
                    NotificationCenter.default.publisher(for: ProcessInfo.thermalStateDidChangeNotification)
                        .receive(on: DispatchQueue.main)
                ) { _ in
                    hot = LumenLoop.isHot(ProcessInfo.processInfo.thermalState)
                }
        }

        private struct Light: View {
            let mood: LumenMood
            let animated: Bool
            let scroll: LumenScroll

            var body: some View {
                LumenBackdrop(mood: mood, scrolled: scroll.value, animated: animated)
            }
        }
    }

    private struct LumenCoverProbe: UIViewRepresentable {
        let onChange: (Bool) -> Void
        let onSheet: (Bool) -> Void

        func makeUIView(context: Context) -> Probe {
            let probe = Probe()
            probe.isUserInteractionEnabled = false
            probe.isAccessibilityElement = false
            probe.onChange = onChange
            probe.onSheet = onSheet
            return probe
        }

        func updateUIView(_ probe: Probe, context: Context) {
            probe.onChange = onChange
            probe.onSheet = onSheet
        }

        final class Probe: UIView {
            var onChange: ((Bool) -> Void)?
            var onSheet: ((Bool) -> Void)?
            private var reportedDimmed: Bool?
            private var reportedSheet: Bool?

            override var accessibilityIdentifier: String? {
                get { nil }
                set { _ = newValue }
            }

            override func tintColorDidChange() {
                super.tintColorDidChange()
                let dimmed = tintAdjustmentMode == .dimmed
                guard dimmed != reportedDimmed else { return }
                reportedDimmed = dimmed
                Task { @MainActor [weak self] in self?.onChange?(dimmed) }
            }

            override func didMoveToWindow() {
                super.didMoveToWindow()
                guard window != nil else { return }
                let sheet = isInSheet
                guard sheet != reportedSheet else { return }
                reportedSheet = sheet
                Task { @MainActor [weak self] in self?.onSheet?(sheet) }
            }

            private var isInSheet: Bool {
                var responder = next
                while let current = responder {
                    if let controller = current as? UIViewController {
                        guard controller.presentingViewController != nil else { return false }
                        var top = controller
                        while let parent = top.parent { top = parent }
                        return ![.fullScreen, .overFullScreen].contains(top.modalPresentationStyle)
                    }
                    responder = current.next
                }
                return false
            }
        }
    }

    extension EnvironmentValues {
        @Entry var lumenLightBehind = false
        @Entry var lumenCover: LumenCover?
    }

    extension View {
        func lumenPage() -> some View {
            modifier(LumenPageBackdrop(mood: .neutral, fadesIn: true))
        }

        func lumenSplitPage(scroll: LumenScroll) -> some View {
            environment(\.lumenLightBehind, true)
                .modifier(LumenPageBackdrop(mood: .neutral, splitScroll: scroll))
        }

        @ViewBuilder
        func lumenScrollSource(_ scroll: LumenScroll?) -> some View {
            if let scroll {
                onScrollGeometryChange(for: Double.self) { geometry in
                    min(max((geometry.contentOffset.y + geometry.contentInsets.top) / LumenScroll.range, 0), 1)
                } action: { _, value in
                    scroll.value = value
                }
            } else {
                self
            }
        }

        func lumenSheet() -> some View {
            scrollContentBackground(.hidden)
        }
    }

    struct LumenPlaceholder: View {
        var width: CGFloat?
        var height: CGFloat = 16
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.applicationLockSession) private var lock

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: min(height / 2, 10), style: .continuous)
            Group {
                if reduceMotion {
                    shape.fill(.fill.tertiary)
                } else {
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
