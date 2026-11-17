#if os(iOS)
    import CoreMotion
    import SwiftUI

    /// The device tilt that moves the folds of the aurora. It runs only while a client asks for it:
    /// the hero is on screen, the scene is active, Reduce Motion is off, and Low Power Mode is off.
    ///
    /// The value is the gravity direction against its own slow average, so it shows a movement of the device and
    /// then returns to zero in a few seconds: a new way to hold the device does not leave the aurora off center.
    @MainActor @Observable
    final class LumenTilt {
        /// The tilt from -1 to 1 on each axis; zero is the device at rest in the hand.
        private(set) var value: CGSize = .zero
        @ObservationIgnored private let manager = CMMotionManager()
        /// The slow average of the gravity direction: the rest position.
        @ObservationIgnored private var rest: CGSize?

        /// The part of the gravity change that gives the full tilt: about 30 degrees.
        private static let range = 0.5
        /// The part of the way to the target that the value moves in one update, so the folds do not jump.
        private static let ease = 0.18
        /// The part of the way to the gravity direction that the rest position moves in one update.
        private static let recenter = 0.012

        var isRunning: Bool { manager.isDeviceMotionActive }

        func start() {
            guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive,
                !ProcessInfo.processInfo.isLowPowerModeEnabled
            else { return }
            // The rate of the aurora, so a tilt adds no frame.
            manager.deviceMotionUpdateInterval = 1.0 / 30.0
            rest = nil
            manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
                guard let gravity = motion?.gravity else { return }
                let direction = CGSize(width: gravity.x, height: gravity.y)
                MainActor.assumeIsolated { self?.update(direction) }
            }
        }

        func stop() {
            guard manager.isDeviceMotionActive else { return }
            manager.stopDeviceMotionUpdates()
            value = .zero
        }

        private func update(_ direction: CGSize) {
            let rest = rest ?? direction
            self.rest = CGSize(
                width: rest.width + (direction.width - rest.width) * Self.recenter,
                height: rest.height + (direction.height - rest.height) * Self.recenter)
            let target = CGSize(
                width: max(-1, min(1, (direction.width - rest.width) / Self.range)),
                height: max(-1, min(1, (direction.height - rest.height) / Self.range)))
            let next = CGSize(
                width: value.width + (target.width - value.width) * Self.ease,
                height: value.height + (target.height - value.height) * Self.ease)
            // Ignore a change that no one can see, so that a still device makes no new frames.
            if abs(next.width - value.width) > 0.002 || abs(next.height - value.height) > 0.002 {
                value = next
            }
        }
    }

    /// The Lumen aurora: a slow field of the mood colors behind the hero. It fades to the page before the first
    /// card. The field drifts only while `animated` is true; otherwise it holds its last frame, and Reduce Motion
    /// shows one still frame. A mood change crossfades the colors over `Motion.lumen`. Reduce Transparency and
    /// Increase Contrast lower the field, so the text over it keeps its contrast.
    struct LumenBackdrop: View {
        let mood: LumenMood
        var tilt: CGSize = .zero
        var animated = false
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
        @Environment(\.displayScale) private var displayScale

        /// The points above its bottom edge at which the field reaches its full strength: the top of the page.
        static let fade: CGFloat = 620
        /// How fast the field falls below that line. The pastel field of light mode takes more contrast from the
        /// secondary ink than the field of dark mode, so it falls faster. The values keep 4.5:1 for the hero
        /// caption under the brightest fold of each mood.
        static func steep(_ colorScheme: ColorScheme) -> Double { colorScheme == .dark ? 7 : 12 }

        var body: some View {
            let calm = contrast == .increased || reduceTransparency
            let intensity = (colorScheme == .dark ? 0.62 : 0.9) * (calm ? 0.4 : 1) * (mood == .neutral ? 0.7 : 1)
            ZStack {
                TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !animated || reduceMotion)) { context in
                    // The hour wrap keeps the Float argument exact.
                    let seconds = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 3600)
                    field(time: reduceMotion ? 0 : seconds, intensity: intensity)
                }
                .id(mood)
                .transition(.opacity)
            }
            .animation(reduceMotion ? Motion.fade : Motion.lumen, value: mood)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }

        private func field(time: Double, intensity: Double) -> some View {
            let stops = mood.stops(tint: Lumen.tint(palette))
            return GeometryReader { proxy in
                Rectangle().fill(.white)
                    .colorEffect(
                        NativeShaderLibrary.library.lumenAurora(
                            .float2(proxy.size), .float(time), .color(stops[0]), .color(stops[1]),
                            .color(stops[2]), .float2(reduceMotion ? .zero : tilt), .float(Self.fade),
                            .float(Self.steep(colorScheme)), .float(intensity), .float(displayScale)))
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
