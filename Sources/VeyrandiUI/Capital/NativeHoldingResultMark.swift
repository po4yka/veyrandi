#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    extension NativeHoldingThreads {
        init(_ result: NativeHoldingResult, currency: Currency) {
            func plotted(_ quantity: ExactQuantity?) -> Double? {
                guard let quantity, quantity.unit == .money(currency) else { return nil }
                return quantity.quantizedMoney.map { NativeChartValue.plotted($0.money) }
            }
            func flow(_ part: NativeHoldingResult.Part?) -> NativeHoldingFlow? {
                part.map { .init(paid: plotted($0.paid), value: plotted($0.value)) }
            }
            self.init(
                held: flow(result.held), sold: flow(result.sold),
                income: result.income.compactMap(plotted).reduce(0, +))
        }
    }

    struct NativeHoldingResultMark: View {
        let threads: NativeHoldingThreads
        let part: NativeHoldingPart?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            Group {
                if hidden {
                    NativeHoldingThreadLayers(threads: .hidden, part: nil, veiled: true)
                        .transition(.identity)
                } else {
                    ZStack(alignment: .top) {
                        NativeHoldingThreadLayers(threads: threads, part: part, veiled: false)
                            .id(reduceMotion ? threads : nil)
                            .transition(.opacity.animation(Motion.settle(Motion.reduced)))
                    }
                    .transition(.asymmetric(insertion: .opacity.animation(Motion.fade), removal: .identity))
                }
            }
            .accessibilityHidden(true)
        }
    }

    private struct NativeHoldingThreadLayers: View, Animatable {
        var threads: NativeHoldingThreads
        let part: NativeHoldingPart?
        let veiled: Bool
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line

        var animatableData: NativeHoldingThreads.AnimatableData {
            get { threads.animatableData }
            set { threads.animatableData = newValue }
        }

        var body: some View {
            let colors = OverviewColors(palette: palette)
            let pitch = min(max(line * 3, 4.4), 6)
            let paint = LumenThreadPaint(
                ink: veiled ? colors.neutral : colors.ink, tint: Lumen.tint(palette), dark: colorScheme == .dark,
                plain: contrast == .increased, line: min(line, pitch / 3))
            let brush = NativeHoldingBrush(
                paint: paint, positive: colors.positive, negative: colors.negative, veiled: veiled)
            let layout = NativeHoldingThreadsLayout(threads: threads, pitch: pitch)
            ZStack {
                ForEach(NativeHoldingPart.allCases, id: \.self) { item in
                    Canvas { context, size in
                        for thread in layout.lines(item, width: size.width) { brush.draw(thread, in: &context) }
                    }
                    .opacity(part == nil || part == item ? 1 : paint.dim)
                }
            }
            .animation(reduceMotion ? nil : Motion.fade, value: part)
            .frame(height: layout.height)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
        }
    }

    private struct NativeHoldingBrush {
        let paint: LumenThreadPaint
        let positive: Color
        let negative: Color
        let veiled: Bool

        func draw(_ thread: NativeHoldingThread, in context: inout GraphicsContext) {
            guard let last = thread.points.last, thread.presence > 0 else { return }
            var context = context
            context.opacity = thread.presence
            var path = Path()
            path.addLines(thread.points)
            var style = paint.style()
            if thread.role == .unknown { style.dash = LumenThreadPaint.dash }
            context.stroke(path, with: .color(color(thread.role)), style: style)
            if thread.ends { paint.head(at: last, color: head(thread.role), in: &context) }
        }

        private func head(_ role: NativeHoldingThread.Role) -> Color {
            role == .gained || role == .income ? positive : paint.ink
        }

        private func color(_ role: NativeHoldingThread.Role) -> Color {
            switch role {
            case .paid: paint.ink.opacity(veiled ? paint.dim : paint.spent)
            case .unknown: paint.ink.opacity(paint.dim)
            case .gained, .income: positive
            case .lost: negative
            }
        }
    }

    struct NativeHoldingPartSwatch: View {
        let part: NativeHoldingPart
        let rises: Bool?
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.nativePalette) private var palette
        @Environment(\.layoutDirection) private var direction
        @ScaledMetric(relativeTo: .body) private var side = 20
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line

        var body: some View {
            let colors = OverviewColors(palette: palette)
            let paint = LumenThreadPaint(
                ink: colors.ink, tint: Lumen.tint(palette), dark: colorScheme == .dark, plain: contrast == .increased,
                line: line)
            let outcome = rises.map { $0 ? colors.positive : colors.negative } ?? paint.ink
            Canvas { context, size in
                let inset = paint.headSide / 2
                let end = CGPoint(x: size.width - inset, y: size.height / 2)
                func thread(_ color: Color, to stop: Double) {
                    var path = Path()
                    path.move(to: CGPoint(x: inset, y: end.y))
                    path.addLine(to: CGPoint(x: stop, y: end.y))
                    context.stroke(path, with: .color(color), style: paint.style())
                }
                thread(outcome, to: end.x)
                if part != .income { thread(paint.ink, to: size.width * 0.4) }
                if part != .held { paint.head(at: end, color: outcome, in: &context) }
            }
            .frame(width: side, height: side)
            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
            .accessibilityHidden(true)
        }
    }
#endif
