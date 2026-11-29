#if os(iOS) && DEBUG
    import SwiftUI

    enum LumenLabFilm {
        static let pass = Duration.milliseconds(1500)
        static let ring: CGFloat = 96
        static let size = CGSize(width: ring, height: ring)
    }

    private struct LumenLabFilmEffect: ViewModifier, Animatable {
        var phase: Double
        let edge: Bool
        let size: CGSize

        var animatableData: Double {
            get { phase }
            set { phase = newValue }
        }

        private var passes: Bool { phase > 0 && phase < 1 }

        func body(content: Content) -> some View {
            content
                .colorEffect(
                    NativeShaderLibrary.library.lumenFilm(
                        .float2(size), .float(phase), .float(1), .float(edge ? 1 : 0)),
                    isEnabled: passes
                )
                .opacity(edge && !passes ? 0 : 1)
        }
    }

    struct LumenLabGoalCard: View {
        @State private var reached = LumenLabLaunch.film != nil
        @State private var phase = LumenLabLaunch.film ?? 0
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.accessibilityDimFlashingLights) private var dimFlashing
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.nativePalette) private var palette

        private var passes: Bool { !reduceMotion && !dimFlashing && contrast != .increased }

        var body: some View {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 16) {
                    ring
                    VStack(alignment: .leading, spacing: 4) {
                        Text(verbatim: "Vacation fund").font(.headline)
                        Text(verbatim: reached ? "Reached today" : "1,840 € of 2,000 €")
                            .font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                    }
                }
                Button {
                    reached ? reset() : reach()
                } label: {
                    Text(verbatim: reached ? "Reset" : "Reach the goal")
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("lumenLab.goal.action")
            }
            .lumenCard()
            .overlay {
                GeometryReader { proxy in
                    RoundedRectangle(cornerRadius: Lumen.cardRadius, style: .continuous)
                        .strokeBorder(.white, lineWidth: 2)
                        .modifier(LumenLabFilmEffect(phase: phase, edge: true, size: proxy.size))
                }
                .allowsHitTesting(false)
            }
            .nativeResultHaptic(.success, when: reached)
        }

        private var ring: some View {
            let tint = Lumen.tint(palette)
            return ZStack {
                Circle().stroke(LumenTrack(ink: OverviewColors(palette: palette).ink), lineWidth: 10)
                Circle().trim(from: 0, to: reached ? 1 : 0.92)
                    .stroke(tint, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .modifier(LumenLabFilmEffect(phase: phase, edge: false, size: LumenLabFilm.size))
                if reached {
                    Image(systemName: "checkmark").font(.title2.weight(.semibold)).foregroundStyle(tint)
                } else {
                    Text(verbatim: "92 %").font(.headline).monospacedDigit()
                }
            }
            .frame(width: LumenLabFilm.ring, height: LumenLabFilm.ring)
            .animation(reduceMotion ? nil : Motion.settle(Motion.lumenDuration), value: reached)
        }

        private func reach() {
            reached = true
            guard passes else { return }
            withAnimation(Motion.settle(LumenLabFilm.pass).delay(Motion.seconds(Motion.medium))) { phase = 1 }
        }

        private func reset() {
            var still = Transaction()
            still.disablesAnimations = true
            withTransaction(still) {
                reached = false
                phase = 0
            }
        }
    }
#endif
