#if os(iOS) && DEBUG
    import SwiftUI

    struct LumenLabGoalPaint {
        static let thread: CGFloat = 1.4
        static let head: CGFloat = 3
        static let body = 0.24
        static let inner = (start: 0.3, end: 0.65)
        static let edge = (start: 0.55, end: 1.0)
        static let glow = 0.3
        static let plainGain: CGFloat = 0.6

        let colors: [Color]
        let ink: Color
        let dark: Bool
        let plain: Bool
        let hidden: Bool
        let glass: Bool

        var weight: CGFloat { Self.thread + (plain ? Self.plainGain : 0) }

        func weight(pitch: CGFloat) -> CGFloat { min(weight, pitch - 0.9) }
        var out: Color { ink.opacity(LumenLabThread.out) }
        var guide: Color { ink.opacity(NativeChartStyle.guideOpacity) }
        var lit: Color { colors[1] }
        var glows: Bool { dark && !plain }

        func fill(_ shape: Path, in context: inout GraphicsContext) {
            if glows {
                var light = context
                light.addFilter(.shadow(color: lit.opacity(0.7), radius: Self.head * 2))
                light.fill(shape, with: .color(lit))
            } else {
                context.fill(shape, with: .color(lit))
            }
        }

        func glow(_ threads: Path, in context: inout GraphicsContext) {
            guard glows else { return }
            var light = context
            light.addFilter(.blur(radius: 7))
            light.stroke(
                threads, with: .color(lit.opacity(Self.glow)),
                style: StrokeStyle(lineWidth: weight * 2.6, lineJoin: .round))
        }
    }

    struct LumenLabGoalFilm: ViewModifier {
        let wave: Double
        let origin: CGPoint
        let reach: CGFloat
        let edge: Bool
        let field: Bool
        let mood: LumenMood
        @Environment(\.self) private var environment
        @Environment(\.lumenLight) private var light
        @Environment(\.layoutDirection) private var direction

        func body(content: Content) -> some View {
            let passes = wave > 0 && wave < 1
            var emission = environment
            emission.colorScheme = .dark
            let stops = mood.stops.map { Color($0.resolve(in: emission)) }
            let lean = direction == .rightToLeft ? -light.dx : light.dx
            return
                content
                .colorEffect(
                    NativeShaderLibrary.library.lumenGoalFilm(
                        .float2(origin), .float(LumenLabGoalMath.front(phase: wave, reach: Double(reach))),
                        .float(LumenLabGoalMath.bandWidth), .float2(lean, light.dy), .color(stops[0]),
                        .color(stops[1]), .color(stops[2]), .float(field ? 1 : 0),
                        .float(LumenLabGoalMath.strength(phase: wave)), .float(edge ? 1 : 0)),
                    isEnabled: passes
                )
                .opacity(edge && !passes ? 0 : 1)
        }
    }

    struct LumenLabGoalMoment: ViewModifier {
        let wave: Double
        let origin: CGPoint
        let reach: CGFloat
        let fieldFilm: Bool
        let mood: LumenMood
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

        private var light: Color { mood.stops[1] }

        func body(content: Content) -> some View {
            content
                .background { caustic }
                .lumenCard()
                .overlay { edge }
                .background { fieldRing }
        }

        @ViewBuilder private var caustic: some View {
            let pulse = LumenLabGoalMath.pulse(phase: wave)
            if pulse > 0, contrast != .increased, !reduceTransparency {
                let peak = (colorScheme == .dark ? 0.4 : 0.5) * pulse
                let radius = LumenLabGoalSample.causticRadius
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
                .modifier(
                    LumenLabGoalFilm(
                        wave: wave, origin: origin, reach: reach, edge: true, field: fieldFilm, mood: mood)
                )
                .allowsHitTesting(false)
        }

        @ViewBuilder private var fieldRing: some View {
            let strength = LumenLabGoalMath.strength(phase: wave) * (1 - wave)
            let front = CGFloat(LumenLabGoalMath.front(phase: wave, reach: Double(reach)))
            if strength > 0, front > 0 {
                let dark = colorScheme == .dark
                Circle()
                    .stroke(
                        (dark ? Color.white : light).opacity((dark ? 0.3 : 0.5) * strength),
                        lineWidth: LumenLabGoalSample.fieldRing
                    )
                    .blur(radius: LumenLabGoalSample.fieldRing / 2)
                    .frame(width: front * 2, height: front * 2)
                    .position(origin)
                    .blendMode(dark ? .plusLighter : .normal)
                    .allowsHitTesting(false)
            }
        }
    }
#endif
