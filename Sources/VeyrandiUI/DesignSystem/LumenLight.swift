#if os(iOS)
    import CoreMotion
    import SwiftUI

    /// The device tilt that moves the Lumen light and the hero sheen. It runs only while a client asks for it:
    /// the hero is on screen, the scene is active, Reduce Motion is off, and Low Power Mode is off.
    @MainActor @Observable
    final class LumenTilt {
        /// The tilt from -1 to 1 on each axis; zero is the device at rest in the hand.
        private(set) var value: CGSize = .zero
        @ObservationIgnored private let manager = CMMotionManager()
        @ObservationIgnored private var reference: CMAttitude?

        var isRunning: Bool { manager.isDeviceMotionActive }

        func start() {
            guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive,
                !ProcessInfo.processInfo.isLowPowerModeEnabled
            else { return }
            manager.deviceMotionUpdateInterval = 1.0 / 60.0
            reference = nil
            manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
                guard let self, let attitude = motion?.attitude.copy() as? CMAttitude else { return }
                if let reference { attitude.multiply(byInverseOf: reference) } else { reference = attitude }
                let next = CGSize(
                    width: max(-1, min(1, attitude.roll / 0.5)), height: max(-1, min(1, attitude.pitch / 0.5)))
                // Ignore a change that no one can see, so that a still device makes no new frames.
                if abs(next.width - value.width) > 0.004 || abs(next.height - value.height) > 0.004 {
                    value = next
                }
            }
        }

        func stop() {
            guard manager.isDeviceMotionActive else { return }
            manager.stopDeviceMotionUpdates()
            value = .zero
        }
    }

    /// The Lumen light: a mesh of the mood stops that fades to the page before the first card. A mood change moves
    /// the colors over `Motion.lumen`. A tilt moves the inner points a little, so the light has depth. The grain
    /// shader removes the 8-bit bands.
    struct LumenBackdrop: View {
        let mood: LumenMood
        var tilt: CGSize = .zero
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.displayScale) private var displayScale

        var body: some View {
            let stops = mood.stops(tint: Color(ShellTint.assetName(for: palette), bundle: .module))
            let shiftX = Float(reduceMotion ? 0 : tilt.width * 0.06)
            let shiftY = Float(reduceMotion ? 0 : tilt.height * 0.04)
            MeshGradient(
                width: 3, height: 3,
                points: [
                    [0, 0], [0.5, 0], [1, 0],
                    [0, 0.45 + shiftY], [0.5 + shiftX, 0.5 + shiftY], [1, 0.4 - shiftY],
                    [0, 1], [0.5, 1], [1, 1],
                ],
                colors: [
                    stops[1], stops[0], stops[2],
                    stops[0].opacity(0.75), stops[2], stops[1].opacity(0.7),
                    Lumen.page.opacity(0), Lumen.page.opacity(0), Lumen.page.opacity(0),
                ],
                smoothsColors: true
            )
            .colorEffect(NativeShaderLibrary.library.lumenGrain(.float(1.5), .float(displayScale)))
            .opacity(contrast == .increased ? 0.55 : 1)
            .animation(reduceMotion ? Motion.fade : Motion.lumen, value: mood)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    /// The specular edge of the hero plate. With the tilt off, the light stays at the top: a static highlight.
    struct LumenSheen: View {
        var tilt: CGSize = .zero
        var cornerRadius: CGFloat = Lumen.cardRadius
        @Environment(\.colorScheme) private var colorScheme

        var body: some View {
            GeometryReader { proxy in
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(.white, lineWidth: 1.2)
                    .colorEffect(
                        NativeShaderLibrary.library.lumenSheen(
                            .float2(proxy.size),
                            .float2(CGSize(width: tilt.width * 0.9, height: -1 + abs(tilt.height) * 0.3)),
                            .float(colorScheme == .dark ? 0.55 : 0.9)))
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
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

    /// Income against spending as one bar: the income part in the income color, the spending part in ink. The
    /// ratio reads at a glance; the exact amounts stay in the text under the bar.
    struct LumenSplitBar: View {
        /// The income share from 0 to 1 of the sum of income and spending.
        let incomeShare: Double
        @ScaledMetric(relativeTo: .body) private var height: CGFloat = 8
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            GeometryReader { proxy in
                let gap: CGFloat = 3
                let share = max(0, min(1, incomeShare))
                let incomeWidth = share == 0 ? 0 : max(height, (proxy.size.width - gap) * share)
                HStack(spacing: share == 0 || share == 1 ? 0 : gap) {
                    Capsule().fill(Lumen.income).frame(width: incomeWidth)
                    Capsule().fill(Color.primary.opacity(0.82))
                }
            }
            .frame(height: height)
            .animation(reduceMotion ? nil : Motion.settle(), value: incomeShare)
            .accessibilityHidden(true)
        }
    }
#endif
