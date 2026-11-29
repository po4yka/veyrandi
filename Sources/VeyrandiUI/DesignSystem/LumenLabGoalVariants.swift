#if os(iOS) && DEBUG
    import SwiftUI

    enum LumenLabGoalForm: String, CaseIterable, Identifiable, Sendable {
        case full
        case dim
        case still

        var id: String { rawValue }

        var title: String {
            switch self {
            case .full: "Full"
            case .dim: "Dim flashing"
            case .still: "Reduce Motion"
            }
        }
    }

    enum LumenLabGoalSample {
        static let fraction = 0.92
        static let space = "lumenLab.goal"
        static let title = "Vacation fund"
        static let percent = "92 %"
        static let saved = "1,840 € of 2,000 €"
        static let full = "2,000 € of 2,000 €"
        static let left = "160 € left"
        static let reached = "Reached 28 Nov"
        static let masked = "•••"
        static let pass = Duration.milliseconds(1500)
        static let causticRadius: CGFloat = 130
        static let fieldRing: CGFloat = 14
    }

    struct LumenLabGoalElement: View, Animatable {
        let build: LumenLabGoalBuild
        let mood: LumenMood
        var closing: Double
        var wave: Double
        let closed: Bool
        let done: Bool
        let hidden: Bool
        let fieldFilm: Bool
        @State private var size = CGSize.zero
        @State private var mark = CGRect.zero
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.layoutDirection) private var direction

        var animatableData: AnimatablePair<Double, Double> {
            get { AnimatablePair(closing, wave) }
            set {
                closing = newValue.first
                wave = newValue.second
            }
        }

        private var plain: Bool { contrast == .increased }
        private var large: Bool { textSize.isAccessibilitySize }
        private var mirrored: Bool { build.isStrip && direction == .rightToLeft }
        private var bleed: CGFloat { build.isStrip ? LumenLabGoalStrip.bleed : LumenLabGoalDraw.bleed }

        private var paint: LumenLabGoalPaint {
            LumenLabGoalPaint(
                colors: mood.arc(tint: Lumen.tint(palette)), ink: OverviewColors(palette: palette).ink,
                dark: colorScheme == .dark, plain: plain, hidden: hidden, glass: !plain && !reduceTransparency)
        }

        private var source: CGPoint {
            guard build.isStrip else {
                let middle = LumenLabGoalDraw.side / 2 + bleed
                return CGPoint(x: middle, y: middle - LumenLabGoalDraw.closure(build))
            }
            let canvas = CGSize(width: mark.width + 2 * bleed, height: mark.height + 2 * bleed)
            return LumenLabGoalStrip(converges: build == .focus, size: canvas).targetPoint
        }

        private var origin: CGPoint {
            CGPoint(
                x: mirrored ? mark.maxX + bleed - source.x : mark.minX - bleed + source.x,
                y: mark.minY - bleed + source.y)
        }

        private var pool: CGPoint { build.isStrip ? origin : CGPoint(x: mark.midX, y: mark.midY) }

        private var reach: CGFloat {
            LumenLabGoalMath.reach(originX: origin.x, originY: origin.y, width: size.width, height: size.height)
        }

        var body: some View {
            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .modifier(
                    LumenLabGoalMoment(
                        wave: wave, origin: origin, pool: pool, reach: reach, fieldFilm: fieldFilm, mood: mood)
                )
                .coordinateSpace(.named(LumenLabGoalSample.space))
                .onGeometryChange(for: CGSize.self) {
                    $0.size
                } action: {
                    size = $0
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: LumenLabGoalSample.title))
                .accessibilityValue(Text(verbatim: spoken))
                .accessibilityIdentifier("lumenLab.goal.card")
        }

        private var spoken: String {
            if hidden { return done ? LumenLabGoalSample.reached : "Amounts hidden" }
            return done
                ? "\(LumenLabGoalSample.reached). \(LumenLabGoalSample.full)"
                : "92 percent. \(LumenLabGoalSample.saved). \(LumenLabGoalSample.left)"
        }

        @ViewBuilder private var content: some View {
            let row =
                large
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
            if build.isStrip {
                VStack(alignment: .leading, spacing: 12) {
                    row {
                        title.frame(maxWidth: .infinity, alignment: .leading)
                        figure(alignment: large ? .leading : .trailing)
                    }
                    strip
                    row {
                        amounts.frame(maxWidth: .infinity, alignment: .leading)
                        state
                    }
                }
            } else {
                let layout =
                    large
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12)) : AnyLayout(HStackLayout(spacing: 16))
                layout {
                    ring
                    VStack(alignment: .leading, spacing: 4) {
                        title
                        if large { figure(alignment: .leading) }
                        amounts
                        state
                    }
                }
            }
        }

        private var title: some View {
            Text(verbatim: LumenLabGoalSample.title).font(.headline)
        }

        private var amounts: some View {
            Text(
                verbatim: hidden
                    ? LumenLabGoalSample.masked : closed ? LumenLabGoalSample.full : LumenLabGoalSample.saved
            )
            .font(.subheadline).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
            .contentTransition(.numericText())
        }

        @ViewBuilder private var state: some View {
            if closed || !hidden {
                Text(verbatim: closed ? LumenLabGoalSample.reached : LumenLabGoalSample.left)
                    .font(build.isStrip ? .subheadline : .footnote).monospacedDigit()
                    .foregroundStyle(Lumen.secondaryInk)
                    .contentTransition(.identity)
            }
        }

        private func figure(alignment: Alignment) -> some View {
            ZStack(alignment: alignment) {
                Image(systemName: "checkmark").font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                    .scaleEffect(closed ? 1 : 0.6)
                    .opacity(closed ? 1 : 0)
                if !hidden {
                    Text(verbatim: LumenLabGoalSample.percent).font(.subheadline.weight(.semibold)).monospacedDigit()
                        .opacity(closed ? 0 : 1)
                        .animation(nil, value: closed)
                }
            }
        }

        private var strip: some View {
            let paint = self.paint
            let reached = closed
            let converges = build == .focus
            return Canvas { [closing] context, size in
                let strip = LumenLabGoalStrip(converges: converges, size: size)
                let rest = LumenLabGoalMath.rest(fraction: LumenLabGoalSample.fraction, length: Double(strip.length))
                strip.draw(
                    share: LumenLabGoalMath.shown(rest: rest, closing: closing), reached: reached, paint: paint,
                    in: &context)
            }
            .modifier(
                LumenLabGoalFilm(wave: wave, origin: source, reach: reach, edge: false, field: fieldFilm, mood: mood)
            )
            .padding(-bleed)
            .frame(height: LumenLabGoalStrip.height)
            .frame(maxWidth: .infinity)
            .onGeometryChange(for: CGRect.self) {
                $0.frame(in: .named(LumenLabGoalSample.space))
            } action: {
                mark = $0
            }
            .scaleEffect(x: mirrored ? -1 : 1)
        }

        private var ring: some View {
            let paint = self.paint
            let rest = LumenLabGoalDraw.rest(build, fraction: LumenLabGoalSample.fraction)
            let share = LumenLabGoalMath.shown(rest: rest, closing: closing)
            return ZStack {
                if build == .lens, !hidden, paint.glass {
                    LumenLabGoalLens(
                        mood: mood,
                        gain: LumenLabGoalMath.shown(rest: LumenLabGoalSample.fraction, closing: closing))
                }
                Canvas { [build] context, size in
                    LumenLabGoalDraw.draw(build, share: share, paint: paint, in: &context, size: size)
                }
                .modifier(
                    LumenLabGoalFilm(
                        wave: wave, origin: source, reach: reach, edge: false, field: fieldFilm, mood: mood)
                )
                .padding(-bleed)
                if !large { figure(alignment: .center) }
            }
            .frame(width: LumenLabGoalDraw.side, height: LumenLabGoalDraw.side)
            .onGeometryChange(for: CGRect.self) {
                $0.frame(in: .named(LumenLabGoalSample.space))
            } action: {
                mark = $0
            }
        }
    }

    struct LumenLabGoalMoment: ViewModifier {
        let wave: Double
        let origin: CGPoint
        let pool: CGPoint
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
                    .position(pool)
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

    struct LumenLabGoalLab: View {
        @State private var build =
            LumenLabLaunch.value("-lumen-lab-goal").flatMap(LumenLabGoalBuild.init) ?? .focus
        @State private var form =
            LumenLabLaunch.value("-lumen-lab-goal-form").flatMap(LumenLabGoalForm.init) ?? .full
        @State private var fieldFilm = LumenLabLaunch.value("-lumen-lab-goal-film") == "field"
        @State private var hidden = LumenLabLaunch.state == "hidden"
        @State private var closing = LumenLabLaunch.film.map { $0 < 0 ? 1 + $0 : 1 } ?? 0
        @State private var wave = LumenLabLaunch.film.map { max($0, 0) } ?? 0
        @State private var closed = LumenLabLaunch.film.map { $0 >= 0 } ?? false
        @State private var done = LumenLabLaunch.film != nil
        @State private var moment: Task<Void, Never>?
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.accessibilityDimFlashingLights) private var dimFlashing
        @Environment(\.colorSchemeContrast) private var contrast

        private var plays: LumenLabGoalForm {
            if reduceMotion || form == .still { return .still }
            if dimFlashing || contrast == .increased || form == .dim { return .dim }
            return .full
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 24) {
                if build == .before {
                    LumenLabGoalCard()
                } else {
                    LumenLabGoalElement(
                        build: build, mood: .surplus, closing: closing, wave: wave, closed: closed, done: done,
                        hidden: hidden, fieldFilm: fieldFilm
                    )
                    .nativeResultHaptic(.success, when: closed)
                    .onDisappear { moment?.cancel() }
                }
                controls
            }
        }

        private var controls: some View {
            VStack(alignment: .leading, spacing: 12) {
                Picker(selection: $build) {
                    ForEach(LumenLabGoalBuild.allCases) { Text(verbatim: $0.title).tag($0) }
                } label: {
                    Text(verbatim: "Variant")
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("lumenLab.goal.variant")
                if build != .before {
                    HStack(spacing: 12) {
                        Button {
                            replay()
                        } label: {
                            Text(verbatim: "Replay")
                        }
                        .accessibilityIdentifier("lumenLab.goal.action")
                        Button {
                            reset()
                        } label: {
                            Text(verbatim: "Reset")
                        }
                        .accessibilityIdentifier("lumenLab.goal.reset")
                    }
                    .buttonStyle(.bordered)
                    Picker(selection: $form) {
                        ForEach(LumenLabGoalForm.allCases) { Text(verbatim: $0.title).tag($0) }
                    } label: {
                        Text(verbatim: "Moment")
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("lumenLab.goal.form")
                    Toggle(isOn: $fieldFilm) { Text(verbatim: "Film in the colors of the light") }
                    Toggle(isOn: $hidden) { Text(verbatim: "Hidden amounts") }
                }
            }
            .lumenCard()
        }

        private func reset() {
            moment?.cancel()
            var still = Transaction()
            still.disablesAnimations = true
            withTransaction(still) {
                closing = 0
                wave = 0
                closed = false
                done = false
            }
        }

        private func replay() {
            reset()
            let plays = self.plays
            moment = Task {
                try? await Task.sleep(for: Motion.short)
                guard !Task.isCancelled else { return }
                done = true
                guard plays != .still else {
                    closing = 1
                    closed = true
                    return
                }
                withAnimation(Motion.select) { closing = 1 }
                if plays == .full {
                    withAnimation(Motion.settle(LumenLabGoalSample.pass).delay(Motion.seconds(Motion.medium))) {
                        wave = 1
                    }
                }
                try? await Task.sleep(for: Motion.medium)
                guard !Task.isCancelled else { return }
                withAnimation(Motion.select) { closed = true }
            }
        }
    }
#endif
