#if os(iOS)
    import SwiftUI

    struct LumenUnitRingBand: View, Animatable {
        var progress: Double
        let center: CGPoint
        let reach: Double

        static func reach(from origin: CGPoint, in frame: CGRect) -> Double {
            hypot(max(origin.x - frame.minX, frame.maxX - origin.x), max(origin.y - frame.minY, frame.maxY - origin.y))
                + 60
        }

        var animatableData: Double {
            get { progress }
            set { progress = newValue }
        }

        var body: some View {
            let light = LumenMood.life.stops[0].opacity(0.5 * sin(.pi * min(max(progress, 0), 1)))
            Rectangle().fill(.white)
                .colorEffect(
                    NativeShaderLibrary.library.veyrandiRingLight(
                        .float2(center), .float(progress * reach), .float(26), .color(light)))
        }
    }

    struct LumenUnitPhase: ViewModifier {
        @Environment(\.lifeTimeUnit) private var unit
        @Environment(ShellState.self) private var shell: ShellState?
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var shown: Bool?
        @State private var center = CGPoint.zero
        @State private var pending: Task<Void, Never>?

        func body(content: Content) -> some View {
            content
                .environment(\.lifeTimeUnit, shown ?? unit)
                .onGeometryChange(for: CGPoint.self) {
                    let frame = $0.frame(in: .global)
                    return CGPoint(x: frame.midX, y: frame.midY)
                } action: {
                    center = $0
                }
                .onAppear { shown = unit }
                .onChange(of: unit) { _, next in follow(next) }
        }

        private func follow(_ next: Bool) {
            pending?.cancel()
            guard !reduceMotion, !ProcessInfo.processInfo.isLowPowerModeEnabled, let shell,
                let origin = shell.unitRingOrigin, let started = shell.unitRingStarted,
                Date().timeIntervalSince(started) < 0.3, !shell.unitRingFrame.isEmpty
            else {
                shown = next
                return
            }
            let reach = LumenUnitRingBand.reach(from: origin, in: shell.unitRingFrame)
            let part = min(hypot(center.x - origin.x, center.y - origin.y) / reach, 1)
            let delay = Motion.seconds(Motion.lumenDuration) * Motion.settleTime(reaching: next ? part : 1 - part)
            pending = Task {
                try? await Task.sleep(for: .seconds(delay))
                guard !Task.isCancelled else { return }
                withAnimation(Motion.settle(Motion.short)) { shown = next }
            }
        }
    }

    extension View {
        func lumenUnitPhase() -> some View { modifier(LumenUnitPhase()) }
    }
#endif
