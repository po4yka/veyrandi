#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct LumenSpectrumPart<Key: Hashable>: Identifiable {
        let key: Key
        let name: String
        let amount: (shown: String, spoken: String)
        var percent: String?
        let weight: Double
        let color: Color

        var id: Key { key }
        var detail: String { percent.map { "\(amount.shown) · \($0)" } ?? amount.shown }
        var spoken: String { percent.map { "\(amount.spoken), \($0)" } ?? amount.spoken }
    }

    private struct LumenSpectrumOpening<Content: View>: View, Animatable {
        var layout: LumenSpectrumLayout
        let content: (LumenSpectrumLayout) -> Content

        var animatableData: AnimatablePair<Double, Double> {
            get { AnimatablePair(layout.opening, layout.viewportHeight ?? layout.height) }
            set {
                layout.opening = newValue.first
                layout.viewportHeight = newValue.second
            }
        }

        var body: some View {
            content(layout)
                .frame(height: layout.height)
                .frame(height: layout.viewportHeight ?? layout.height)
                .clipShape(Rectangle().inset(by: -LumenSpectrumLayout.margin))
                .contentShape(.rect)
        }
    }

    private struct LumenSpectrumFan: View {
        let layout: LumenSpectrumLayout
        let colors: [Color]
        let kit: LumenThreadPaint
        let state: LumenSpectrumState
        let focus: Int?

        var body: some View {
            let vector = LumenSpectrumFigure.vector(layout: layout)
            let paint = LumenSpectrumPaint(
                figure: LumenSpectrumFigure(layout: layout, vector: vector, colors: colors), kit: kit, state: state,
                focus: focus, settled: layout.opening == 1)
            ZStack {
                Canvas { context, _ in paint.drawGlow(in: &context) }
                Canvas { context, _ in paint.drawThreads(in: &context) }
                    .lumenHeroBand(across: layout.finish / layout.width)
                LumenHeroClock(enabled: state == .shares) { time in
                    Canvas(rendersAsynchronously: true) { @Sendable context, _ in
                        if let time { paint.drawLight(at: time, in: &context) }
                    }
                }
            }
        }
    }

    private struct LumenSpectrumPress: ButtonStyle {
        let pressed: (Bool) -> Void

        func makeBody(configuration: Configuration) -> some View {
            configuration.label.onChange(of: configuration.isPressed) { _, now in pressed(now) }
        }
    }

    struct LumenSpectrum<Key: Hashable>: View {
        let parts: [LumenSpectrumPart<Key>]
        let state: LumenSpectrumState
        let open: (Key) -> Void
        @State private var width = 350.0
        @State private var pressed: Key?
        @GestureState private var scrubbed: Key?

        private var focus: Int? {
            guard state != .hidden, let key = scrubbed ?? pressed else { return nil }
            return parts.firstIndex { $0.key == key }
        }
        @Environment(\.redactionReasons) private var redaction
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line
        @ScaledMetric(relativeTo: .subheadline) private var row: CGFloat = 44

        private var waiting: Bool { redaction.contains(.placeholder) }

        private var counts: [Int] {
            switch state {
            case .shares: LumenSpectrumShares.threads(parts.map(\.weight))
            case .hidden: textSize.isAccessibilitySize ? [] : LumenSpectrumShares.hidden(groups: parts.count)
            case .incomplete, .negative, .empty: []
            }
        }

        private var layout: LumenSpectrumLayout {
            LumenSpectrumLayout(counts: counts, width: min(width, LumenSpectrumLayout.limit), row: Double(row))
        }

        private var kit: LumenThreadPaint {
            LumenThreadPaint(
                ink: OverviewColors(palette: palette).ink, tint: Lumen.tint(palette), dark: colorScheme == .dark,
                plain: contrast == .increased, line: min(line, LumenSpectrumLayout.pitch - 0.5))
        }

        private var ranked: Bool {
            state == .incomplete || state == .negative
                || (state == .shares && (textSize.isAccessibilitySize || layout.steepest >= 1))
        }

        var body: some View {
            let layout = layout
            VStack(alignment: .leading, spacing: 12) {
                if !(ranked && state == .shares) {
                    fan(waiting && state == .shares ? layout.neutral : layout)
                }
                if ranked { list }
            }
            .frame(maxWidth: LumenSpectrumLayout.limit, alignment: .leading)
            .onGeometryChange(for: Double.self) {
                Double($0.size.width)
            } action: {
                width = $0
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .id(state)
            .nativeScrubHaptic(focus)
            .onChange(of: state) { pressed = nil }
            .onChange(of: parts.map(\.key)) { pressed = nil }
        }

        private func fan(_ layout: LumenSpectrumLayout) -> some View {
            var start = layout
            start.opening = waiting && !reduceMotion ? 0 : 1
            return LumenSpectrumOpening(layout: start) { current in
                ZStack(alignment: .topLeading) {
                    LumenSpectrumFan(
                        layout: current, colors: parts.map(\.color), kit: kit,
                        state: waiting ? .hidden : state, focus: waiting ? nil : focus
                    )
                    .opacity(waiting ? 0.55 : 1)
                    .animation(reduceMotion && !waiting ? Motion.fade : nil, value: waiting)
                    .environment(\.layoutDirection, .leftToRight)
                    .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
                    .accessibilityHidden(true)
                    .contentShape(.rect)
                    .gesture(tap(current).exclusively(before: scrub(current)))
                    if !ranked {
                        labels(current).transaction { $0.animation = nil }
                    }
                }
            }
            .animation(reduceMotion || waiting ? nil : Motion.settle(Motion.long), value: waiting)
            .animation(reduceMotion ? nil : Motion.settle(Motion.long), value: layout.height)
        }

        private func tap(_ layout: LumenSpectrumLayout) -> some Gesture {
            SpatialTapGesture().onEnded { value in
                let place = direction == .rightToLeft ? layout.width - value.location.x : value.location.x
                guard state == .shares, !ranked,
                    let group = layout.group(at: CGPoint(x: place, y: value.location.y))
                else { return }
                open(parts[group].key)
            }
        }

        private func scrub(_ layout: LumenSpectrumLayout) -> some Gesture {
            LongPressGesture(minimumDuration: 0.25)
                .sequenced(before: DragGesture(minimumDistance: 0))
                .updating($scrubbed) { value, key, _ in
                    guard state == .shares, !ranked, case .second(true, let drag?) = value,
                        let group = layout.shown.first(where: { layout.band($0).contains(drag.location.y) }),
                        layout.visibility(group) == 1
                    else { return }
                    key = parts[group].key
                }
        }

        private func labels(_ layout: LumenSpectrumLayout) -> some View {
            let heights = layout.heights
            return VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(parts.enumerated()), id: \.element.key) { index, part in
                    if index < heights.count, heights[index] > 0 {
                        let visibility = layout.visibility(index)
                        label(part, index: index)
                            .frame(width: layout.text, height: heights[index], alignment: .leading)
                            .opacity(visibility)
                            .allowsHitTesting(visibility == 1)
                            .accessibilityHidden(visibility < 1)
                    }
                }
            }
            .padding(.leading, layout.finish + 8)
            .padding(.top, (layout.height - heights.reduce(0, +)) / 2)
        }

        @ViewBuilder private func label(_ part: LumenSpectrumPart<Key>, index: Int) -> some View {
            if state == .hidden {
                Capsule().fill(Lumen.secondaryInk.opacity(0.3)).frame(width: 64, height: 6)
                    .accessibilityHidden(true)
            } else {
                button(part, index: index) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(verbatim: part.name).font(Font.allo(.subheadline)).lineLimit(1)
                        Text(verbatim: part.detail)
                            .font(Font.allo(.footnote)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                            .fittedFigure()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .opacity(focus == nil || focus == index ? 1 : (contrast == .increased ? 0.45 : 0.4))
                }
            }
        }

        private func button(
            _ part: LumenSpectrumPart<Key>, index: Int, @ViewBuilder label: () -> some View
        ) -> some View {
            Button {
                open(part.key)
            } label: {
                label().contentShape(.rect)
            }
            .buttonStyle(LumenSpectrumPress { pressed = $0 ? part.key : nil })
            .accessibilityLabel(Text(verbatim: part.name))
            .accessibilityValue(Text(verbatim: part.spoken))
            .accessibilityIdentifier("lumen.spectrum.group.\(index)")
        }

        private var list: some View {
            let total = parts.reduce(0) { $0 + max($1.weight, 0) }
            return VStack(alignment: .leading, spacing: 4) {
                ForEach(Array(parts.enumerated()), id: \.element.key) { index, part in
                    button(part, index: index) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(verbatim: part.name).font(Font.allo(.subheadline))
                            Text(verbatim: part.detail)
                                .font(Font.allo(.footnote)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                            if state == .shares, total > 0 {
                                if waiting {
                                    Capsule().fill(Lumen.secondaryInk.opacity(0.3))
                                        .frame(height: LumenCategoryBar.height)
                                } else {
                                    LumenCategoryBar(fraction: part.weight / total, color: part.color)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }
#endif
