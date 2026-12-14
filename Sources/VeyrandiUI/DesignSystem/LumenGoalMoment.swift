#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct LumenGoalFilm: ViewModifier {
        let wave: Double
        let origin: CGPoint
        let reach: CGFloat
        let edge: Bool
        @Environment(\.self) private var environment
        @Environment(\.lumenLight) private var light
        @Environment(\.layoutDirection) private var direction

        func body(content: Content) -> some View {
            let passes = wave > 0 && wave < 1
            var emission = environment
            emission.colorScheme = .dark
            let stops = LumenMood.neutral.stops.map { Color($0.resolve(in: emission)) }
            let lean = direction == .rightToLeft && !edge ? -light.dx : light.dx
            return
                content
                .colorEffect(
                    NativeShaderLibrary.library.lumenGoalFilm(
                        .float2(origin), .float(LumenGoalMath.front(phase: wave, reach: Double(reach))),
                        .float(LumenGoalMath.bandWidth), .float2(lean, light.dy), .color(stops[0]),
                        .color(stops[1]), .color(stops[2]), .float(LumenGoalMath.strength(phase: wave)),
                        .float(edge ? 1 : 0)),
                    isEnabled: passes
                )
                .opacity(edge && !passes ? 0 : 1)
        }
    }

    struct LumenGoalMoment: ViewModifier {
        static let pass = Duration.milliseconds(1500)
        static let causticRadius: CGFloat = 130
        static let fieldRing: CGFloat = 14

        let wave: Double
        let origin: CGPoint
        let reach: CGFloat
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

        private var light: Color { LumenMood.neutral.stops[1] }

        func body(content: Content) -> some View {
            content
                .background { caustic }
                .lumenCard()
                .overlay { edge }
                .background { fieldRing }
        }

        @ViewBuilder private var caustic: some View {
            let pulse = LumenGoalMath.pulse(phase: wave)
            if pulse > 0, contrast != .increased, !reduceTransparency {
                let peak = (colorScheme == .dark ? 0.4 : 0.5) * pulse
                let radius = Self.causticRadius
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [light.opacity(peak), light.opacity(0)], center: .center, startRadius: 0,
                            endRadius: radius)
                    )
                    .frame(width: radius * 2, height: radius * 2)
                    .position(origin)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipShape(.rect(cornerRadius: Lumen.cardRadius, style: .continuous))
                    .padding(-Lumen.cardPadding)
                    .allowsHitTesting(false)
            }
        }

        private var edge: some View {
            RoundedRectangle(cornerRadius: Lumen.cardRadius, style: .continuous)
                .strokeBorder(.white, lineWidth: 2)
                .modifier(LumenGoalFilm(wave: wave, origin: origin, reach: reach, edge: true))
                .allowsHitTesting(false)
        }

        @ViewBuilder private var fieldRing: some View {
            let strength = LumenGoalMath.strength(phase: wave) * (1 - wave)
            let front = CGFloat(LumenGoalMath.front(phase: wave, reach: Double(reach)))
            if strength > 0, front > 0 {
                let dark = colorScheme == .dark
                Circle()
                    .stroke(
                        (dark ? Color.white : light).opacity((dark ? 0.3 : 0.5) * strength), lineWidth: Self.fieldRing
                    )
                    .blur(radius: Self.fieldRing / 2)
                    .frame(width: front * 2, height: front * 2)
                    .position(origin)
                    .blendMode(dark ? .plusLighter : .normal)
                    .allowsHitTesting(false)
            }
        }
    }
#endif
