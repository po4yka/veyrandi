#if os(iOS)
    import Combine
    import SwiftUI
    import VeyrandiPresentation

    @MainActor @Observable
    final class LumenScroll {
        var value = 0.0
        var away = false
        static let range = 200.0
    }

    struct LumenHeroLight: ViewModifier {
        let scroll: LumenScroll

        private static let full = 330.0
        private static let fade = 170.0

        func body(content: Content) -> some View {
            content
                .mask {
                    GeometryReader { proxy in
                        VStack(spacing: 0) {
                            Color.black.frame(height: min(Self.full, proxy.size.height * 0.4))
                            LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                                .frame(height: min(Self.fade, proxy.size.height * 0.2))
                            Color.clear
                        }
                    }
                    .ignoresSafeArea()
                }
                .opacity(1 - scroll.value)
        }
    }

    @MainActor @Observable
    final class LumenCover {
        var isDimmed = false
        var isHidden = false
        var isCovered: Bool { isDimmed || isHidden }
    }

    struct LumenBackdrop: View {
        let mood: LumenMood
        var animated = false
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.lumenClock) private var clock
        @State private var loop = LumenLoop()

        private static let seed = CGPoint(x: .random(in: 0...64), y: .random(in: 0...64))
        private static let period = 14400.0
        static let crown = 1.0
        static let reach = 420.0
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
                    LumenClockSource(clock: clock, paused: paused) { date in
                        LumenLightField(
                            mood: mood, seed: Self.seed, time: reduceMotion ? 0 : Self.time(loop.time(at: date)),
                            top: top, reach: Self.reach, crown: Self.crown * strength, base: Self.base * strength)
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
    }

    struct LumenRootBackdrop: ViewModifier {
        let mood: LumenMood
        var optics = false

        func body(content: Content) -> some View {
            content.modifier(LumenPageBackdrop(mood: mood, optics: optics)).toggleStyle(ShellSwitchStyle())
        }
    }

    struct LumenPageBackdrop: ViewModifier {
        let mood: LumenMood
        var optics = false
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.applicationLockSession) private var lock
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
        @Environment(\.horizontalSizeClass) private var width
        @Environment(\.lumenLightIsReady) private var isReady
        @Environment(\.lumenPageIsHidden) private var isHidden
        @State private var scroll = LumenScroll()
        @State private var onScreen = false
        @State private var cover = LumenCover()
        @State private var clock = LumenClock()
        @State private var inSheet: Bool?
        @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        @State private var hot = LumenLoop.isHot(ProcessInfo.processInfo.thermalState)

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
            let lights = animated && !scroll.away
            let usesOptics = optics && width == .compact && contrast != .increased && !reduceTransparency
            if optics {
                let page = LumenOpticsPage(
                    mood: mood, isActive: usesOptics, isShown: inSheet == false && isReady, animated: lights,
                    lowPower: lowPower, scroll: scroll)
                grounded(content.modifier(page), animated: animated, lights: lights, lit: !usesOptics)
            } else {
                grounded(content.environment(\.lumenOpticsLight, nil), animated: animated, lights: false, lit: false)
            }
        }

        private func grounded(_ content: some View, animated: Bool, lights: Bool, lit: Bool) -> some View {
            content
                .environment(\.lumenCover, cover)
                .scrollContentBackground(.hidden)
                .background {
                    Group {
                        LumenPageGround(onChange: { cover.isDimmed = $0 }, onSheet: { inSheet = $0 })
                            .ignoresSafeArea()
                        if inSheet == false, isReady, lit {
                            LumenBackdrop(mood: mood, animated: lights).modifier(LumenHeroLight(scroll: scroll))
                        }
                        LumenClockSource(clock: clock, paused: !animated) { _ in Color.clear }
                    }
                    .accessibilityHidden(true)
                }
                .lumenScrollSource(optics ? scroll : nil)
                .onAppear {
                    onScreen = true
                    hot = LumenLoop.isHot(ProcessInfo.processInfo.thermalState)
                }
                .onDisappear { onScreen = false }
                .onChange(of: isHidden, initial: true) { cover.isHidden = isHidden }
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
    }

    private struct LumenPageGround: UIViewRepresentable {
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
                backgroundColor = sheet ? nil : UIColor(Lumen.page)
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
        @Entry var lumenCover: LumenCover?
        @Entry var lumenLightIsReady = true
        @Entry var lumenPageIsHidden = false
    }

    extension View {
        func lumenPageHidden(_ isHidden: Bool) -> some View {
            transformEnvironment(\.lumenPageIsHidden) { $0 = $0 || isHidden }
        }

        func lumenPage() -> some View {
            modifier(LumenPageBackdrop(mood: .neutral)).toggleStyle(ShellSwitchStyle())
        }

        @ViewBuilder
        func lumenScrollSource(_ scroll: LumenScroll?) -> some View {
            if let scroll {
                onScrollGeometryChange(for: Double.self) { geometry in
                    min(max((geometry.contentOffset.y + geometry.contentInsets.top) / LumenScroll.range, 0), 1)
                } action: { _, value in
                    scroll.value = value
                    if scroll.away != (value >= 1) { scroll.away = value >= 1 }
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
