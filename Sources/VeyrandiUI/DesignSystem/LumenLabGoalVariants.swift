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
        private var mirrored: Bool { direction == .rightToLeft }
        private var bleed: CGFloat { LumenLabGoalShape.page.bleed }

        private var paint: LumenLabGoalPaint {
            LumenLabGoalPaint(
                colors: mood.arc(tint: Lumen.tint(palette)), ink: OverviewColors(palette: palette).ink,
                dark: colorScheme == .dark, plain: plain, hidden: hidden, glass: !plain && !reduceTransparency)
        }

        private var source: CGPoint {
            LumenLabGoalStrip(size: CGSize(width: mark.width + 2 * bleed, height: mark.height + 2 * bleed))
                .targetPoint
        }

        private var origin: CGPoint {
            CGPoint(
                x: mirrored ? mark.maxX + bleed - source.x : mark.minX - bleed + source.x,
                y: mark.minY - bleed + source.y)
        }

        private var reach: CGFloat {
            LumenLabGoalMath.reach(originX: origin.x, originY: origin.y, width: size.width, height: size.height)
        }

        var body: some View {
            let row =
                large
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
            VStack(alignment: .leading, spacing: 12) {
                row {
                    Text(verbatim: LumenLabGoalSample.title).font(.headline)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    figure
                }
                strip
                row {
                    amounts.frame(maxWidth: .infinity, alignment: .leading)
                    state
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(LumenLabGoalMoment(wave: wave, origin: origin, reach: reach, fieldFilm: fieldFilm, mood: mood))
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
                    .font(.subheadline).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                    .contentTransition(.identity)
            }
        }

        private var figure: some View {
            ZStack(alignment: large ? .leading : .trailing) {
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
            return Canvas { [closing] context, size in
                let strip = LumenLabGoalStrip(size: size)
                let rest = LumenLabGoalMath.rest(fraction: LumenLabGoalSample.fraction, length: Double(strip.length))
                strip.draw(
                    share: LumenLabGoalMath.shown(rest: rest, closing: closing), reached: reached, paint: paint,
                    in: &context)
            }
            .modifier(
                LumenLabGoalFilm(wave: wave, origin: source, reach: reach, edge: false, field: fieldFilm, mood: mood)
            )
            .padding(-bleed)
            .frame(height: LumenLabGoalShape.page.height)
            .frame(maxWidth: .infinity)
            .onGeometryChange(for: CGRect.self) {
                $0.frame(in: .named(LumenLabGoalSample.space))
            } action: {
                mark = $0
            }
            .scaleEffect(x: mirrored ? -1 : 1)
        }
    }

    struct LumenLabGoalLab: View {
        static let mood: LumenMood =
            switch LumenLabLaunch.value("-lumen-lab-goal-mood") {
            case "surplus": .surplus
            case "deficit": .deficit
            default: .neutral
            }

        @State private var place =
            LumenLabLaunch.value("-lumen-lab-goal-tile").flatMap(LumenLabGoalPlace.init) ?? .page
        @State private var form =
            LumenLabLaunch.value("-lumen-lab-goal-form").flatMap(LumenLabGoalForm.init) ?? .full
        @State private var fieldFilm = LumenLabLaunch.value("-lumen-lab-goal-film") != "spectral"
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
                if place == .page {
                    LumenLabGoalElement(
                        mood: Self.mood, closing: closing, wave: wave, closed: closed, done: done, hidden: hidden,
                        fieldFilm: fieldFilm
                    )
                    .nativeResultHaptic(.success, when: closed)
                    .onDisappear { moment?.cancel() }
                } else {
                    LumenLabGoalTiles(place: place, mood: Self.mood, hidden: hidden)
                }
                controls
            }
        }

        private var controls: some View {
            VStack(alignment: .leading, spacing: 12) {
                Picker(selection: $place) {
                    ForEach(LumenLabGoalPlace.allCases) { Text(verbatim: $0.title).tag($0) }
                } label: {
                    Text(verbatim: "Place")
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("lumenLab.goal.place")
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
