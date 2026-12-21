#if os(iOS)
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeGoalLead: View {
        let name: String
        let percent: ExactDecimal?
        let frozen: Bool
        let pending: Bool
        let played: () -> Void
        @State private var figure: ExactDecimal?
        @State private var closed: Bool
        @State private var closing = 0.0
        @State private var wave = 0.0
        @State private var playing = false
        @State private var celebrated = false
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.accessibilityDimFlashingLights) private var dimFlashing
        @Environment(\.colorSchemeContrast) private var contrast
        private var gate = LumenLoopGate()

        init(
            name: String, percent: ExactDecimal?, frozen: Bool = false, start: ExactDecimal? = nil,
            pending: Bool = false,
            played: @escaping () -> Void = {}
        ) {
            self.name = name
            self.percent = percent
            self.frozen = frozen
            self.pending = pending
            self.played = played
            let first = frozen ? start ?? percent : percent
            _figure = State(initialValue: first)
            _closed = State(initialValue: Self.fraction(first) >= 1)
        }

        private static func fraction(_ percent: ExactDecimal?) -> Double {
            percent.map(NativeChartValue.fraction(percent:)) ?? 0
        }

        private var films: Bool {
            gate.runs && !dimFlashing && contrast != .increased
        }

        var body: some View {
            gate.watch(
                NativeGoalLeadCard(
                    name: name, percent: OverviewPresentation.percentage(figure, locale: locale, compact: true),
                    reached: Localizer(locale: locale)("Reached"), share: Self.fraction(figure), closed: closed,
                    hidden: hidden,
                    closing: closing, wave: wave)
            )
            .nativeResultHaptic(.success, when: celebrated)
            .onChange(of: percent) { _, new in
                if !frozen, !playing { change(to: new) }
            }
            .onChange(of: frozen) { _, frozen in
                if !frozen, !playing { change(to: percent) }
            }
            .task(id: pending) {
                if pending { await play() }
            }
        }

        private func still(_ changes: () -> Void) {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction, changes)
        }

        private func change(to new: ExactDecimal?) {
            still {
                wave = 0
                celebrated = false
            }
            withAnimation(reduceMotion ? nil : Motion.settle()) {
                figure = new
                closed = Self.fraction(new) >= 1
                closing = 0
            }
        }

        private func finish() {
            still {
                figure = percent
                closing = 1
                closed = true
                wave = 0
            }
            playing = false
            played()
        }

        private func play() async {
            playing = true
            guard !reduceMotion else {
                celebrated = true
                finish()
                return
            }
            try? await Task.sleep(for: Motion.medium)
            guard !Task.isCancelled else { return finish() }
            celebrated = true
            withAnimation(Motion.select) { closing = 1 }
            if films {
                withAnimation(Motion.settle(LumenGoalMoment.pass).delay(Motion.seconds(Motion.medium))) { wave = 1 }
            }
            try? await Task.sleep(for: Motion.medium)
            guard !Task.isCancelled else { return finish() }
            withAnimation(Motion.select) { closed = true }
            try? await Task.sleep(for: LumenGoalMoment.pass + Motion.medium)
            finish()
        }
    }

    private struct NativeGoalLeadCard: View, Animatable {
        nonisolated static let space = "native.goal.lead"

        let name: String
        let percent: String
        let reached: String
        var share: Double
        let closed: Bool
        let hidden: Bool
        var closing: Double
        var wave: Double
        @State private var size = CGSize.zero
        @State private var mark = CGRect.zero
        @Environment(\.layoutDirection) private var direction

        var animatableData: AnimatablePair<Double, AnimatablePair<Double, Double>> {
            get { AnimatablePair(share, AnimatablePair(closing, wave)) }
            set {
                share = newValue.first
                closing = newValue.second.first
                wave = newValue.second.second
            }
        }

        private var shape: LumenGoalShape { .page }

        private var source: CGPoint {
            LumenGoalStrip(
                size: CGSize(width: mark.width + 2 * shape.bleed, height: mark.height + 2 * shape.bleed), shape: shape
            )
            .targetPoint
        }

        private var origin: CGPoint {
            let mirrored = direction == .rightToLeft
            return CGPoint(
                x: mirrored ? mark.maxX + shape.bleed - source.x : mark.minX - shape.bleed + source.x,
                y: mark.minY - shape.bleed + source.y)
        }

        private var reach: CGFloat {
            LumenGoalMath.reach(originX: origin.x, originY: origin.y, width: size.width, height: size.height)
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                if !hidden { figure.accessibilityHidden(true) }
                LumenGoalMark(
                    shape: shape, share: share, closing: closing, full: closed, hidden: hidden,
                    film: LumenGoalFilm(wave: wave, origin: source, reach: reach, edge: false)
                )
                .transaction { $0.animation = nil }
                .frame(height: shape.height)
                .frame(maxWidth: .infinity)
                .onGeometryChange(for: CGRect.self) {
                    $0.frame(in: .named(Self.space))
                } action: {
                    mark = $0
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(LumenGoalMoment(wave: wave, origin: origin, reach: reach))
            .coordinateSpace(.named(Self.space))
            .onGeometryChange(for: CGSize.self) {
                $0.size
            } action: {
                size = $0
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: name))
            .accessibilityValue(Text(verbatim: closed ? reached : percent))
            .accessibilityHidden(hidden)
            .accessibilityIdentifier("native.goal.mark")
        }

        private var figure: some View {
            ZStack(alignment: .leading) {
                Label {
                    Text(verbatim: reached)
                } icon: {
                    Image(systemName: "checkmark")
                }
                .foregroundStyle(Color.primary)
                .scaleEffect(closed ? 1 : 0.6, anchor: .leading)
                .opacity(closed ? 1 : 0)
                Text(verbatim: percent).monospacedDigit()
                    .opacity(closed ? 0 : 1)
                    .animation(nil, value: closed)
            }
            .font(Font.allo(.body, weight: .medium))
        }
    }
#endif
